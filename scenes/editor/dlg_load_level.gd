extends PanelContainer
class_name LevelFileDialog

@onready var level_list = $vbox/level_list
@onready var lab_save_title = $vbox/lab_save_title
@onready var lab_load_title = $vbox/lab_load_title

const LEVEL_DIR := 'res://levels/'

signal level_selected(path:String)

var _save_mode:bool = false

func _ready():
  hide()

func open(save:bool = false):
  _save_mode = save
  lab_save_title.visible = _save_mode
  lab_load_title.visible = not _save_mode
  show()
  init_level_list()
  level_list.grab_focus()

func close():
  level_selected.emit('')
  hide()

func init_level_list():
  level_list.clear()
  for file_name:String in DirAccess.get_files_at(LEVEL_DIR):
    level_list.add_item(file_name)


func _unhandled_key_input(event):
  if event.is_action_pressed('ui_cancel'):
    close()

func _on_btn_ok_pressed():
  var selected:PackedInt32Array = level_list.get_selected_items()
  if selected.is_empty():
    return
  hide()
  var file_name:String = level_list.get_item_text(selected[0])
  level_selected.emit(LEVEL_DIR + file_name)

func _on_btn_cancel_pressed():
  close()
