extends Node3D
class_name World

@onready var level: Level = $level
@onready var sim: LevelSim = $sim

var level_data:LevelData

signal level_completed()

signal level_failed(event:BoardState.Event)

signal spare_changed(p:Plate)

func _ready() -> void:
  if GameController.editor_level:
    level_data = GameController.editor_level
  else:
    level_data = GameController.get_next_level()
  load_level.call_deferred()

func load_level()->void:
  level.spare_changed.connect(_on_spare_changed)
  sim.init(level_data)
  level.init(sim)
  # todo - looks weird
  level.level_completed.connect(level_completed.emit)
  level.level_failed.connect(level_failed.emit)

func _unhandled_key_input(event):
  if event.is_action_pressed("rotate_left"):
    level.rotate_spare(-1)
  elif event.is_action_pressed("rotate_right"):
    level.rotate_spare(1)
  elif event.is_action_pressed("skip"):
    game_skip()

func game_skip():
  level.perform_move(Vector2i.ZERO, true)

func restart_level():
  level.reset()

func next_level()->bool:
  level_data = GameController.WORLD_01.next_after(level_data)
  if level_data == null:
    return false
  sim.init(level_data)
  level.clear()
  level.init(sim)
  return true

func _on_spare_changed(p:Plate)->void:
  spare_changed.emit(p)

func _on_btn_rot_ccw_pressed() -> void:
  level.rotate_spare(-1)

func _on_btn_rot_cw_pressed() -> void:
  level.rotate_spare(1)
