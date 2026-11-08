@tool
extends Node3D
class_name Plate

@onready var body: MeshInstance3D = $body/body
@onready var collision: CollisionShape3D = $collision

enum TYPE { }

@export_flags('E', 'S', 'W', 'N') var path_mask:int = 0:
  set(value):
    path_mask = value
    _dirty = true

@export_range(0.0, 1.0, 0.1) var stone:float = 0.0:
  set(value):
    stone = value
    _dirty = true

signal hover_enter()
signal hover_exit()

var id:int = -1

var _dirty:bool = false

var _mat:ShaderMaterial

func _ready() -> void:
  collision.disabled = true
  await get_tree().process_frame
  _dirty = true

func _process(delta: float) -> void:
  if _dirty:
    _dirty = false
    _update_visual()

func _update_visual()->void:
  if not _mat:
    _mat = body.get_active_material(0).duplicate()
    body.material_override = _mat
  _mat.set_shader_parameter(&'mask', path_mask)
  _mat.set_shader_parameter(&'stone', stone)
  #body.set_instance_shader_parameter(&'inst_mask', path_mask)
  #body.set_instance_shader_parameter(&'inst_stone', stone)

func enable_hover(enable:bool)->void:
  collision.disabled = not enable

func _on_mouse_entered() -> void:
  hover_enter.emit()

func _on_mouse_exited() -> void:
  hover_exit.emit()
