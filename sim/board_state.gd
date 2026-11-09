extends RefCounted
class_name BoardState

enum ChangeType { MOVE, ADD, DELETE, SUBDUCT }

enum PawnType { DINO, TREX }

enum Event { NONE = 0, WIN, FAIL_TREX, FAIL_LAVA, FAIL_METEOR, FAIL_VULCANO, FAIL_RAPTOR }

class PathCell extends RefCounted:
  var id:int
  var mask:int
  var fixed:bool

  func _init(p_id:int, p_mask:int, p_fixed:bool):
    id = p_id
    mask = p_mask
    fixed = p_fixed
  func _get(property):
    prints('get', property)
    return null
  func _set(property: StringName, value: Variant)->bool:
    assert(false, property + " is read only")
    return false

  func _to_string() -> String:
    return '[%d](m:%s, f:%s)' % [id, Global.format_mask(mask), fixed]

class Pawn extends RefCounted:
  var type:PawnType
  var id:int
  var dir:int

  func _init(p_id:int, p_type:PawnType, p_dir:int):
    id = p_id
    type = p_type
    dir = p_dir
  func _get(property):
    prints('get', property)
    return null
  func _set(property: StringName, value: Variant)->bool:
    assert(false, property + " is read only")
    return false

class Change extends RefCounted:
  var type:ChangeType
  var cell:PathCell
  var rider:Pawn
  var rider_hop:bool
  # new position
  var pos:Vector2i
  # direction of the change
  var dir:int
  #var event:Event = Event.NONE

  func _init(t:ChangeType, p:Vector2i, d:int, c:PathCell, p_rider:Pawn, r_hop:bool = false):
    type = t
    pos = p
    dir = d
    cell = c
    rider = p_rider
    rider_hop = r_hop

  func _to_string() -> String:
    return '%s[%d](%s->%d, r:%s)' % [ChangeType.find_key(type), cell.id if cell else -1, pos, dir, rider.id if rider else -1]

# [position, cell]
var cells:Dictionary[Vector2i, PathCell]

# [position, direction]
var pawns:Dictionary[Vector2i, Pawn]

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

func _get_mask(pd:PlateData)->int:
  return Global.rotate_mask(pd.path_mask, pd.rot)

func _init_board(data:LevelData)->void:
  for pos:Vector2i in data.plates:
    var pd:PlateData = data.plates[pos]
    cells[pos] = PathCell.new(pd.id, _get_mask(pd), pd.fixed)

  for pos:Vector2i in data.features:
    var pd:FeatureData = data.features[pos]
    if pd.type == FeatureData.TYPE.SPAWN:
      pawns[pos] = Pawn.new(pd.id, PawnType.DINO, pd.rot)
    elif pd.type == FeatureData.TYPE.TREX:
      pawns[pos] = Pawn.new(pd.id, PawnType.TREX, pd.rot)
    elif pd.type == FeatureData.TYPE.GOAL:
      goal = pos

  for pd:PlateData in data.spares:
    spares.append(PathCell.new(pd.id, _get_mask(pd), false))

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
  inputs.make_read_only()
  stops.make_read_only()

func duplicate()->BoardState:
  var out:BoardState = BoardState.new()
  out.cells = cells.duplicate()
  out.pawns = pawns.duplicate()
  out.spares = spares.duplicate()
  out.inputs = inputs # todo, incase we allow modifying inputs
  out.stops = stops
  out.goal = goal
  return out

func rotate_spare(d:int)->void:
  var c:PathCell = spares[0]
  var m:int = c.mask
  spares[0] = PathCell.new(c.id, Global.rotate_mask(c.mask, -d), c.fixed)
  prints('rotate spare %d: %s -> %s' % [d, Global.format_mask(m), Global.format_mask(c.mask)])

