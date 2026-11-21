extends Node

var scn_title = preload('res://scenes/title.tscn')
var scn_game = preload('res://scenes/game.tscn')
var scn_edit = preload('res://scenes/editor/level_editor.scn')

var WORLD_01:LevelList = preload('res://levels/worlds/world_01.tres')

var save_file:SaveFile

func _ready() -> void:
  save_file = SaveFile.load()
  #if OS.get_cmdline_args().has('skip-title'):
    #start_game.call_deferred()

# level editor hack
var editor_level:LevelData


func get_next_level()->LevelData:
  return WORLD_01.levels[-1]
  for lvl:LevelData in WORLD_01.levels:
    if save_file.get_level_best(lvl.level_id) == 0:
      # never sovled
      return lvl
  # no more levels... return first one
  return WORLD_01.levels[4]


func start_game():
  get_tree().change_scene_to_packed(scn_game)

func show_title():
  get_tree().change_scene_to_packed(scn_title)
  get_tree().paused = false

func exit_game():
  get_tree().quit()

func open_level_edit():
  get_tree().paused = false
  get_tree().change_scene_to_packed(scn_edit)

func save_game():
  save_file.save()
