extends Node

enum STATE { TITLE, CREDITS, SETTINGS, LEVEL_SELECT, LEVEL_EDITOR, PLAY, PAUSED, UNDO, LEVEL_SUCCESS, LEVEL_FAILED, REGION_CLEARED }

var state:STATE = STATE.TITLE

var scn_title = preload('res://scenes/title.tscn')
var scn_level_select = preload('res://scenes/level_select.tscn')
var scn_game = preload('res://scenes/game.tscn')
var scn_credits = preload('res://scenes/credits.tscn')
var scn_settings = preload('res://scenes/settings.tscn')
var scn_edit = preload('res://scenes/editor/level_editor.scn')

var WORLD_01:LevelList = preload('res://levels/worlds/world_01.tres')

var save_file:SaveFile

var settings:GameSettings

signal state_changed(s:STATE)

func _ready() -> void:
  save_file = SaveFile.load()
  load_settings()

# level editor hack
var editor_level:LevelData

# current level
var current_level:LevelData = null

func _find_next_level()->LevelData:
  for lvl:LevelData in WORLD_01.levels:
    if save_file.get_level_best(lvl.level_id) == 0:
      # never sovled
      return lvl
  return WORLD_01.levels[0]

func is_new_game()->bool:
  return save_file.is_empty()

func advance_level()->LevelData:
  current_level = WORLD_01.next_after(current_level)
  return current_level

func get_level_infos()->Array[LevelList.Info]:
  return WORLD_01.get_level_infos(save_file)

func set_state(s:STATE)->void:
  state = s
  prints('state ->', STATE.find_key(state))
  state_changed.emit(state)

func start_game(lvl:LevelData = null):
  if not lvl: lvl = _find_next_level()
  current_level = lvl
  get_tree().change_scene_to_packed(scn_game)

func show_level_select():
  get_tree().change_scene_to_packed(scn_level_select)

func show_title():
  get_tree().change_scene_to_packed(scn_title)
  get_tree().paused = false

func show_credits():
  get_tree().change_scene_to_packed(scn_credits)

func show_settings():
  get_tree().change_scene_to_packed(scn_settings)

func exit_game():
  get_tree().quit()

func open_level_edit():
  get_tree().paused = false
  get_tree().change_scene_to_packed(scn_edit)

func save_game():
  save_file.save()

func _unhandled_key_input(event: InputEvent) -> void:
  if event.is_action_pressed(&'screenshot'):
    take_screenshot()

# --------------------------------
# settings
const PATH_SETTINGS = 'user://settings.tres'

func load_settings()->void:
  if FileAccess.file_exists(PATH_SETTINGS):
    settings = ResourceLoader.load(PATH_SETTINGS)
  else:
    settings = GameSettings.new()

func save_settings():
  ResourceSaver.save(settings, PATH_SETTINGS)

func take_screenshot()->void:
  if OS.get_name() == 'Web': return
  var filename:String = 'ds-screenshot-%d.png' % Time.get_unix_time_from_system();
  var path:String = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS).path_join(filename)
  var err = get_viewport().get_texture().get_image().save_png(path)
  if err != Error.OK:
    printerr(error_string(err))
  else:
    prints('saved screenshot as %s' % ProjectSettings.globalize_path(path))
