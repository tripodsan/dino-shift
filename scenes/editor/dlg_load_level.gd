extends PanelContainer
class_name LevelFileDialog

@onready var level_list = $vbox/level_list
@onready var lab_save_title = $vbox/lab_save_title
@onready var lab_load_title = $vbox/lab_load_title
@onready var filename_group: VBoxContainer = $vbox/filename_group
@onready var edit_filename: LineEdit = $vbox/filename_group/edit_filename
@onready var col_select: TabBar = $vbox/col_select

const GAME_LEVEL_DIR := 'res://levels/'
const USER_LEVEL_DIR := 'user://levels/'

signal level_selected(path:String)

var _save_mode:bool = false
var _file_hint:String = ''

var _files:Dictionary = {}

func _ready():
  hide()

func can_save_game_levels()->bool:
  return OS.has_feature("editor_runtime")

func open(save:bool = false, hint:String = ''):
  prints('save', save, 'hint', hint)
  _save_mode = save
  lab_save_title.visible = _save_mode
  lab_load_title.visible = not _save_mode
  filename_group.visible = _save_mode
  _file_hint = hint
  if _save_mode and not can_save_game_levels():
    col_select.set_tab_disabled(1, true)
    col_select.current_tab = 0
  else:
    col_select.set_tab_disabled(1, false)

  show()
  init_level_list()
  level_list.grab_focus()

func close():
  level_selected.emit('')
  hide()

func _collection_root()->String:
  return GAME_LEVEL_DIR if col_select.current_tab == 1 else USER_LEVEL_DIR

func _is_visited_level(_p:String)->bool:
  return true

func init_level_list():
  level_list.clear()
  _files.clear()
  var selected_idx:int = -1
  var root:String = _collection_root()
  for file_name:String in ResourceLoader.list_directory(root):
    if file_name.ends_with('.tres'):
      var path:String = _collection_root() + file_name
      if root == GAME_LEVEL_DIR and not _is_visited_level(path):
        continue
      var idx:int = level_list.add_item(file_name.left(-5))
      _files[idx] = path
      if path == _file_hint:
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
      level_selected.emit(_collection_root() + fileName + '.tres')
    return

  var selected:PackedInt32Array = level_list.get_selected_items()
  if not selected.is_empty():
    hide()
    level_selected.emit(_files[selected[0]])

func _on_btn_cancel_pressed():
  close()

func _on_level_list_item_selected(index: int) -> void:
  if _save_mode:
    edit_filename.text = level_list.get_item_text(index)

func _on_level_list_item_activated(index: int) -> void:
  if index >= 0:
    _on_level_list_item_selected(index)
    _on_btn_ok_pressed()

func _on_tab_bar_tab_changed(_tab: int) -> void:
  init_level_list()
