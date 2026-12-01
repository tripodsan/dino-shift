extends CenterContainer
class_name UIDialogSettings

@onready var btn_death_hints: CheckButton = %btn_death_hints
@onready var edit_vol_master: HSlider = %edit_vol_master
@onready var edit_vol_bgm: HSlider = %edit_vol_bgm
@onready var edit_vol_sfx: HSlider = %edit_vol_sfx
@onready var lab_clear_ok: Label = %lab_clear_ok
@onready var edit_clear_ok: HBoxContainer = %edit_clear_ok

signal settings_applied(applied:bool)

var _original_settings:GameSettings

func open():
  _original_settings = GameController.settings.duplicate()
  btn_death_hints.button_pressed = GameController.settings.show_death_hints
  edit_vol_master.value = GameController.settings.vol_master
  edit_vol_bgm.value = GameController.settings.vol_music
  edit_vol_sfx.value = GameController.settings.vol_sfx
  lab_clear_ok.hide()
  edit_clear_ok.hide()
  show()

func close(apply:bool)->void:
  if not apply:
    GameController.settings.revert(_original_settings)
  else:
    GameController.save_settings()
  hide()
  settings_applied.emit(apply)

func _unhandled_key_input(event: InputEvent) -> void:
  if not visible: return
  if event.is_action_pressed('menu'):
    _on_btn_back_pressed()
  elif event.is_action_pressed('ui_accept'):
    _on_btn_ok_pressed()

func _on_btn_ok_pressed() -> void:
  close(true)

func _on_btn_back_pressed() -> void:
  close(false)

# -------------------------------------
# updates
func _on_btn_death_hints_toggled(toggled_on: bool) -> void:
  GameController.settings.show_death_hints = toggled_on
  SoundController.play_sfx(&'ui_btn_click')

func _on_edit_vol_master_value_changed(value: float) -> void:
  GameController.settings.vol_master = value
  SoundController.play_sfx(&'ui_btn_focus')

func _on_edit_vol_bgm_value_changed(value: float) -> void:
  GameController.settings.vol_music = value
  SoundController.play_sfx(&'ui_btn_focus')

func _on_edit_vol_sfx_value_changed(value: float) -> void:
  GameController.settings.vol_sfx = value
  SoundController.play_sfx(&'ui_btn_focus')

func _on_btn_clear_pressed() -> void:
  lab_clear_ok.show()
  edit_clear_ok.show()

func _on_btn_clear_ok_pressed() -> void:
  lab_clear_ok.hide()
  edit_clear_ok.hide()
  GameController.save_file.clear()

func _on_btn_clear_cancel_pressed() -> void:
  lab_clear_ok.hide()
  edit_clear_ok.hide()
