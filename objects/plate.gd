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
  ItemData.TYPE.PLATE_0000_CRACKED: $'body/plates/plate_0000_cracked',
  ItemData.TYPE.PLATE_0001_CRACKED: $'body/plates/plate_0001_cracked',
  ItemData.TYPE.PLATE_0011_CRACKED: $'body/plates/plate_0011_cracked',
  ItemData.TYPE.PLATE_0101_CRACKED: $'body/plates/plate_0101_cracked',
  ItemData.TYPE.PLATE_0111_CRACKED: $'body/plates/plate_0111_cracked',
  ItemData.TYPE.PLATE_1111_CRACKED: $'body/plates/plate_1111_cracked',
  ItemData.TYPE.ROCK_0000_CRACKED : $'body/plates/rock_0000_cracked',
  ItemData.TYPE.ROCK_0001_CRACKED : $'body/plates/rock_0001_cracked',
  ItemData.TYPE.ROCK_0011_CRACKED : $'body/plates/rock_0011_cracked',
  ItemData.TYPE.ROCK_0101_CRACKED : $'body/plates/rock_0101_cracked',
  ItemData.TYPE.ROCK_0111_CRACKED : $'body/plates/rock_0111_cracked',
  ItemData.TYPE.ROCK_1111_CRACKED : $'body/plates/rock_1111_cracked',
}

# ShaderMaterial using plate_cracks.gdshader
@export var crack_material: ShaderMaterial

# ShaderMaterial for the preview overlay
@export var preview_material: ShaderMaterial

signal hover_enter()
signal hover_exit()

var _visible_node:MeshInstance3D = null

@export var plate_preview:bool = false:
  set(value):
    if plate_preview != value:
      plate_preview = value
      _type_modified = true

const NORMAL_SCALE := Vector3(0.95, 1.0, 0.95)
const NORMAL_POSITION := Vector3(0, -0.25, 0)
const PREVIEW_SCALE := Vector3(0.9, 1.0, 0.9)

func _ready() -> void:
  plate_preview = false
  collision.disabled = true
  for n:MeshInstance3D in $body/plates.get_children():
    n.visible= false
    n.position = NORMAL_POSITION
    n.scale = NORMAL_SCALE
    if n.name.ends_with('_cracked'):
      n.material_overlay = null
      n.set_surface_override_material(1, crack_material)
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

func set_cracked(cracked:bool)->void:
  if cracked:
    type = (type | ItemData.MASK_CRACKED) as ItemData.TYPE
  else:
    type = (type & ~ItemData.MASK_CRACKED) as ItemData.TYPE

func _process(_delta: float) -> void:
  if _rot_modified or _type_modified:
    _rot_modified = false
    _type_modified = false
    _update_visual()
  if plate_preview and _visible_node:
    _visible_node.position = NORMAL_POSITION + Vector3(0.0, sin(Time.get_ticks_msec() / 500.0) * 0.04, 0.0)


func _update_visual()->void:
  if _visible_node: _visible_node.visible = false
  _visible_node = _visuals.get(type, null)
  if _visible_node:
    _visible_node.visible = true
    _visible_node.rotation_degrees.y = -rot * 90
    if plate_preview:
      _visible_node.material_overlay = preview_material
      _visible_node.scale = PREVIEW_SCALE
    else:
      _visible_node.material_overlay = null
      _visible_node.scale = NORMAL_SCALE
      _visible_node.position = NORMAL_POSITION

func enable_hover(enable:bool)->void:
  collision.disabled = not enable

func _on_mouse_entered() -> void:
  hover_enter.emit()

func _on_mouse_exited() -> void:
  hover_exit.emit()
