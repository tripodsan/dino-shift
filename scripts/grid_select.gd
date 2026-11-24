extends RefCounted
class_name GridSelect

const CROSS_WEIGHT := 2

class GSItem:
  var pos:Vector2i
  var obj:Object
  func _init(p_pos:Vector2i, p_obj:Object):
    pos = p_pos
    obj = p_obj

var items:Dictionary[Vector2i, GSItem]
var items_by_obj:Dictionary[Object, GSItem]

var selected:GSItem = null

func add_item(pos:Vector2i, obj:Object)->GSItem:
  assert(not items.has(pos))
  var i:GSItem = GSItem.new(pos, obj)
  items[pos] = i
  items_by_obj[obj] = i
  return i

func deselect()->GSItem:
  if selected:
    var ret:GSItem = selected
    selected = null
    return ret
  return null

func select_obj(obj:Object)->GSItem:
  var ret = deselect()
  selected = items_by_obj.get(obj)
  return ret

func get_item_by_obj(obj:Object)->GSItem:
  return items_by_obj.get(obj)

func get_item_by_pos(pos:Vector2i)->GSItem:
  return items.get(pos)

func get_selected()->GSItem:
  return selected

func select_first()->GSItem:
  selected = items.values()[0]
  return selected

func select_neighbour(item:GSItem, d:int) -> GSItem:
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
  return selected
