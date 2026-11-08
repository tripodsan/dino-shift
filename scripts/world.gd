extends Node3D
class_name World

@export var current_level:Level

@onready var sim: LevelSim = $sim

func _ready() -> void:
  load_level()

func load_level()->void:
  sim.init(current_level.default_data)
  current_level.init(sim)

func _unhandled_key_input(event):
  if event.is_action_pressed("rotate_left"):
    current_level.rotate_spare(-1)
  elif event.is_action_pressed("rotate_right"):
    current_level.rotate_spare(1)
  elif event.is_action_pressed("skip"):
    current_level.perform_move(Vector2i.ZERO, true)
