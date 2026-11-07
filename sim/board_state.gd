extends RefCounted
class_name BoardState

enum ChangeType { MOVE, ADD, DELETE }

enum PawnType { DINO, TREX }

class PathCell extends RefCounted:
  var id:int
  var mask:int
  var fixed:bool
  func _init(p_id:int, p_mask:int, p_fixed:bool):
    id = p_id
    mask = p_mask
    fixed = p_fixed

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

class Change extends RefCounted:
  var type:ChangeType
  var cell:PathCell
  var rider:Pawn

  # new position
  var pos:Vector2i

  # direction of the change
  var dir:int

  func _init(t:ChangeType, p:Vector2i, d:int, c:PathCell, p_rider:Pawn):
    type = t
    pos = p
    dir = d
    cell = c
    rider = p_rider

  func _to_string() -> String:
    return '%s[%d](%s->%d, r:%s)' % [ChangeType.find_key(type), cell.id, pos, dir, rider.id if rider else -1]

class PawnStep extends RefCounted:
  var pawn:Pawn
  var pos:Vector2i
  var dir:int
  func _init(p:Vector2i, d:int, c:Pawn):
    pos = p
    dir = d
    pawn = c
  func _to_string() -> String:
    return '[%d](%s->%d)' % [pawn.id, pos, dir]

# [position, cell]
var cells:Dictionary[Vector2i, PathCell]

# [position, direction]
var pawns:Dictionary[Vector2i, Pawn]

# allowed input directions [pos, direction]
var inputs:Dictionary[Vector2i, int]

# counter part output of an input. might be empty or a fixed block
var outputs:Dictionary[Vector2i, Vector2i]

var spares:Array[PathCell] = []

var goal:Vector2i

var step_counter:int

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
      if cells.has(p): continue
      # check if there is a static rock in opposite direction
      var blocked := false
      var check := pos
      while cells.has(check):
        var c:PathCell = cells[check]
        if c.fixed:
          blocked = true
          break
        check = check - d
      outputs[p] = check
      if not blocked:
        inputs[p] = posmod(2 + i, 4)

func rotate_spare(d:int)->void:
  var c:PathCell = spares[0]
  var m:int = c.mask
  c.mask = Global.rotate_mask(m, -d)
  prints('rotate spare %d: %s -> %s' % [d, Global.format_mask(m), Global.format_mask(c.mask)])

func shift_plates(pos:Vector2i)->Array[Change]:
  # assume all inputs are already correctly calculated so every input is possible
  assert(not spares.is_empty())
  var d:int = inputs[pos]
  var dir:Vector2i = Global.DIRS[posmod(d + 2, 4)]
  var changes:Array[Change] = []
  var p := outputs[pos]
  var removed:PathCell = null
  while p != pos:
    var prev = p + dir
    if prev == pos:
      # add new tile
      var spare:PathCell = spares.pop_front()
      changes.append(Change.new(ChangeType.ADD, p, d, spare, null))
      cells[p] = spare
      break;

    var rider:Pawn = pawns.get(prev)
    if rider:
      pawns.erase(prev)
    var cell:PathCell = cells[prev]
    cells.erase(prev)
    if not removed:
      removed = cell
      changes.append(Change.new(ChangeType.DELETE, prev, d, cell, rider))
    else:
      cells[p] = cell
      if rider:
        pawns[p] = rider
      changes.append(Change.new(ChangeType.MOVE, p, d, cell, rider))
    p = prev
  assert(removed)
  spares.append(removed)
  return changes

func _get_pawn_step(pos:Vector2i, p:Pawn)->PawnStep:
  # check forward, right, left, back
  for d:int in [0, 1, 3, 2]:
    var dir:int = posmod(p.dir + d, 4)
    var new_pos:Vector2i = pos + Global.DIRS[dir]
    # check if there is a tile in this direction
    var nc:PathCell = cells.get(new_pos, null)
    if not nc:
      continue
    # check if this cell has an exit in this direction
    var c:PathCell = cells[pos]
    if c.mask & Global.PATH_MASK[dir] == 0:
      continue
    # check if next cell has an entrance from this cell
    if nc.mask & Global.PATH_MASK[(dir + 2)%4] == 0:
      continue
    return PawnStep.new(new_pos, dir, p)
  return null

func get_pawn_move_directions()->Array[PawnStep]:
  var steps:Array[PawnStep] = []
  for pos:Vector2i in pawns:
    var p:Pawn = pawns[pos]
    var ps:PawnStep = _get_pawn_step(pos, p)
    if ps:
      steps.append(ps)
  return steps

func move_pawns()->Array[PawnStep]:
  var steps:Array[PawnStep] = []
  for pos:Vector2i in pawns:
    var p:Pawn = pawns[pos]
    if p.type == PawnType.DINO:
      var ps:PawnStep = _get_pawn_step(pos, p)
      if ps:
        steps.append(ps)
        pawns.erase(pos)
        pawns[ps.pos] = p
        p.dir = ps.dir
  for pos:Vector2i in pawns:
    var p:Pawn = pawns[pos]
    if p.type == PawnType.TREX:
      var ps:PawnStep = _get_pawn_step(pos, p)
      if ps:
        steps.append(ps)
        pawns.erase(pos)
        pawns[ps.pos] = p
        p.dir = ps.dir
  return steps
