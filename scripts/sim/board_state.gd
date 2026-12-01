extends RefCounted
class_name BoardState

enum ChangeType {
  MOVE,
  ADD,    # add spare plate
  DELETE, # move to spare plate
  CREATE, # create a new plate (volcano)
  ERASE,  # erase a plate (volcano)
  SUBDUCT,
  TICK,
  ERUPT,
  FAIL,   # level failed
}

enum Event { NONE = 0, WIN, FAIL_TREX, FAIL_LAVA, FAIL_LAVA_PLATE, FAIL_METEOR, FAIL_VULCANO, FAIL_RAPTOR, FAIL_GEYSER }

class PathCell:
  var id:int
  var data:ItemData
  var mask:int
  var fixed:bool

  func _init(p_data:ItemData):
    data = p_data
    id = p_data.id
    mask = Global.rotate_mask(p_data.get_path_mask(), p_data.rot)
    fixed = p_data.is_fixed()
  func _to_string() -> String:
    return '[%d](m:%s, f:%s)' % [data.id, Global.format_mask(mask), fixed]
  func duplicate():
    return PathCell.new(data.duplicate())


class Feat:
  var type:ItemData.TYPE
  var id:int
  var dir:int
  var turns_total:int = 3
  var turns_left:int = 3
  var num_erupted:int = 0
  var deadly:bool = false

  func _init(d:ItemData = null):
    if not d: return
    id = d.id
    type = d.type
    dir = d.rot
    turns_total = d.get_prop(&'tt', 3)
    turns_left = d.get_prop(&'tl', turns_total)

  func duplicate()->Feat:
    var ret:Feat = Feat.new()
    ret.type = type
    ret.dir = dir
    ret.id = id
    ret.turns_total = turns_total
    ret.turns_left = turns_left
    ret.num_erupted = num_erupted
    ret.deadly = deadly
    return ret

class Pawn:
  var type:ItemData.TYPE
  var id:int
  var dir:int
  var dead:bool

  func _init(p_id:int, p_type:ItemData.TYPE, p_dir:int):
    id = p_id
    type = p_type
    dir = p_dir

  func duplicate():
    var ret:Pawn = Pawn.new(id, type, dir)
    ret.dead = dead
    return ret

class Change:
  var type:ChangeType
  var cell:PathCell
  var feat:Feat
  var rider:Pawn
  var rider_hop:int
  # new position
  var pos:Vector2i
  # direction of the change
  var dir:int
  var event:Event = Event.NONE

  func _init(t:ChangeType, p:Vector2i, d:int, c:PathCell, p_rider:Pawn, r_hop:int = 0):
    type = t
    pos = p
    dir = d
    cell = c
    rider = p_rider
    rider_hop = r_hop

  static func create_fail(evt:Event, pawn:Pawn)->Change:
    var c:Change = Change.new(ChangeType.FAIL, Vector2i.MIN, 0, null, pawn)
    c.event = evt
    return c

  func _to_string() -> String:
    return '%s[%d](%s->%d, r:%s)' % [ChangeType.find_key(type), cell.id if cell else -1, pos, dir, rider.id if rider else -1]

# step counter
var num_moves = 0

# next id for new plates
var next_item_id:int = 0

# [position, cell]
var cells:Dictionary[Vector2i, PathCell]

# [position, pawn]
var pawns:Dictionary[Vector2i, Pawn]

# [position, feature]
var features:Dictionary[Vector2i, Feat]

# allowed input directions [pos, direction]
var inputs:Dictionary[Vector2i, int] = {}

# stops (opposite from input, either laval or rock) [pos, pos]
var stops:Dictionary[Vector2i, Vector2i] = {}

var spares:Array[PathCell] = []

var goal:Vector2i

# is set when noe more moves can be made due to an event
var final_event:Event = Event.NONE

func init(data:LevelData)->void:
  _init_board(data)
  _init_inputs()

