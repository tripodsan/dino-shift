@tool
extends Node3D
class_name NumberBadge

@onready var _disc: MeshInstance3D = $disc
@onready var _number: Label3D = $number

@export var fill_normal:Color = Color(0.09, 0.07, 0.06, 0.9):
  set(value):
    fill_normal = value
    _update_visual(true)
@export var fill_urgent:Color = Color('ff5a28'):
  set(value):
    fill_urgent = value
    _update_visual(true)
@export var border_normal:Color = Color('f1e4c8'):
  set(value):
    border_normal = value
    _update_visual(true)
@export var border_urgent:Color = Color('17110f'):
  set(value):
    border_urgent = value
    _update_visual(true)
@export var number_normal:Color = Color('f1e4c8'):
  set(value):
    number_normal = value
    _update_visual(true)
@export var number_urgent:Color = Color('17110f'):
  set(value):
    number_urgent = value
    _update_visual(true)
@export var count:int = 1:
  set(value):
    if count != value:
      count = value
      _update_visual()

var _mat: ShaderMaterial

var _tween:Tween

func _ready():
  # each badge gets its own colours
  _mat = _disc.get_active_material(0).duplicate()
  _disc.material_override = _mat
  _update_visual(true)

func _update_visual(quiet:bool = false):
  if not _number: return
  _number.text = str(count)
  var urgent := count <= 1
  _mat.set_shader_parameter('fill', fill_urgent if urgent else fill_normal)
  _mat.set_shader_parameter('border', border_urgent if urgent else border_normal)
  _number.modulate = number_urgent if urgent else number_normal

  if not quiet:
    # small pop whenever the number changes
    if _tween:
      _tween.kill()
    scale = Vector3.ONE * 1.5
    _tween = create_tween()
    _tween.tween_property(self, 'scale', Vector3.ONE, 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
