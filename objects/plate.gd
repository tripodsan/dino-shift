@tool
extends Item
class_name Plate

@onready var collision: CollisionShape3D = $collision

@onready var _visuals:Dictionary[ItemData.TYPE, MeshInstance3D] = {
  ItemData.TYPE.PLATE_0000: $'body/plates/plate_0000',
  ItemData.TYPE.PLATE_0001: $'body/plates/plate_0001',
  ItemData.TYPE.PLATE_0011: $'body/plates/plate_0011',
  ItemData.TYPE.PLATE_0101: $'body/plates/plate_0101',
  ItemData.TYPE.PLATE_0111: $'body/plates/plate_0111',
  ItemData.TYPE.PLATE_1111: $'body/plates/plate_1111',
  ItemData.TYPE.ROCK_0000 : $'body/plates/rock_0000',
  ItemData.TYPE.ROCK_0001 : $'body/plates/rock_0001',
  ItemData.TYPE.ROCK_0011 : $'body/plates/rock_0011',
  ItemData.TYPE.ROCK_0101 : $'body/plates/rock_0101',
  ItemData.TYPE.ROCK_0111 : $'body/plates/rock_0111',
  ItemData.TYPE.ROCK_1111 : $'body/plates/rock_1111',
}

signal hover_enter()
signal hover_exit()

var _visible_node:Node3D = null

func _ready() -> void:
  collision.disabled = true
  for n:Node3D in $body/plates.get_children():
    n.visible= false
    n.position = Vector3(0, -0.25, 0)
    n.scale = Vector3(0.95, 1.0, 0.95)
  _update_visual()

func set_rot_animated(r:int, tween = null)->Tween:
  set_rot(r)
  if _rot_modified and _visible_node:
    _rot_modified = false
    if not tween:
      tween = create_tween().set_ease(Tween.EASE_IN_OUT)
    Global.animate_rot_y(tween, _visible_node, rot)
    return tween
  return null

func _process(_delta: float) -> void:
  if _rot_modified or _type_modified:
    _rot_modified = false
    _type_modified = false
    _update_visual()

func _update_visual()->void:
  if _visible_node: _visible_node.visible = false
  _visible_node = _visuals.get(type, null)
  if _visible_node:
    _visible_node.visible = true
    _visible_node.rotation_degrees.y = -rot * 90

func enable_hover(enable:bool)->void:
  collision.disabled = not enable

func _on_mouse_entered() -> void:
  hover_enter.emit()

func _on_mouse_exited() -> void:
  hover_exit.emit()
