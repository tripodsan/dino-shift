@tool
extends MarginContainer
class_name LevelSelectItem

@onready var btn_number: Button = $container/vbox/btn_number
@onready var stars: HBoxContainer = $container/vbox/stars

signal selected()

@export var num:int = 1:
  set(value):
    if num != value:
      num = value
      _update_visual()

@export_range(0, 3, 1) var num_stars:int = 0:
  set(value):
    if num_stars != value:
      num_stars = value
      _update_visual()

@export var enabled:bool:
  set(value):
    if enabled != value:
      enabled = value
      _update_visual()

func _ready() -> void:
  _update_visual()

func _update_visual()->void:
  if not btn_number: return
  btn_number.text = '%02d' % num
  btn_number.disabled = not enabled
  var nr := 0
  for s:Control in stars.get_children():
    var s_num:int = nr >> 1
    s.visible = (num_stars > s_num and nr % 2 == 0) || (num_stars <= s_num and nr % 2 == 1)
    nr += 1


func _on_btn_number_pressed() -> void:
  selected.emit()