func _init_board(data:LevelData)->void:
  next_item_id = data.max_id + 1
  for pos:Vector2i in data.plates:
    var d:ItemData = data.plates[pos]
    cells[pos] = PathCell.new(d)

  for pos:Vector2i in data.features:
    var d:ItemData = data.features[pos]
    if d.type == ItemData.TYPE.DINO:
      pawns[pos] = Pawn.new(d.id, ItemData.TYPE.DINO, d.rot)
    elif d.type == ItemData.TYPE.TREX:
      pawns[pos] = Pawn.new(d.id, ItemData.TYPE.TREX, d.rot)
    elif d.type == ItemData.TYPE.RAPTOR:
      pawns[pos] = Pawn.new(d.id, ItemData.TYPE.RAPTOR, d.rot)
    elif d.type == ItemData.TYPE.EXIT:
      features[pos] = Feat.new(d)
      goal = pos
    elif d.type == ItemData.TYPE.GEYSER:
      features[pos] = Feat.new(d)
    elif d.type == ItemData.TYPE.METEOR:
      features[pos] = Feat.new(d)
    elif d.type == ItemData.TYPE.VOLCANO:
      # place the feature at the target plate's location
      features[pos + Global.DIRS[d.rot]] = Feat.new(d)

  for d:ItemData in data.spares:
    spares.append(PathCell.new(d))

func get_geyser(pos:Vector2i)->Feat:
  var f:Feat = features.get(pos)
  return f if f and f.type == ItemData.TYPE.GEYSER else null

func _init_inputs()->void:
  for pos:Vector2i in cells:
    if cells[pos].fixed: continue
    for i in 4:
      var d:Vector2i = Global.DIRS[i]
      var p := pos + d
      if not cells.has(p):
        inputs[p] = posmod(2 + i, 4)
        var stop:Vector2i = p - d
        while cells.has(stop) and not cells.get(stop).fixed:
          stop -= d
        stops[p] = stop
  # add outputs for volcanos
  for pos:Vector2i in features:
    var f:Feat = features[pos]
    if f.type == ItemData.TYPE.VOLCANO:
      var d:Vector2i = Global.DIRS[f.dir]
      var stop:Vector2i = pos
      while cells.has(stop) and not cells.get(stop).fixed:
        stop += d
      # the virtual input is from under the volcano
      inputs[pos - d] = f.dir
      stops[pos - d] = stop
      # remove potential plate below vulcano
      cells.erase(pos - d)

  inputs.make_read_only()
  stops.make_read_only()

func duplicate()->BoardState:
  var out:BoardState = BoardState.new()
  out.cells = cells.duplicate()
  for key:Vector2i in out.cells: out.cells[key] = out.cells[key].duplicate()
  out.pawns = pawns.duplicate()
  for key:Vector2i in out.pawns: out.pawns[key] = out.pawns[key].duplicate()
  out.spares = spares.duplicate()
  for c:PathCell in out.spares: c.data = c.data.duplicate()
  out.inputs = inputs # todo, in case we allow modifying inputs
  out.stops = stops
  out.goal = goal
  out.features = features.duplicate()
  for key:Vector2i in out.features: out.features[key] = out.features[key].duplicate()

  out.num_moves = num_moves + 1
  out.next_item_id = next_item_id
  return out

func get_pawn_pos(id:int)->Vector2i:
  for pos:Vector2i in pawns:
    if pawns[pos].id == id:
      return pos
  return Vector2i.MIN

func _mark_pawn_dead(p:Pawn)->void:
  p.dead = true

func rotate_spare(d:int)->PathCell:
  var c:PathCell = spares[0]
  c.data = c.data.duplicate()
  c.data.rot = posmod(c.data.rot + d, 4)
  c.mask = Global.rotate_mask(c.data.get_path_mask(), c.data.rot)
  return spares[0]

