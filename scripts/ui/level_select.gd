extends Control
class_name LevelSelect

var scn_level_select_item = preload('res://scripts/ui/level_select_item.tscn')

@onready var levels: GridContainer = $MarginContainer/VBoxContainer/levels

func _ready() -> void:
  GameController.set_state(GameController.STATE.LEVEL_SELECT)
  Global.clear_children(levels)
  var infos:Array[LevelList.Info] = GameController.get_level_infos()
  var level_nr := 1
  for info:LevelList.Info in infos:
    var l:LevelSelectItem = scn_level_select_item.instantiate()
    l.num = level_nr
    l.num_stars = info.stars
    l.selected.connect(_on_level_selected.bind(info.data))
    l.enabled = info.unlocked
    levels.add_child(l)
    level_nr += 1
  Global.grab_first_focus(self)

func _on_level_selected(d:LevelData)->void:
  GameController.start_game(d)

func _unhandled_key_input(event: InputEvent) -> void:
  if event.is_action_pressed('menu'):
    GameController.show_title()
