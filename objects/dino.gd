extends Feature
class_name Dino

@onready var indicator: Node3D = $indicator
@onready var ind0: MeshInstance3D = $indicator/triangle
@onready var ind1: MeshInstance3D = $indicator/stem
@onready var debug: Node3D = $debug

var types:Dictionary[ItemData.TYPE, Dictionary] = {
  ItemData.TYPE.DINO: {
    'scn': preload('res://objects/dino_baby.tscn'),
    'mat': preload('res://objects/indicator_dino.material'),
  },
  ItemData.TYPE.TREX: {
    'scn': preload('res://objects/dino_trex.tscn'),
    'mat': preload('res://objects/indicator_trex.material')
  },
  ItemData.TYPE.RAPTOR: {
    'scn': preload('res://objects/dino_raptor.tscn'),
    'mat': preload('res://objects/indicator_raptor.material')
  }
}

@onready var visual: DinoVisual = $visual
@onready var bubble: MeshInstance3D = $bubble

signal mouse_entered()
signal mouse_exited()
signal mouse_clicked()

var auto_look_at_camera:bool = true
var indicator_highlighted:Material = preload('res://objects/indicator_dino_hi.material')


func set_hint_skull(enable:bool)->void:
  if visual:
    visual.set_hint_skull(enable)

func _ready() -> void:
  if not Engine.is_editor_hint():
    debug.queue_free()
    debug = null
  indicator.visible = false
  if visual:
    remove_child(visual)
    visual.queue_free()
  bubble.hide()

  visual = types[type].scn.instantiate()
  visual.rotation_degrees.y = -rot * 90
  set_indicator_material(types[type].mat)
  add_child(visual)
  #welcome_animation()

  if type != ItemData.TYPE.DINO:
    $detector.queue_free()

func set_indicator_material(mat:Material)->void:
  ind0.material_override = mat
  ind1.material_override = mat

func set_indicator(pos:Vector2i, dir:int)->void:
  pos -= Global.DIRS[dir]
  if dir < 0:
    indicator.visible = false
  else:
    indicator.visible = true
    indicator.global_position = Vector3(pos.x, 0, pos.y)
    indicator.global_rotation_degrees.y = -dir * 90

func set_rot_animated(r:int, tween:Tween = null)->Tween:
  set_rot(r)
  if _rot_modified:
    _rot_modified = false
    if not tween:
      tween = create_tween().set_ease(Tween.EASE_IN_OUT)
    Global.animate_rot_y(tween, visual, rot)
    return tween
  return null

func _process(_delta: float) -> void:
  if _rot_modified and visual:
    _rot_modified = false
    visual.rotation_degrees.y = -rot * 90

func _on_detector_mouse_entered() -> void:
  if auto_look_at_camera:
    set_indicator_material(indicator_highlighted)
    visual.look_at_camera(rot)
    CursorController.set_shape(&'walk')
  mouse_entered.emit()

func _on_detector_mouse_exited() -> void:
  if auto_look_at_camera:
    set_indicator_material(types[type].mat)
    visual.look_at_camera(-1)
    CursorController.set_default_shape()
  mouse_exited.emit()

@warning_ignore('unused_parameter')
func _on_detector_input_event(camera: Node, event: InputEvent, event_position: Vector3, normal: Vector3, shape_idx: int) -> void:
  if event is InputEventMouseButton and event.is_released() and event.button_index == MOUSE_BUTTON_LEFT:
    mouse_clicked.emit()


func welcome_animation()->void:
  auto_look_at_camera = false
  bubble.show()
  visual.look_at_camera(rot)
  await get_tree().create_timer(2).timeout
  visual.look_at_camera(-1)
  auto_look_at_camera = true
  bubble.hide()
