@tool
extends Node3D
class_name Plate

@onready var body: MeshInstance3D = $body

enum TYPE { }

@export_flags('E', 'S', 'W', 'N') var path_mask:int = 0:
  set(value):
    path_mask = value
    _update_visual()

@export_range(0.0, 1.0, 0.1) var stone:float = 0.0:
  set(value):
    stone = value
    _update_visual()

func _ready() -> void:
  _update_visual()


func _update_visual()->void:
  if not body: return
  body.set_instance_shader_parameter(&'inst_mask', path_mask)
  body.set_instance_shader_parameter(&'inst_stone', stone)
