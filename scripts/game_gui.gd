extends Control
class_name GameGui

@onready var ui_pause: Control = $ui_pause
@onready var ui_failed: UIFailed = $ui_failed
@onready var ui_success: Control = $ui_success
@onready var ui_thank_you: CenterContainer = $ui_thank_you
@onready var ui_settings: UIDialogSettings = $ui_settings

@onready var all_ui:Array[Control] = [
  ui_pause,
  ui_failed,
  ui_success,
  ui_thank_you,
  ui_settings
]

signal continue_pressed()
signal restart_pressed()
signal exit_pressed()
signal exit_to_editor_pressed()
signal next_level_pressed()

func _ready() -> void:
  close_all()

func show_menu(p_show:bool)->void:
  ui_pause.visible = p_show
  if p_show:
    ui_pause.find_next_valid_focus().grab_focus()

func show_success()->void:
  ui_success.visible = true
  ui_success.find_next_valid_focus().grab_focus()

func show_settings()->void:
  ui_pause.visible = false  # this is a bit a hack, but we don't want the focus to go back to the menu
  ui_settings.open()
  ui_settings.settings_applied.connect(_on_settings_applied, CONNECT_ONE_SHOT)

func _on_settings_applied(_applied:bool)->void:
  ui_pause.visible = true

func show_failed(event:BoardState.Event)->void:
  ui_failed.visible = true
  ui_failed.set_fail_reason(event)
  ui_failed.find_next_valid_focus().grab_focus()

func show_thank_you()->void:
  ui_thank_you.visible = true
  ui_thank_you.find_next_valid_focus().grab_focus()

func close_all()->void:
  for ctl:Control in all_ui:
    ctl.visible =false

func _on_btn_continue_pressed() -> void:
  continue_pressed.emit()

func _on_btn_restart_pressed() -> void:
  restart_pressed.emit()

func _on_btn_settings_pressed() -> void:
  show_settings()

func _on_btn_exit_to_title_pressed() -> void:
  exit_pressed.emit()

func _on_btn_next_level_pressed() -> void:
  next_level_pressed.emit()

func _on_btn_exit_to_editor_pressed() -> void:
  exit_to_editor_pressed.emit()
