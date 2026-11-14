extends Node

var scn_title = preload('res://scenes/title.tscn')
var scn_game = preload('res://scenes/game.tscn')
var scn_edit = preload('res://scenes/editor/level_editor.scn')

#func _ready() -> void:
  #if OS.get_cmdline_args().has('skip-title'):
    #start_game.call_deferred()

# level editor hack
var editor_level:LevelData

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
