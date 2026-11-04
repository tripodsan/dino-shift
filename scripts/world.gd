extends Node3D
class_name World

@export var current_level:Level

@onready var sim: LevelSim = $sim

func _ready() -> void:
  load_level()

func load_level()->void:
  sim.init(current_level.default_data)
  current_level.init(sim)
