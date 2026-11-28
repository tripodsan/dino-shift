@tool
extends Feature
class_name Geysir

@onready var geyser: MeshInstance3D = $visual/geyser
@onready var badge: NumberBadge = $badge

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

@export var silent:bool = false

var _tween: Tween
var _steam_pressure:float = 0

func _ready():
  geyser.hide()
  if editor_mode:
    geyser.show()
    _steam.queue_free()
    _plume.queue_free()
    return

  turns_left = turns_total
  _update_visual(true)

func _update_visual(quiet:bool = false):
  if not badge: return
  badge.count = turns_left
  if editor_mode: return
  if turns_left == 0:
    erupt()
  else:
    var prev:float = _steam_pressure
    _steam_pressure = 1.0 - float(turns_left) / float(turns_total)
    if _tween: _tween.kill()
    if not quiet:
      _tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
      _tween.tween_method(update_steam, prev, _steam_pressure, 0.5)
    else:
      update_steam(_steam_pressure)

func erupt() -> void:
  if not Engine.is_editor_hint() and not silent:
    SoundController.play_sfx(&'geyser_erupt')
  _plume.restart()

func update_steam(v: float) -> void:
  _steam.speed_scale = lerpf(0.5, 1.8, v)
  _steam.scale_amount_min = lerpf(0.5, 1.0, v)
  _steam.scale_amount_max = lerpf(0.8, 1.6, v)
