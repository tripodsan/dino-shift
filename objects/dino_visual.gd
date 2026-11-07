extends Node3D
class_name DinoVisual

@onready var anim: AnimationPlayer = $anim

func _ready() -> void:
  anim.play(&'idle')