# shifts the plates and generates a new board state
# if new_plate is set, it doesn't use the spares
func shift_plates(out:BoardState, pos:Vector2i, new_plate:PathCell = null)->Array[Change]:
  # assume all inputs are already correctly calculated so every input is valid
  var changes:Array[Change] = []
  # safeguard edge cases
  if not inputs.has(pos): return changes
  var d:int = inputs[pos]
  var dir:Vector2i = Global.DIRS[d]
  var p:Vector2i = stops[pos]
  var saved_by_hop:Change = null
  while p != pos:
    var prev := p - dir
    var prev_cell:PathCell = out.cells.get(prev)
    var prev_rider:Pawn = out.pawns.get(prev)
    out.pawns.erase(prev)
    if prev_cell == null:
      if new_plate:
        prev_cell = new_plate
        changes.append(Change.new(ChangeType.ADD, p, d, prev_cell, null))     # remember that order is reversed
        changes.append(Change.new(ChangeType.CREATE, p, d, prev_cell, null))
      else:
        prev_cell = out.spares.pop_front()
        changes.append(Change.new(ChangeType.ADD, p, d, prev_cell, null))
      out.cells[p] = prev_cell
    else:
      var cell:PathCell = out.cells.get(p)
      if cell and not cell.fixed:
        changes.append(Change.new(ChangeType.MOVE, p, d, prev_cell, prev_rider))
        out.cells[p] = prev_cell
        if prev_rider:
          if out.pawns.has(p):
            if saved_by_hop and saved_by_hop.rider == out.pawns.get(p):
              # trex can't hop to safety after all ;-)
              out.pawns[p] = prev_rider
              out._mark_pawn_dead(saved_by_hop.rider)
              saved_by_hop.rider_hop = -1 # hack to indicated failed hop
            else:
              # collision. hop instead
              out.pawns[prev] = prev_rider
              changes[-1].rider_hop = 1
          else:
            out.pawns[p] = prev_rider
      elif cell:
        if new_plate:
          changes.append(Change.new(ChangeType.ERASE, p, d, prev_cell, null))
        else:
          out.spares.append(prev_cell)
        changes.append(Change.new(ChangeType.SUBDUCT, p, d, prev_cell, prev_rider))
        if prev_rider:
          changes[-1].rider_hop = 1
          out.pawns[prev] = prev_rider
      else:
        if new_plate:
          changes.append(Change.new(ChangeType.ERASE, p, d, prev_cell, null))
        else:
          out.spares.append(prev_cell)
        changes.append(Change.new(ChangeType.DELETE, p, d, prev_cell, prev_rider))
        if prev_rider:
          if prev_rider.type == ItemData.TYPE.DINO:
            out._mark_pawn_dead(prev_rider)
            out.final_event = Event.FAIL_LAVA
            changes.append(Change.create_fail(Event.FAIL_LAVA, prev_rider))
          else:
            saved_by_hop = changes[-1]
            changes[-1].rider_hop = 1
            out.pawns[prev] = prev_rider
    p = prev

  # TODO: keep the change order for now
  changes.reverse()
  return changes

func _get_pawn_step(pos:Vector2i, p:Pawn)->Change:
  # check forward, right, left, back
  var change:Change = null
  for d:int in [0, 1, 3, 2]:
    var dir:int = posmod(p.dir + d, 4)
    # check if this cell has an exit in this direction
    var c:PathCell = cells[pos]
    if c.mask & Global.PATH_MASK[dir] == 0:
      continue

    var new_pos:Vector2i = pos + Global.DIRS[dir]
    # check if there is a tile in this direction
    var nc:PathCell = cells.get(new_pos, null)
    if not nc:
      continue
    # check if next cell has an entrance from this cell
    if nc.mask & Global.PATH_MASK[(dir + 2)%4] == 0:
      continue

    # check if the next cell has a rider.
    var np:Pawn = pawns.get(new_pos)
    if np:
      # if pawn is predator and other is DINO: catch!
      if np.type == ItemData.TYPE.DINO and ItemData.is_type_predator(p.type):
        return Change.new(ChangeType.MOVE, new_pos, dir, null, p)
      else:
        # avoid
        continue
    # for predators, avoid deadly
    if ItemData.is_type_predator(p.type):
      var f:Feat = features.get(new_pos)
      if f and f.deadly:
        continue

    if not change:
      change = Change.new(ChangeType.MOVE, new_pos, dir, null, p)
    # for raptors, continue searching for pray
    if p.type != ItemData.TYPE.RAPTOR:
      break;
  return change

