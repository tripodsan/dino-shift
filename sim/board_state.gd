extends RefCounted
class_name BoardState

enum ChangeType { MOVE, ADD, DELETE }

class PathCell extends RefCounted:
  var id:int
  var mask:int
  var fixed:bool
  func _init(m_id:int, m_mask:int, p_fixed:bool):
    id = m_id
    mask = m_mask
    fixed = p_fixed

class Change extends RefCounted:
  var type:ChangeType
  var cell:PathCell

  # new position
  var pos:Vector2i

  # direction of the change
  var dir:int

  func _init(t:ChangeType, p:Vector2i, d:int, c:PathCell):
    type = t
    pos = p
    dir = d
    cell = c

  func _to_string() -> String:
    return '%s[%d](%s->%d)' % [ChangeType.find_key(type), cell.id, pos, dir]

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

func _rotate_mask(m:int, d:int)->int:
  for i in posmod(d, 4):
    m = (m >> 1) | (m << 3)&0xf
  return m

func _get_mask(pd:PlateData)->int:
  return _rotate_mask(pd.path_mask, pd.rot)

func _init_board(data:LevelData)->void:
  for pos:Vector2i in data.plates:
    var pd:PlateData = data.plates[pos]
    cells[pos] = PathCell.new(pd.id, _get_mask(pd), pd.fixed)

  for pos:Vector2i in data.features:
    var pd:FeatureData = data.features[pos]
    if pd.type == FeatureData.TYPE.SPAWN:
      pawns[pos] = pd.rot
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
  c.mask = _rotate_mask(m, d)
  prints('rotate spare %d: %s -> %s' % [d, String.num_int64(m, 2).pad_zeros(4), String.num_int64(c.mask, 2).pad_zeros(4)])

func make_move(pos:Vector2i)->Array[Change]:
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
      changes.append(Change.new(ChangeType.ADD, p, d, spare))
      cells[p] = spare
      break;

    var cell:PathCell = cells[prev]
    cells.erase(prev)
    if not removed:
      removed = cell
      changes.append(Change.new(ChangeType.DELETE, prev, d, cell))
    else:
      cells[p] = cell
      changes.append(Change.new(ChangeType.MOVE, p, d, cell))
    p = prev
  assert(removed)
  spares.append(removed)
  return changes
