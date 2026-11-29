extends Control

func _ready() -> void:
  GameController.set_state(GameController.STATE.CREDITS)

func _unhandled_key_input(event: InputEvent) -> void:
  if event.is_action_pressed('menu'):
    GameController.show_title()

func _on_btn_back_pressed() -> void:
  GameController.show_title()

func _on_story_meta_clicked(meta: Variant) -> void:
  OS.shell_open(str(meta))
