extends Node3D
class_name LevelEditor

var scn_plate = preload('res://objects/plate.tscn')

@export var item_list:MeshLibraryList
@export var camera:Camera3D
@onready var cursor: MeshInstance3D = $cursor
@onready var board: Board = $board

@onready var dlg_level_file:LevelFileDialog = %dlg_level_file

var level_data:LevelData = LevelData.new()

var next_level_data_id:int = 0

var ground := Plane(Vector3.UP, 0)

var new_plate:Plate = null
var new_data:PlateData = null
var cursor_plate:Plate = null
var cursor_pos:Vector2i

func _ready() -> void:
  cursor.hide()
  _init_new_plate()

func _unhandled_input(event: InputEvent) -> void:
  if event is InputEventMouseMotion:
    var from := camera.project_ray_origin(event.position)
    var dir := camera.project_ray_normal(event.position)
    var hit = ground.intersects_ray(from, dir)
    new_plate.hide()
    cursor.hide()
    var pos:Vector3i = hit.snappedf(1.0)
    cursor_pos = Vector2i(pos.x, pos.z)
    var pd:PlateData = level_data.plates.get(cursor_pos)
    if pd:
      cursor.show()
      cursor.position = pos
    elif cursor_plate:
      new_plate.show()
      new_plate.position = pos
    return

  if event.is_action_pressed('ui_cancel'):
    new_plate.hide()
    item_list.deselect_all()
    cursor_plate = null
  elif event.is_action_pressed('editor_add_plate'):
    var pd:PlateData = level_data.plates.get(cursor_pos)
    if pd:
      # TODO
      return
    new_data.id = next_level_data_id
    level_data.plates[cursor_pos] = new_data
    level_data.max_id = next_level_data_id
    next_level_data_id += 1
    board.add_plate(new_data.id, new_plate)
    _init_new_plate()
    new_data = new_data.duplicate()
    if not item_list.get_selected_items().is_empty():
      _on_item_list_item_selected(item_list.get_selected_items()[0])
  elif event.is_action_pressed('editor_delete_plate'):
    var pd:PlateData = level_data.plates.get(cursor_pos)
    if not pd: return
    level_data.plates.erase(cursor_pos)
    board.delete_plate(pd.id)
  elif event.is_action_pressed('rotate_left'):
    _on_rotate(-1)
  elif event.is_action_pressed('rotate_right'):
    _on_rotate(1)

func _on_rotate(dir:int)->void:
  var pd:PlateData = level_data.plates.get(cursor_pos)
  if pd:
    pd.rot = posmod(pd.rot - dir, 4)
    board.get_plate(pd.id).rotation_degrees.y -= dir * 90
  elif cursor_plate:
    new_data.rot = posmod(new_data.rot - dir, 4)
    cursor_plate.rotation_degrees.y -= dir * 90

func _init_new_plate()->void:
  new_data = PlateData.new()
  new_plate = scn_plate.instantiate()
  new_plate.hide()
  add_child(new_plate)

func _on_item_list_item_selected(index: int) -> void:
  var meta:EditorItemMeta = item_list.metadata.get(index)
  new_plate.path_mask = meta.path_mask
  new_plate.stone = meta.fixed
  cursor_plate = new_plate
  new_data = PlateData.new()
  new_data.path_mask = meta.path_mask
  new_data.rot = 0
  new_data.fixed = meta.fixed

func _on_load_level_selected(path:String)->void:
  unpause()
  if not path: return
  level_data = ResourceLoader.load(path)
  board.reset()
  board.load_level(level_data)
  next_level_data_id = level_data.max_id + 1

func _on_save_level_selected(path:String)->void:
  unpause()
  if not path: return
  ResourceSaver.save(level_data, path)

func pause():
  if cursor_plate:
    cursor_plate.hide()
  cursor.hide()
  get_tree().paused = true

func unpause():
  if cursor_plate:
    cursor_plate.show()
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
