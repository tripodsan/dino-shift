extends Control

@onready var btn_exit: Button = $VBoxContainer/btn_exit

func _ready() -> void:
  GameController.set_state(GameController.STATE.TITLE)
  CursorController.set_default_shape()
  Global.grab_first_focus(self)
  if OS.get_name() == 'Web':
    btn_exit.hide()

func _on_btn_start_pressed() -> void:
  #if GameController.current_level == null:
    #GameController.start_game()
  #else:
  GameController.show_level_select()

func _on_btn_exit_pressed() -> void:
  GameController.exit_game()

func _on_btn_lvl_pressed() -> void:
  GameController.open_level_edit()

func _on_btn_credits_pressed() -> void:
  GameController.show_credits()

func _on_btn_settings_pressed() -> void:
  GameController.show_settings()
