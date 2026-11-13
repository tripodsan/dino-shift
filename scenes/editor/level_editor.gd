extends Node3D
class_name LevelEditor

var scn_plate = preload('res://objects/plate.tscn')
var scn_nest := preload('res://objects/nest.tscn')
var scn_dino := preload('res://objects/dino.tscn')

@export var item_list:MeshLibraryList
@export var camera:Camera3D
@onready var cursor: MeshInstance3D = $cursor
@onready var board: Board = $board

@onready var dlg_level_file:LevelFileDialog = %dlg_level_file

var SPARE_RECT = Rect2i(-6, 2, 5, 5)

var _spares:Dictionary[Vector2i, PlateData]

var level_data:LevelData = LevelData.new()

var next_level_data_id:int = 0

var ground := Plane(Vector3.UP, 0)

var cursor_meta:EditorItemMeta
var cursor_node:Node3D
var cursor_pos:Vector2i

func _ready() -> void:
  cursor.hide()

func _unhandled_input(event: InputEvent) -> void:
  if event is InputEventMouseMotion:
    var from := camera.project_ray_origin(event.position)
    var dir := camera.project_ray_normal(event.position)
    var hit = ground.intersects_ray(from, dir)
    if cursor_node: cursor_node.hide()
    cursor.hide()
    var pos:Vector3i = hit.snappedf(1.0)
    cursor_pos = Vector2i(pos.x, pos.z)
    if cursor_node is Feature:
      var fd:FeatureData = level_data.features.get(cursor_pos)
      if fd:
        cursor.show()
        cursor.position = pos
      else:
        cursor_node.show()
        cursor_node.position = pos
      return

    var pd:PlateData = level_data.plates.get(cursor_pos)
    if pd:
      cursor.show()
      cursor.position = pos
    elif cursor_node:
      cursor_node.show()
      cursor_node.position = pos
    return

  if event.is_action_pressed('ui_cancel'):
    if cursor_node:
      cursor_node.queue_free()
      cursor_node = null
    item_list.deselect_all()
    cursor_node = null

  elif event.is_action_pressed('editor_add_plate'):
    if not cursor_node: return
    if cursor_node is Dino:
      if level_data.features.has(cursor_pos):
        return
      var fd:FeatureData = FeatureData.new()
      fd.id = next_level_data_id
      fd.type = cursor_meta.feature
      fd.rot = cursor_meta.rot
      board.add_dino(fd.id, cursor_node)
      level_data.features[cursor_pos] = fd

    else:
      if level_data.plates.has(cursor_pos) || _spares.has(cursor_pos):
        return
      var pd:PlateData = PlateData.new()
      pd.id = next_level_data_id
      pd.path_mask = cursor_meta.path_mask
      pd.rot = cursor_meta.rot
      pd.fixed = cursor_meta.fixed
      board.add_plate(pd.id, cursor_node)
      if SPARE_RECT.has_point(cursor_pos):
        level_data.spares.append(pd)
        _spares[cursor_pos] = pd
      else:
        level_data.plates[cursor_pos] = pd
    level_data.max_id = next_level_data_id
    next_level_data_id += 1
    cursor_node = null
    if not item_list.get_selected_items().is_empty():
      _on_item_list_item_selected(item_list.get_selected_items()[0])

  elif event.is_action_pressed('editor_delete_plate'):
    if cursor_node is Feature:
      if level_data.features.has(cursor_pos):
        var fd:FeatureData = level_data.features.get(cursor_pos)
        level_data.features.erase(cursor_pos)
        board.delete_feature(fd.id)
      return

    if SPARE_RECT.has_point(cursor_pos):
      var pd:PlateData = _spares.get(cursor_pos)
      if pd:
        level_data.spares.erase(pd)
        _spares.erase(cursor_pos)
      board.delete_plate(pd.id)
    elif level_data.plates.has(cursor_pos):
      var pd:PlateData = level_data.plates.get(cursor_pos)
      level_data.plates.erase(cursor_pos)
      board.delete_plate(pd.id)

  elif event.is_action_pressed('rotate_left'):
    _on_rotate(-1)
  elif event.is_action_pressed('rotate_right'):
    _on_rotate(1)

func _load_spares()->void:
  var spare_idx:int = 0
  for pd:PlateData in level_data.spares:
    var pos = SPARE_RECT.position + Vector2i(spare_idx % SPARE_RECT.size.x, spare_idx / SPARE_RECT.size.x)
    var p:Plate = board._plates_cache.get(pd.id)
    p.position = Vector3(pos.x, 0, pos.y)
    p.visible = true
    _spares[pos] = pd
    spare_idx += 1

func _on_rotate(dir:int)->void:
  if cursor_node is Feature:
    var fd:FeatureData = level_data.features.get(cursor_pos)
    if fd:
      fd.rot = posmod(fd.rot - dir, 4)
      board.get_feature(fd.id).rotation_degrees.y = fd.rot * 90
    elif cursor_node:
      cursor_meta.rot = posmod(cursor_meta.rot - dir, 4)
      cursor_node.rotation_degrees.y = cursor_meta.rot * 90
    return

  var pd:PlateData = level_data.plates.get(cursor_pos)
  if pd:
    pd.rot = posmod(pd.rot - dir, 4)
    board.get_plate(pd.id).rotation_degrees.y = pd.rot * 90
  elif cursor_node:
    cursor_meta.rot = posmod(cursor_meta.rot - dir, 4)
    cursor_node.rotation_degrees.y = cursor_meta.rot * 90

func _on_item_list_item_selected(index: int) -> void:
  var meta = item_list.metadata.get(index)
  if cursor_meta and cursor_meta.feature != meta.feature:
    cursor_node.queue_free()
    cursor_node = null
  cursor_meta = meta
  if not cursor_node:
    if cursor_meta.feature:
      if cursor_meta.feature == FeatureData.TYPE.GOAL:
        cursor_node = scn_nest.instantiate()
      elif cursor_meta.feature == FeatureData.TYPE.SPAWN || cursor_meta.feature == FeatureData.TYPE.TREX:
        cursor_node = scn_dino.instantiate()
      else:
        assert(false)
      cursor_node.type = cursor_meta.feature
    else:
      cursor_node = scn_plate.instantiate()
      cursor_node.path_mask = cursor_meta.path_mask
      cursor_node.stone = cursor_meta.fixed
    cursor_node.hide()
    add_child(cursor_node)
    cursor_node.rotation_degrees.y = cursor_meta.rot * 90
    cursor_node.position = Vector3(cursor_pos.x, 0, cursor_pos.y)

func _on_load_level_selected(path:String)->void:
  unpause()
  if not path: return
  level_data = ResourceLoader.load(path)
  board.reset()
  board.load_level(level_data)
  _load_spares()
  next_level_data_id = level_data.max_id + 1

func _on_save_level_selected(path:String)->void:
  unpause()
  if not path: return
  ResourceSaver.save(level_data, path)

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
  board.reset()
  next_level_data_id = 0

func _on_btn_play_pressed() -> void:
  GameController.show_title()
