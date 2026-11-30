extends Node3D
class_name DinoVisual

@onready var anim: AnimationPlayer = $anim

@onready var skull: MeshInstance3D = $skull

signal mouse_entered()
signal mouse_exited()
signal mouse_clicked()

func set_hint_skull(enable:bool)->void:
  skull.visible = enable

func _ready() -> void:
  anim.play(&'idle')
  skull.visible = false

# -------------------------------
# look camera

const LOOK_SPEED = 2.0

var _look_anim:StringName = ''

func look_at_camera(dir:int)->void:
  if dir < 0:
    if _look_anim:
      anim.play(_look_anim, -1, -LOOK_SPEED, true)
      anim.queue('idle')
      _look_anim = ''
  elif dir < 4:
    _look_anim = 'look_camera_%d' % dir
    anim.play(_look_anim, -1, LOOK_SPEED)

func _on_detector_mouse_entered() -> void:
  mouse_entered.emit()

func _on_detector_mouse_exited() -> void:
  mouse_exited.emit()

@warning_ignore('unused_parameter')
func _on_detector_input_event(camera: Node, event: InputEvent, event_position: Vector3, normal: Vector3, shape_idx: int) -> void:
  if event is InputEventMouseButton and event.is_released() and event.button_index == MOUSE_BUTTON_LEFT:
    mouse_clicked.emit()
