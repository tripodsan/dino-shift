extends Node2D


class DictItem:
  var pos:Vector2i
  var obj:Object
  func _init(p_pos:Vector2i, p_obj:Object):
    pos = p_pos
    obj = p_obj

var items:Dictionary[Vector2i, DictItem]
var items_by_obj:Dictionary[Object, DictItem]

var selected:DictItem = null

func add_item(pos:Vector2i, obj:Object)->void:
  assert(not items.has(pos))
  prints(pos)
  var i:DictItem = DictItem.new(pos, obj)
  items[pos] = i
  items_by_obj[obj] = i

func deselect()->Object:
  if selected:
    var ret:Object = selected.obj
    selected = null
    return ret
  return null

func select(obj:Object)->Object:
  var ret = deselect()
  selected = items_by_obj.get(obj)
  return ret

func get_selected()->Object:
  return selected.obj if selected else null

func select_first()->Object:
  selected = items.values()[0]
  return selected.obj

const CROSS_WEIGHT := 2

func select_neighbour(obj:Object, d:int) -> Object:
  var item:DictItem = items_by_obj.get(obj)
  var pos:Vector2i = item.pos
  var dir:Vector2i = Global.DIRS[d]
  var best: Variant = null
  var best_score := INT32_MAX
  for c:Vector2i in items.keys():
    var delta := c - pos
    var main := delta.x * dir.x + delta.y * dir.y         # distance along the pressed axis
    if main <= 0:
      continue
    var cross := absi(delta.x * dir.y + delta.y * dir.x)  # offset on the other axis
    var score := main + cross * CROSS_WEIGHT
    if score < best_score:
      best_score = score
      best = c
  if best == null:
    return null
  selected = items[best]
  return selected.obj


# -------------------------------------------------
# test

func cart2map(v:Vector2)->Vector2i:
  return Vector2i((v.x - 16) / 32, (v.y - 16) / 32)

func _ready() -> void:
  for n:Sprite2D in get_children():
    var pos = cart2map(n.position)
    add_item(pos, n)

func _unhandled_input(event):
  if event.is_action_pressed('plate_left'):
    move_spare(2)
  elif event.is_action_pressed('plate_right'):
    move_spare(0)
  elif event.is_action_pressed('plate_up'):
    move_spare(3)
  elif event.is_action_pressed('plate_down'):
    move_spare(1)

func move_spare(d:int)->void:
  var n:Sprite2D = get_selected()
  var next:Sprite2D
  if not n:
    next = select_first()
  else:
    next = select_neighbour(n, d)
    if next:
      n.modulate = Color.WHITE
  if next:
    next.modulate = Color.GREEN
