@tool
extends Feature
class_name Geysir

@onready var geysir: MeshInstance3D = $visual/geysir
@onready var badge: NumberBadge = $badge
signal erupted(cell: Vector3i)

@export var turns_total := 5:
  set(value):
    turns_total = value
    _update_visual()
@export var turns_left := 5:
  set(value):
    turns_left = value
    _update_visual()

@onready var _steam: CPUParticles3D = $steam
@onready var _plume: CPUParticles3D = $plume
var _tween: Tween

func _ready():
  if editor_mode:
    geysir.show()
    _steam.queue_free()
    _plume.queue_free()
    return

  turns_left = turns_total
  _update_visual()

func _update_visual():
  if not badge: return
  badge.count = turns_left
  if editor_mode: return
  if turns_left == 0:
    erupt()
  else:
    update_steam(1.0 - float(turns_left) / float(turns_total))

func erupt() -> void:
  _plume.restart()

func update_steam(v: float) -> void:
  _steam.speed_scale = lerpf(0.5, 1.8, v)
  _steam.scale_amount_min = lerpf(0.5, 1.0, v)
  _steam.scale_amount_max = lerpf(0.8, 1.6, v)
