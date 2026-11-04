@tool
extends Node3D
class_name LandTile

enum TYPE { GRASS = 0, STONE = 2 }

@onready var tops:Array[MeshInstance3D] =  [
  $top_grass_0,
  $top_grass_1,
  $top_stone_0,
  $top_stone_1]

@export var type:TYPE = TYPE.STONE:
  set(value):
    type = value
    _update_visual()

@export var variant:int = 0:
  set(value):
    variant = value
    _update_visual()

func _ready() -> void:
  _update_visual()

func _update_visual():
  if tops.is_empty(): return
  var idx:int = type + variant
  for i in 4:
    tops[i].visible = i == idx
