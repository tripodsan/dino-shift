extends Node3D

@onready var plate: Plate = $plate

@export var world:World

func _ready() -> void:
  world.spare_changed.connect(_on_spare_changed)

func _on_spare_changed(p:Plate)->void:
  if plate.type != p.type:
    plate.type = p.type
    plate.rot = p.rot
  else:
    plate.set_rot_animated(p.rot)
