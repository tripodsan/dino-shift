extends Node3D

@onready var world: World = $world
@onready var gui: GameGui = %gui

func _ready() -> void:
  GameController.set_state(GameController.STATE.PLAY)
  gui.continue_pressed.connect(show_pause_menu.bind(false))
  gui.restart_pressed.connect(restart_level)
  gui.next_level_pressed.connect(next_level)
  gui.exit_pressed.connect(exit_game)
  gui.exit_to_editor_pressed.connect(exit_to_editor)
  world.level_completed.connect(_on_level_completed)
  world.level_failed.connect(_on_level_failed)

func _unhandled_input(event: InputEvent) -> void:
  if event.is_action_pressed('menu'):
    if GameController.state == GameController.STATE.PLAY:
      show_pause_menu(true)
    elif GameController.state == GameController.STATE.PAUSED:
      show_pause_menu(false)

func show_pause_menu(p_show:bool)->void:
  if p_show:
    GameController.set_state(GameController.STATE.PAUSED)
    get_tree().paused = true
    gui.show_menu(true)
  else:
    GameController.set_state(GameController.STATE.PLAY)
    get_tree().paused = false
    gui.close_all()

func restart_level():
  world.restart_level()
  show_pause_menu(false)

func next_level():
  show_pause_menu(false)
  if not world.next_level():
    GameController.set_state(GameController.STATE.REGION_CLEARED)
    get_tree().paused = true
    gui.show_thank_you()

func exit_game():
  GameController.show_title()

func exit_to_editor():
  GameController.open_level_edit()

# --------------------------------
# game events

func _on_level_completed()->void:
  GameController.set_state(GameController.STATE.LEVEL_SUCCESS)
  get_tree().paused = true
  if not GameController.editor_level:
    var best:int = GameController.save_file.set_level_best(world.sim.data.level_id, world.sim.get_step_count())
    world.sim.set_best_score(best)
  gui.show_success()

func _on_level_failed(event:BoardState.Event)->void:
  GameController.set_state(GameController.STATE.LEVEL_FAILED)
  get_tree().paused = true
  gui.show_failed(event)

func _on_btn_pass_pressed() -> void:
  world.game_skip()

func _on_btn_restart_pressed() -> void:
  restart_level()

func _on_btn_menu_pressed() -> void:
  show_pause_menu(true)

func _on_btn_undo_pressed() -> void:
  world.undo()