# shifts the plates and generates a new board state
func shift_plates(out:BoardState, pos:Vector2i)->Array[Change]:
  # assume all inputs are already correctly calculated so every input is valid
  var changes:Array[Change] = []
  var d:int = inputs[pos]
  var dir:Vector2i = Global.DIRS[d]

  var p:Vector2i = stops[pos]
  while p != pos:
    var prev := p - dir
    var prev_cell:PathCell = cells.get(prev)
    var prev_rider:Pawn = pawns.get(prev)
    out.pawns.erase(prev)
    if prev_cell == null:
      prev_cell = out.spares.pop_front()
      changes.append(Change.new(ChangeType.ADD, p, d, prev_cell, null))
      out.cells[p] = prev_cell
    else:
      var cell:PathCell = cells.get(p)
      if cell and not cell.fixed:
        changes.append(Change.new(ChangeType.MOVE, p, d, prev_cell, prev_rider))
        out.cells[p] = prev_cell
        if prev_rider:
          if out.pawns.has(p):
            # collision. hop instead
            out.pawns[prev] = prev_rider
            changes[-1].rider_hop = true
          else:
            out.pawns[p] = prev_rider
      elif cell:
        changes.append(Change.new(ChangeType.SUBDUCT, p, d, prev_cell, prev_rider))
        out.spares.append(prev_cell)
        if prev_rider:
          changes[-1].rider_hop = true
          out.pawns[prev] = prev_rider
      else:
        changes.append(Change.new(ChangeType.DELETE, p, d, prev_cell, prev_rider))
        out.spares.append(prev_cell)
        if prev_rider:
          if prev_rider.type == PawnType.DINO:
            out.final_event = Event.FAIL_LAVA
          else:
            changes[-1].rider_hop = true
            out.pawns[prev] = prev_rider


    p = prev

  # TODO: keep the change order for now
  changes.reverse()

  #var prev := pos
  #var type:ChangeType = ChangeType.ADD
  ## riders that moved during this shift.
  ## track speparate to avoid overwriting when several rider the same spawn
  #var riders:Dictionary[Vector2i, Pawn] = {}
  #while prev_cell:
    #pos += dir
    #var cell:PathCell = cells.get(pos)
    #var prev_rider:Pawn = pawns.get(prev)
#
    #if cell and not cell.fixed:
      #changes.append(Change.new(type, pos, d, prev_cell, prev_rider))
      #type = ChangeType.MOVE
      #out.cells[pos] = prev_cell
      #if prev_rider:
        #out.pawns.erase(prev)
        #riders[pos] = prev_rider
#
    #else:
      #if cell:
        #changes.append(Change.new(ChangeType.SUBDUCT, pos, d, prev_cell, prev_rider))
      #else:
        #changes.append(Change.new(ChangeType.DELETE, pos, d, prev_cell, prev_rider))
        #if prev_rider and prev_rider.type == PawnType.DINO:
          #out.final_event = Event.FAIL_LAVA
        #out.pawns.erase(prev)
      #out.spares.append(prev_cell)
      #break
#
    #prev_cell = cell
    #prev = pos
  #out.pawns.merge(riders)
  return changes

func _get_pawn_step(pos:Vector2i, p:Pawn)->Change:
  # check forward, right, left, back
  for d:int in [0, 1, 3, 2]:
    var dir:int = posmod(p.dir + d, 4)
    var new_pos:Vector2i = pos + Global.DIRS[dir]
    # check if there is a tile in this direction
    var nc:PathCell = cells.get(new_pos, null)
    if not nc:
      continue
    # check if the next cell has a rider.
    var np:Pawn = pawns.get(new_pos)
    if np:
      # only allow id pawn is TREX and other is DINO
      if not (np.type == PawnType.DINO and p.type == PawnType.TREX):
        continue
    # check if this cell has an exit in this direction
    var c:PathCell = cells[pos]
    if c.mask & Global.PATH_MASK[dir] == 0:
      continue
    # check if next cell has an entrance from this cell
    if nc.mask & Global.PATH_MASK[(dir + 2)%4] == 0:
      continue
    return Change.new(ChangeType.MOVE, new_pos, dir, null, p)
  return null

func get_pawn_move_directions()->Array[Change]:
  var steps:Array[Change] = []
  for pos:Vector2i in pawns:
    var p:Pawn = pawns[pos]
    var ps:Change = _get_pawn_step(pos, p)
    if ps:
      steps.append(ps)
  return steps

func move_pawns(out:BoardState)->Array[Change]:
  var steps:Array[Change] = []
  for pos:Vector2i in out.pawns:
    var p:Pawn = out.pawns[pos]
    if p.type == PawnType.DINO:
      var ps:Change = out._get_pawn_step(pos, p)
      if ps:
        steps.append(ps)
        if out.pawns.has(ps.pos):
          out.final_event = Event.FAIL_TREX
        out.pawns.erase(pos)
        out.pawns[ps.pos] = Pawn.new(p.id, p.type, ps.dir)
        if ps.pos == goal:
          out.final_event = Event.WIN

  for pos:Vector2i in out.pawns:
    var p:Pawn = out.pawns[pos]
    if p.type == PawnType.TREX:
      var ps:Change = out._get_pawn_step(pos, p)
      if ps:
        steps.append(ps)
        if out.pawns.has(ps.pos):
          out.final_event = Event.FAIL_TREX
        out.pawns.erase(pos)
        out.pawns[ps.pos] = Pawn.new(p.id, p.type, ps.dir)
  return steps
