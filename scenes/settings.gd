extends Control

@onready var dlg_settings: UIDialogSettings = $MarginContainer/dlg_settings

func _ready() -> void:
  GameController.set_state(GameController.STATE.SETTINGS)
  dlg_settings.open()

func _on_dlg_settings_settings_applied(_applied: bool) -> void:
  GameController.show_title()
