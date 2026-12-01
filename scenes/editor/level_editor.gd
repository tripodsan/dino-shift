extends Node3D
class_name LevelEditor

@export var item_list:MeshLibraryList
@export var camera:Camera3D
@onready var cursor: MeshInstance3D = $cursor
@onready var board: Board = $board

@onready var btn_save: Button = %btn_save # todo: use observer
@onready var lab_level_title: Label = %lab_level_title

@onready var dlg_level_file:LevelFileDialog = %dlg_level_file
@onready var dlg_share: ShareLevelDialog = %dlg_share
@onready var dlg_settings: LevelSettingsDialog = %dlg_settings
@onready var dlg_alert: EditorAlertDialog = %dlg_alert
@onready var dlg_item_settings: LevelItemSettingsDialog = %dlg_item_settings
@onready var info_item_settings: Label = %info_item_settings
@onready var info_bug_warning: Label = %info_bug_warning

var SPARE_RECT = Rect2i(-6, 2, 5, 5)

var _spares:Dictionary[Vector2i, ItemData]

var level_data:LevelData = LevelData.new()

var next_level_data_id:int = 0

var ground := Plane(Vector3.UP, 0)

# lookup table for the current mode
var level_lut:Dictionary[Vector2i, ItemData]

var cursor_meta:ItemData
var cursor_node:Item
var cursor_pos:Vector2i

func _ready() -> void:
  if GameController.editor_level:
    level_data = GameController.editor_level
  cursor.hide()
  _enter_plate_mode()
  _init_board()
  _mark_modified(level_data.modified)
  GameController.set_state(GameController.STATE.LEVEL_EDITOR)
  info_item_settings.hide()
  info_bug_warning.show()

func _init_board():
  board.reset()
  board.load_level(level_data)
  _load_spares()
  next_level_data_id = level_data.max_id + 1
  _reset_cursor()
  _update_title()

func _enter_plate_mode():
  level_lut = level_data.plates

func _enter_feature_mode():
  level_lut = level_data.features

func _reset_cursor():
  if cursor_node:
    cursor_node.queue_free()
  item_list.deselect_all()
  cursor_node = null
  cursor_meta = null
  _enter_plate_mode()

func _unhandled_input(event: InputEvent) -> void:
  if event is InputEventMouseMotion:
    var from := camera.project_ray_origin(event.position)
    var dir := camera.project_ray_normal(event.position)
    var hit = ground.intersects_ray(from, dir)
    var pos:Vector3i = hit.snappedf(1.0)
    var new_pos:Vector2i = Vector2i(pos.x, pos.z)
    if new_pos == cursor_pos: return
    if cursor_node: cursor_node.hide()
    cursor.hide()
    cursor_pos = new_pos
    if level_lut.has(cursor_pos) or _spares.has(cursor_pos):
      SoundController.play_sfx(&'ui_move_plate')
      cursor.show()
      cursor.position = pos
    elif cursor_node:
      cursor_node.show()
      cursor_node.position = pos

  if event.is_action_pressed('ui_cancel'):
    _reset_cursor()

  elif event.is_action_pressed('editor_add_plate'):
    if not cursor_node: return
    if level_lut.has(cursor_pos) || _spares.has(cursor_pos): return
    var d:ItemData = cursor_meta.duplicate()
    d.id = next_level_data_id
    if SPARE_RECT.has_point(cursor_pos):
      if not d.is_plate() or d.is_fixed():
        return
      board.add_plate(d.id, cursor_node)
      level_data.spares.append(d)
      _spares[cursor_pos] = d
    elif d.is_plate():
      board.add_plate(d.id, cursor_node)
      level_data.plates[cursor_pos] = d
    else:
      board.add_feature(d.id, cursor_node)
      level_lut[cursor_pos] = d
    cursor_node.show()
    cursor_node.position = Vector3(cursor_pos.x, 0, cursor_pos.y)
    cursor.show()
    cursor.position = Vector3(cursor_pos.x, 0, cursor_pos.y)
    SoundController.play_sfx(&'ui_btn_click')

    _mark_modified()
    level_data.max_id = next_level_data_id
    next_level_data_id += 1
    cursor_node = null
    if not item_list.get_selected_items().is_empty():
      _on_item_list_item_selected(item_list.get_selected_items()[0])

  elif event.is_action_pressed('editor_delete_plate'):
    if level_lut.has(cursor_pos):
      var d:ItemData = level_lut.get(cursor_pos)
      level_lut.erase(cursor_pos)
      _mark_modified()
      if d.is_plate():
        board.delete_plate(d.id)
      else:
        board.delete_feature(d.id)
      SoundController.play_sfx(&'ui_btn_click')
      return

    if SPARE_RECT.has_point(cursor_pos):
      var d:ItemData = _spares.get(cursor_pos)
      if d:
        level_data.spares.erase(d)
        _mark_modified()
        _spares.erase(cursor_pos)
        board.delete_plate(d.id)
        SoundController.play_sfx(&'ui_btn_click')

  elif event.is_action_pressed('rotate_left') and not event is InputEventMouseButton:
    _on_rotate(-1)
  elif event.is_action_pressed('rotate_right') and not event is InputEventMouseButton:
    _on_rotate(1)
  elif event.is_action_pressed('editor_edit_item'):
    SoundController.play_sfx(&'ui_btn_click')
    _on_item_edit()

