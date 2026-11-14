extends PanelContainer
class_name ShareLevelDialog

@onready var edit_code: TextEdit = $vbox/edit_code
@onready var btn_import: Button = $vbox/HBoxContainer/btn_import
@onready var lab_copied: Label = $vbox/HBoxContainer/MarginContainer/lab_copied
@onready var btn_copy: Button = $vbox/HBoxContainer/btn_copy

signal code_imported(code:String)

func _ready():
  hide()

func open(code:String)->void:
  edit_code.text = code
  lab_copied.visible = false
  _check_valid()
  edit_code.select_all()
  show()

func close()->void:
  code_imported.emit('')
  hide()

func _check_valid()->void:
  btn_import.disabled = edit_code.text == ''
  btn_copy.disabled = edit_code.text == ''

func _on_btn_import_pressed() -> void:
  code_imported.emit(edit_code.text)
  hide()

func _on_btn_cancel_pressed() -> void:
  close()

func _on_edit_code_text_changed() -> void:
  _check_valid()

func _on_btn_copy_pressed() -> void:
  DisplayServer.clipboard_set(edit_code.text)
  lab_copied.visible = true
  await get_tree().create_timer(1.0).timeout
  close()

func _on_btn_paste_pressed() -> void:
  edit_code.text = DisplayServer.clipboard_get()
  _check_valid()
