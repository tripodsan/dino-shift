extends PanelContainer
class_name LevelFileDialog

@onready var level_list = $vbox/level_list
@onready var lab_save_title = $vbox/lab_save_title
@onready var lab_load_title = $vbox/lab_load_title
@onready var filename_group: VBoxContainer = $vbox/filename_group
@onready var edit_filename: LineEdit = $vbox/filename_group/edit_filename

const LEVEL_DIR := 'res://levels/'

signal level_selected(path:String)

var _save_mode:bool = false
var _file_hint:String = ''

func _ready():
  hide()

func open(save:bool = false, hint:String = ''):
  prints('save', save, 'hint', hint)
  _save_mode = save
  lab_save_title.visible = _save_mode
  lab_load_title.visible = not _save_mode
  filename_group.visible = _save_mode
  _file_hint = hint
  show()
  init_level_list()
  level_list.grab_focus()

func close():
  level_selected.emit('')
  hide()

func init_level_list():
  level_list.clear()
  var selected_idx:int = -1
  for file_name:String in DirAccess.get_files_at(LEVEL_DIR):
    if file_name.ends_with('.tres'):
      var idx:int = level_list.add_item(file_name.left(-5))
      if LEVEL_DIR + file_name == _file_hint:
        selected_idx = idx
  if selected_idx >=0:
    level_list.select(selected_idx)
    _on_level_list_item_selected(selected_idx)


func _unhandled_key_input(event):
  if event.is_action_pressed('ui_cancel'):
    close()

func _on_btn_ok_pressed():
  if _save_mode:
    var fileName:String = edit_filename.text
    if fileName.is_valid_filename():
      hide()
      level_selected.emit(LEVEL_DIR + fileName + '.tres')
    return

  var selected:PackedInt32Array = level_list.get_selected_items()
  if not selected.is_empty():
    hide()
    var file_name:String = level_list.get_item_text(selected[0])
    level_selected.emit(LEVEL_DIR + file_name + '.tres')

func _on_btn_cancel_pressed():
  close()

func _on_level_list_item_selected(index: int) -> void:
  if _save_mode:
    edit_filename.text = level_list.get_item_text(index)

func _on_level_list_item_activated(index: int) -> void:
  if index >= 0:
    _on_level_list_item_selected(index)
    _on_btn_ok_pressed()