func _load_spares()->void:
  var spare_idx:int = 0
  for d:ItemData in level_data.spares:
    var pos = SPARE_RECT.position + Vector2i(spare_idx % SPARE_RECT.size.x, spare_idx / SPARE_RECT.size.x)
    var p:Plate = board.get_plate(d.id)
    p.position = Vector3(pos.x, 0, pos.y)
    p.visible = true
    _spares[pos] = d
    spare_idx += 1

func _on_rotate(dir:int)->void:
  var d:ItemData = level_lut.get(cursor_pos)
  if d:
    d.rot = posmod(d.rot + dir, 4)
    _mark_modified()
    board.get_item_by_data(d).set_rot_animated(d.rot)
  elif cursor_node:
    cursor_meta.rot = posmod(cursor_meta.rot + dir, 4)
    cursor_node.set_rot_animated(cursor_meta.rot)
  SoundController.play_sfx(&'ui_rot_left' if dir < 0 else &'ui_rot_right')
  return

func _on_item_list_item_selected(index: int) -> void:
  var meta:ItemData = item_list.metadata.get(index)
  if cursor_meta and cursor_meta.type != meta.type:
    cursor_node.queue_free()
    cursor_node = null
  cursor_meta = meta
  if not cursor_node:
    if cursor_meta.is_feature():
      cursor_node = board.create_feature_node(cursor_pos, cursor_meta)
      cursor_node.hide()
      _enter_feature_mode()
    else:
      cursor_node = board.create_plate_node(cursor_pos, cursor_meta)
      cursor_node.hide()
      _enter_plate_mode()
    info_item_settings.visible = cursor_meta.has_props()
    add_child(cursor_node)
    cursor_node.position = Vector3(cursor_pos.x, 0, cursor_pos.y)

func _update_title()->void:
  var title:String = level_data.title
  lab_level_title.text = 'Level: %s' % (title if title else '(untitled)')

func _mark_modified(is_modified:bool = true):
  level_data.modified = true
  btn_save.text = 'Save*' if is_modified else 'Save'

func _on_load_level_selected(path:String)->void:
  unpause()
  if not path: return
  level_data = ResourceLoader.load(path)
  if not level_data:
    pause()
    await dlg_alert.open('Level file corrupted.').closed
    unpause()
    return

  _init_board()
  _mark_modified(false)

func _on_save_level_selected(path:String)->void:
  unpause()
  if not path: return
  var dir:String = path.get_base_dir()
  if not DirAccess.dir_exists_absolute(dir):
    var e0 = DirAccess.make_dir_absolute(dir)
    if e0:
      printerr('Error creating ', dir, ': ', error_string(e0))
  var err:Error = ResourceSaver.save(level_data, path)
  if err:
    printerr('Error saving ', path, ': ', error_string(err))
  else:
    _mark_modified(false)

func pause():
  if cursor_node:
    cursor_node.hide()
  cursor.hide()
  get_tree().paused = true

func unpause():
  if cursor_node:
    cursor_node.show()
  get_tree().paused = false

func _on_btn_load_pressed() -> void:
  pause()
  dlg_level_file.open()
  dlg_level_file.level_selected.connect(_on_load_level_selected, CONNECT_ONE_SHOT)

func _on_btn_save_pressed() -> void:
  pause()
  dlg_level_file.open(true, level_data.resource_path if level_data else '')
  dlg_level_file.level_selected.connect(_on_save_level_selected, CONNECT_ONE_SHOT)

func _on_btn_clear_pressed() -> void:
  level_data = LevelData.new()
  board.reset()
  next_level_data_id = 0
  _update_title()
  _mark_modified(false)

func _on_btn_play_pressed() -> void:
  if level_data.spares.is_empty():
    pause()
    await dlg_alert.open('Spare plate missing.').closed
    unpause()
    return

  GameController.editor_level = level_data
  GameController.start_game()

func _on_btn_exit_pressed() -> void:
  GameController.editor_level = null
  GameController.show_title()

func _on_edit_par_value_changed(value: float) -> void:
  level_data.par = int(value)
  _mark_modified()

func _on_edit_title_text_changed(new_text: String) -> void:
  level_data.title = new_text
  _mark_modified()

func _on_code_imported(code:String)->void:
  unpause()
  if not code: return
  var new_data = LevelData.from_share_string(code)
  if not new_data: return
  level_data = new_data
  _init_board()
  _mark_modified(false)

func _on_item_edit()->void:
  var d:ItemData = level_lut.get(cursor_pos)
  if not d:
    d = cursor_meta
  if d and d.has_props():
    pause()
    dlg_item_settings.open(d.duplicate())
    dlg_item_settings.settings_applied.connect(_on_item_settings_applied, CONNECT_ONE_SHOT)

func _on_item_settings_applied(data:ItemData)->void:
  unpause()
  if not data: return
  var item:Item = cursor_node
  if level_lut.has(cursor_pos):
    level_lut.set(cursor_pos, data)
    item = board.get_feature(data.id)
  else:
    cursor_meta = data
  item.turns_total = data.props.get(&'tt', 3)
  item.turns_left = data.props.get(&'tl', cursor_node.turns_total)

func _on_btn_share_pressed() -> void:
  pause()
  var code:String = level_data.to_share_string()
  dlg_share.open(code)
  dlg_share.code_imported.connect(_on_code_imported, CONNECT_ONE_SHOT)

func _on_settings_applied(applied:bool)->void:
  unpause()
  if not applied: return
  _update_title()

func _on_btn_edit_pressed() -> void:
  pause()
  dlg_settings.open(level_data)
  dlg_settings.settings_applied.connect(_on_settings_applied, CONNECT_ONE_SHOT)
