extends RefCounted
class_name BoardState

enum ChangeType { MOVE, ADD, DELETE }

class PathCell extends RefCounted:
  var mask:int
  var fixed:bool
  func _init(m_mask, p_fixed):
    mask = m_mask
    fixed = p_fixed

class Change extends RefCounted:
  var type:ChangeType
  var pos:Vector2i # position *before* the change
  var dir:int
  var cell:PathCell

  func _init(t:ChangeType, p:Vector2i, d:int, c:PathCell):
    type = t
    pos = p
    dir = d
    cell = c

  func _to_string() -> String:
    return '%s(%s->%d)' % [ChangeType.find_key(type), pos, dir]

# [position, cell]
var cells:Dictionary[Vector2i, PathCell]

# [position, direction]
var pawns:Dictionary[Vector2i, int]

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
  var m = pd.path_mask
  for i in pd.rot:
    m = (m >> 1) | (m << 3)
  return m

func _init_board(data:LevelData)->void:
  for pos:Vector2i in data.plates:
    var pd:PlateData = data.plates[pos]
    cells[pos] = PathCell.new(_get_mask(pd), pd.fixed)

  for pos:Vector2i in data.features:
    var pd:FeatureData = data.features[pos]
    if pd.type == FeatureData.TYPE.SPAWN:
      pawns[pos] = pd.rot
    elif pd.type == FeatureData.TYPE.GOAL:
      goal = pos

  for pd:PlateData in data.spares:
    spares.append(PathCell.new(_get_mask(pd), false))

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

func make_move(pos:Vector2i)->Array[Change]:
  # assume all inputs are already correct calculated
  # so every input is possible
  var d:int = inputs[pos]
  var dir:Vector2i = Global.DIRS[posmod(d + 2, 4)]
  var changes:Array[Change] = []
  #prints(pos, d, dir, outputs[pos])
  #return  changes
  var p := outputs[pos]
  var removed:PathCell = null
  while p != pos:
    var prev = p + dir
    if prev == pos:
      # add new tile
      var spare:PathCell = spares.pop_front()
      changes.append(Change.new(ChangeType.ADD, p, d, spare))
      cells[p] = spare
      break;

    var cell = cells.get(prev)
    if not cell: break
    cells.erase(prev)
    if not removed:
      removed = cell
      changes.append(Change.new(ChangeType.DELETE, prev, d, cell))
    else:
      cells[p] = cell
      changes.append(Change.new(ChangeType.MOVE, prev, d, cell))
    p = prev
    spares.append(removed)
  return changes
