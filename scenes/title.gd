extends Control

func _ready() -> void:
  GameController.set_state(GameController.STATE.TITLE)
  Global.grab_first_focus(self)

func _on_btn_start_pressed() -> void:
  #if GameController.current_level == null:
    #GameController.start_game()
  #else:
  GameController.show_level_select()

func _on_btn_exit_pressed() -> void:
  GameController.exit_game()

func _on_btn_lvl_pressed() -> void:
  GameController.open_level_edit()
