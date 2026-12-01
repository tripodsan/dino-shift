extends Node3D
class_name World

@onready var level: Level = $level
@onready var sim: LevelSim = $sim
@onready var vhs_effect: VhsRewindEffect = %vhs_effect

var level_data:LevelData

signal level_completed()

signal level_failed(event:BoardState.Event)

signal spare_changed(p:Plate)

func _ready() -> void:
  if GameController.editor_level:
    level_data = GameController.editor_level.duplicate(true)
  else:
    level_data = GameController.current_level.duplicate(true)
  load_level()
  level.level_completed.connect(level_completed.emit)
  level.level_failed.connect(level_failed.emit)
  level.arrow_hover_enter.connect(_on_arrow_hover_enter)
  level.arrow_hover_exit.connect(_on_arrow_hover_exit)

func load_level()->void:
  level.spare_changed.connect(_on_spare_changed)
  sim.init(level_data)
  level.init(sim)

func _unhandled_input(event):
  if event.is_action_pressed("rotate_left"):
    level.rotate_spare(-1)
  elif event.is_action_pressed("rotate_right"):
    level.rotate_spare(1)
  elif event.is_action_pressed("skip"):
    game_skip()
  elif event.is_action_pressed("submit"):
    level.submit_spare()
  elif event.is_action_pressed('plate_left'):
    level.move_spare(2)
  elif event.is_action_pressed('plate_right'):
    level.move_spare(0)
  elif event.is_action_pressed('plate_up'):
    level.move_spare(3)
  elif event.is_action_pressed('plate_down'):
    level.move_spare(1)
  elif event.is_action_pressed('undo_move'):
    undo()
  elif event.is_action_pressed('restart_level'):
    restart_level()

func game_skip():
  level.perform_move(Vector2i.ZERO, true)

func restart_level():
  level.reset()

func undo()->void:
  if GameController.state != GameController.STATE.PLAY or not level.can_undo():
    return
  GameController.set_state(GameController.STATE.UNDO)
  vhs_effect.play()
  level.freeze()
  await get_tree().create_timer(.8).timeout
  level.undo()
  GameController.set_state(GameController.STATE.PLAY)

func next_level()->bool:
  level_data = GameController.advance_level()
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

func _on_arrow_hover_enter(arrow:Arrow)->void:
  CursorController.set_direction(arrow.dir)
  level.select_arrow(arrow)

func _on_arrow_hover_exit(arrow:Arrow)->void:
  CursorController.set_default_shape()
  level.deselect_arrow(arrow)
