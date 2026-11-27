extends Node3D
class_name DinoVisual

@onready var anim: AnimationPlayer = $anim

@onready var skull: MeshInstance3D = $skull

func set_hint_skull(enable:bool)->void:
  skull.visible = enable

func _ready() -> void:
  anim.play(&'idle')
  skull.visible = false