func move_pawns(out:BoardState)->Array[Change]:
  var steps:Array[Change] = []
  for pos:Vector2i in out.pawns.keys():
    var p:Pawn = out.pawns[pos]
    if p.type == ItemData.TYPE.DINO:
      var ps:Change = out._get_pawn_step(pos, p)
      if ps:
        steps.append(ps)
        var np:Pawn = out.pawns.get(ps.pos)
        if np:
          out._mark_pawn_dead(p)
          out.final_event = Event.FAIL_TREX if np.type == ItemData.TYPE.TREX else Event.FAIL_RAPTOR
          steps.append(Change.create_fail(out.final_event, p))
          return steps
        var f:Feat = out.features.get(ps.pos)
        if f and f.deadly: # deadly is only true when stepping on the lav field
          out._mark_pawn_dead(p)
          out.final_event = Event.FAIL_LAVA_PLATE
          steps.append(Change.create_fail(Event.FAIL_LAVA_PLATE, p))
          return steps
        out.pawns.erase(pos)
        out.pawns[ps.pos] = Pawn.new(p.id, p.type, ps.dir)
        if ps.pos == goal:
          out.final_event = Event.WIN

  for pos:Vector2i in out.pawns.keys():
    var p:Pawn = out.pawns[pos]
    if p.type != ItemData.TYPE.DINO:
      var ps:Change = out._get_pawn_step(pos, p)
      if ps:
        steps.append(ps)
        var op:Pawn = out.pawns.get(ps.pos)
        if op:
          out._mark_pawn_dead(op)
          out.final_event = Event.FAIL_TREX if p.type == ItemData.TYPE.TREX else Event.FAIL_RAPTOR
          steps.append(Change.create_fail(out.final_event, op))
          return steps
        out.pawns.erase(pos)
        out.pawns[ps.pos] = Pawn.new(p.id, p.type, ps.dir)
  return steps

func tick_environment(out:BoardState)->Array[Change]:
  var steps:Array[Change] = []
  for pos:Vector2i in out.features.keys():
    var f:Feat = out.features[pos]
    if f.type == ItemData.TYPE.GEYSER:
      var c:Change = Change.new(ChangeType.TICK, pos, f.id, null, null)
      c.feat = f
      steps.append(c)
      f.turns_left -= 1
      if f.turns_left == 0:
        f.turns_left = f.turns_total
        c.type = ChangeType.ERUPT
        c.rider = out.pawns.get(pos)
        if c.rider:
          out.pawns.erase(pos)
          if c.rider.type == ItemData.TYPE.DINO:
            out.final_event = Event.FAIL_GEYSER
            steps.append(Change.create_fail(Event.FAIL_GEYSER, c.rider))

    elif f.type == ItemData.TYPE.METEOR:
      if f.turns_left <= 0: continue
      var c:Change = Change.new(ChangeType.TICK, pos, f.id, null, null)
      c.feat = f
      steps.append(c)
      f.turns_left -= 1
      if f.turns_left == 0:
        out.features.erase(pos)
        c.type = ChangeType.ERUPT
        var cell:PathCell = out.cells.get(pos)
        if not cell.data.is_fixed():
          out.cells.erase(pos)
        c.rider = out.pawns.get(pos)
        if c.rider:
          out.pawns.erase(pos)
          out._mark_pawn_dead(c.rider)
          if c.rider.type == ItemData.TYPE.DINO:
            out.final_event = Event.FAIL_METEOR
            steps.append(Change.create_fail(Event.FAIL_METEOR, c.rider))

    elif f.type == ItemData.TYPE.VOLCANO:
      var c:Change = Change.new(ChangeType.TICK, pos, f.id, null, null)
      c.feat = f
      steps.append(c)
      f.turns_left -= 1
      if f.turns_left == 0:
        f.turns_left = f.turns_total
        f.deadly = true
        f.num_erupted += 1
        c.type = ChangeType.ERUPT
        c.rider = out.pawns.get(pos)
        if c.rider:
          out.pawns.erase(pos)
          out._mark_pawn_dead(c.rider)
          if c.rider.type == ItemData.TYPE.DINO:
            steps.append(Change.create_fail(Event.FAIL_VULCANO, c.rider))
            out.final_event = Event.FAIL_VULCANO

        # shift plates
        # we cycle the plates
        var shift_pos:Vector2i = pos - Global.DIRS[f.dir]
        var last_pos:Vector2i = stops[shift_pos] - Global.DIRS[f.dir]
        var last:PathCell = out.cells.get(last_pos)
        if last:
          var new_data:ItemData = ItemData.new()
          new_data.id = out.next_item_id
          new_data.type = last.data.type
          new_data.rot = last.data.rot
          out.next_item_id += 1
          var new_plate:PathCell = PathCell.new(new_data)
          # need to push in from under the volcano
          steps.append_array(shift_plates(out, shift_pos, new_plate))
      else:
        f.deadly = false

  return steps
