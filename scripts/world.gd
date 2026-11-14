extends Node3D
class_name World

@export var current_level:Level

@onready var sim: LevelSim = $sim

signal level_completed()

signal level_failed(event:BoardState.Event)

func _ready() -> void:
  if GameController.editor_level:
    current_level.default_data = GameController.editor_level
  load_level()

func load_level()->void:
  sim.init(current_level.default_data)
  current_level.init(sim)
  # todo - looks weird
  current_level.level_completed.connect(level_completed.emit)
  current_level.level_failed.connect(level_failed.emit)

func _unhandled_key_input(event):
  if event.is_action_pressed("rotate_left"):
    current_level.rotate_spare(-1)
  elif event.is_action_pressed("rotate_right"):
    current_level.rotate_spare(1)
  elif event.is_action_pressed("skip"):
    current_level.perform_move(Vector2i.ZERO, true)

func restart_level():
  current_level.reset()
