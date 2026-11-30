extends Node3D
class_name DinoVisual

@onready var anim: AnimationPlayer = $anim

@onready var skull: MeshInstance3D = $skull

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
