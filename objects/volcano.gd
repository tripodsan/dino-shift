@tool
extends Feature
class_name Volcano

@onready var badge: NumberBadge = $badge
@export var caldera_mat:ShaderMaterial
@export var plate_mat:ShaderMaterial
@export var color_smoke_normal :=Color('888888')
@export var color_smoke_critical :=Color('222222')

@onready var debug: Node3D = $visual/debug
@onready var lava_plate: MeshInstance3D = $visual/vulcano/lava_plate
@onready var volcano: MeshInstance3D = $visual/vulcano/volcano
@onready var visual: Node3D = $visual

@onready var _smoke: CPUParticles3D = $visual/smoke
@onready var _lava_bomb: CPUParticles3D = $visual/lava_bomb
@onready var _ash_cloud: CPUParticles3D = $visual/ash_cloud
@onready var _indicator: Node3D = $visual/indicator

@export var turns_total := 5:
  set(value):
    if value <1: return
    turns_total = value
    _update_visual()

@export var turns_left := 5:
  set(value):
    if value < 0: return
    turns_left = value
    _update_visual()

@export var silent:bool = false

var _shake_rotation:Quaternion = Quaternion.IDENTITY

func _ready() -> void:
  if not Engine.is_editor_hint():
    debug.queue_free()
    if not editor_mode and _indicator:
      _indicator.queue_free()
      _indicator = null
  volcano.set_surface_override_material(1, caldera_mat)
  lava_plate.set_surface_override_material(1, plate_mat)
  lava_plate.hide()
  _update_visual(true)
  freeze(false)

func _process(delta: float) -> void:
  if _rot_modified and visual:
    _rot_modified = false
    visual.rotation_degrees.y = -rot * 90

  # shake volcano
  if not volcano.quaternion.is_equal_approx(_shake_rotation):
    volcano.quaternion = volcano.quaternion.slerp(_shake_rotation, 1.0 - exp(-400.0 * delta))
  elif turns_left == 1:
    _update_shake()
  else:
    volcano.quaternion = _shake_rotation

func _update_shake()->void:
  _shake_rotation = Quaternion.from_euler(Vector3(randf_range(-0.01, 0.01), 0, randf_range(-0.01, 0.01)))

func _update_visual(quiet:bool = false):
  if not badge: return
  badge.count = turns_left
  if editor_mode: return
  if turns_left > 0:
    var level:float = float(turns_left - 1) / float(turns_total - 1) if turns_total > 1 else 1.0
    _smoke.speed_scale = lerpf(2.2, 1.0, level)
    _smoke.color = lerp(color_smoke_critical, color_smoke_normal, level)
  if turns_total > 1 and turns_left == turns_total - 1:
    _hide_lava_plate(quiet)
  if turns_left == 0:
    _smoke.speed_scale = 1.0
    _smoke.color = color_smoke_normal
    _erupt(quiet)
  elif turns_left == 1:
    _update_shake()
  else:
    _shake_rotation = Quaternion.IDENTITY

func _erupt(quiet:bool = false) -> void:
  _shake_rotation = Quaternion.IDENTITY
  if not quiet:
    if not Engine.is_editor_hint() and not silent:
      SoundController.play_sfx(&'volcano_erupt')
    _lava_bomb.restart()
    _ash_cloud.restart()
  _show_lava_plate(quiet)

# ------------------------
# lava plate
var _plate_tween:Tween

var _plate_scale := Vector3(0.9, 0.9, 0.9)

func _show_lava_plate(quiet:bool = false)->void:
  if lava_plate.visible: return
  if _plate_tween:
    _plate_tween.kill()
    _plate_tween = null
  lava_plate.show()
  if quiet:
    lava_plate.scale = _plate_scale
    return

  _plate_tween = create_tween()
  lava_plate.scale = Vector3(0.0, _plate_scale.y, 0.0)
  _plate_tween.tween_property(lava_plate, 'scale', _plate_scale, 0.2).set_delay(0.5)

func _hide_lava_plate(quiet:bool = false)->void:
  if not lava_plate.visible: return
  if _plate_tween:
    _plate_tween.kill()
    _plate_tween = null
  if quiet:
    lava_plate.hide()
    return
  _plate_tween = create_tween()
  lava_plate.scale = _plate_scale
  _plate_tween.tween_property(lava_plate, 'scale:y', 0.0, 0.4)
  _plate_tween.parallel().tween_callback(lava_plate.hide).set_delay(0.2)
