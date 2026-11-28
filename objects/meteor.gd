@tool
extends Feature
class_name Meteor

signal impact_finished

enum State { IDLE, ENTERING, HOVER, FALLING, DONE }

const SHADOW_SHADER :Shader = preload('res://shader/meteor_shadow.gdshader')
const ROCK_SHADER   :Shader = preload('res://shader/meteor_rock.gdshader')
const GLOW_SHADER   :Shader = preload('res://shader/meteor_glow.gdshader')
const WAVE_SHADER   :Shader = preload('res://shader/meteor_shockwave.gdshader')
const CHUNK_SHADER  :Shader = preload('res://shader/meteor_chunk.gdshader')

const META_TOP := &'_meteor_top'

@export_group('Telegraph')

## Shadow radius and darkness on the first countdown turn (x) and the last turn (y).
@export var shadow_radius := Vector2(0.17, 0.42)
@export var shadow_darkness := Vector2(0.3, 0.78)

@export_group('Rock')
## Direction from the target towards where the rock hangs. Tilt it sideways relative to
## your camera so the fall reads as a diagonal streak on screen.
@export var approach_dir := Vector3(-0.3, 1.0, 0.3)
@export var enter_distance := 4
@export var hover_distance := 2.5
@export var rock_radius := 0.3
@export var windup_time := 0.1
@export var fall_time := 0.24

@export_group('Impact')
## Camera to shake with h_offset / v_offset. Defaults to the viewport camera.
@export var camera: Camera3D
@export var shake_strength := 0.12
@export var shard_count := 6
## Optional overrides for the shard faces. By default the top uses the plate's first material.
@export var shard_top_material: Material
@export var shard_side_material: Material
@export var rng_seed := 0
@export var destroy_plate:bool = false


var _rng := RandomNumberGenerator.new()
var _state := State.IDLE
var _shadow_p := -0.6
var _heat := 0.0
var _dir := Vector3.UP
var _hover_pos := Vector3.ZERO
var _hover_t := 0.0
var _spin_axis := Vector3.UP
var _spin_speed := 1.5
var _shadows_on := false
var _surface_y := 0.0

@onready var _shadow_top: MeshInstance3D = $visual/shadow_top
var _shadow_top_mat: ShaderMaterial

@onready var _badge: NumberBadge = $badge
@onready var visual: Node3D = $visual

@onready var _faller: Node3D = $visual/faller
@onready var _body: Node3D = $visual/faller/body
@onready var _rock: MeshInstance3D = $visual/faller/body/rock
var _rock_mat: ShaderMaterial
@onready var _halo: MeshInstance3D = $visual/faller/body/halo
var _halo_mat: ShaderMaterial

@onready var _streak_pivot: Node3D = $visual/faller/body/streak_pivot
@onready var _streak: MeshInstance3D = $visual/faller/body/streak_pivot/streak
var _streak_mat: ShaderMaterial

@onready var _rock_light: OmniLight3D = $visual/faller/body/rock_light
@onready var _trail: CPUParticles3D = $visual/faller/trail

@onready var _impact_root: Node3D = $visual/impact
@onready var _flash_light: OmniLight3D = $visual/impact/flash_light
@onready var _flash_sprite: MeshInstance3D = $visual/impact/flash_sprite
var _flash_mat: ShaderMaterial

@onready var _wave: MeshInstance3D = $visual/impact/shockwave
var _wave_mat: ShaderMaterial

@onready var _debris: CPUParticles3D = $visual/impact/debris
@onready var _dust: CPUParticles3D = $visual/impact/dust
@onready var _splash: CPUParticles3D = $visual/impact/dplash
@onready var _crown: CPUParticles3D = $visual/impact/crown
@onready var _sizzle: CPUParticles3D = $visual/sizzle

var _debris_mixed: Gradient
var _debris_rock: Gradient
var _shards: Array[MeshInstance3D] = []
var _doomed_plate: Node3D
var _shadow_tween: Tween
var _rock_tween: Tween

@export_group('Progres')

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

func _ready() -> void:
  if rng_seed != 0:
    _rng.seed = rng_seed
  else:
    _rng.randomize()
  _dir = approach_dir.normalized()
  _hover_pos = _dir * hover_distance
  _spin_axis = Vector3(_rng.randf_range(-1.0, 1.0), 1.0, _rng.randf_range(-1.0, 1.0)).normalized()
  #if not Engine.is_editor_hint():
  _setup_materials()
  _apply_shadow(_shadow_p)

func _process(delta: float) -> void:
  if _body.visible:
    _rock.rotate(_spin_axis, delta * _spin_speed)
  if _state == State.HOVER:
    _hover_t += delta
    _faller.position = _hover_pos + Vector3.UP * sin(_hover_t * 2.2) * 0.06

@onready var plate: Plate = $visual/debug/plate

func _update_visual(quiet:bool = false):
  if not _badge: return
  _badge.count = turns_left
  if editor_mode: return

  if turns_left == turns_total:
    _state = State.IDLE
    _show_rock_at(_dir * enter_distance)
  elif turns_left == 0:
    impact(plate)
    return

  var changed := true
  if not _shadows_on:
    _shadows_on = true

  var p := 1.0 if turns_total <= 1 else float(turns_total - turns_left) / float(turns_total - 1)
  if changed:
    _tween_shadow(p, 1.0 if turns_left == 1 else 0.0)
  if turns_left == 1 and _state == State.IDLE:
    _enter_rock()

func impact(plate: Node3D, victims: Array = []) -> void:
  if plate == null:
    push_warning('Meteor.impact: no plate node given for a plate outcome.')
  if _rock_tween:
    _rock_tween.kill()
  if _state < State.HOVER:
    _show_rock_at(_hover_pos)
  _state = State.FALLING
  _spin_speed = 9.0

  var surface_y := _surface_height(plate)
  var contact := Vector3(0.0, surface_y + rock_radius * 0.4, 0.0)

  # Wind-up: the rock hitches back and flares, then drops with cubic ease-in so it is
  # fastest on contact. The streak stretches over the fall to sell the speed.
  var t := create_tween()
  t.tween_property(_faller, 'position', _faller.position + _dir * 0.35, windup_time) \
    .set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
  t.parallel().tween_method(_set_heat, _heat, 1.6, windup_time)
  t.tween_property(_faller, 'position', contact, fall_time) \
    .set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
  t.parallel().tween_property(_streak_pivot, 'scale', Vector3(1.0, 3.2, 1.0), fall_time) \
    .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
  await t.finished

  _state = State.DONE
  if destroy_plate:
    await _play_destroyed(plate, victims, surface_y)
  else:
    await _play_survived(plate, victims, surface_y)
  impact_finished.emit()
  _cleanup_later()


# --- Telegraph -------------------------------------------------------------------------------

func _tween_shadow(p: float, urgency: float) -> void:
  if _shadow_tween:
    _shadow_tween.kill()
  _shadow_tween = create_tween().set_parallel()
  _shadow_tween.tween_method(_apply_shadow, _shadow_p, p, 0.45) \
    .set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
  _shadow_tween.tween_property(_shadow_top_mat, 'shader_parameter/urgency', urgency, 0.3)


func _apply_shadow(p: float) -> void:
  _shadow_p = p
  var r := maxf(lerpf(shadow_radius.x, shadow_radius.y, p), 0.0)
  var dk := clampf(lerpf(shadow_darkness.x, shadow_darkness.y, p), 0.0, 1.0)
  _shadow_top_mat.set_shader_parameter('radius', r)
  _shadow_top_mat.set_shader_parameter('darkness', dk)
  _shadow_top_mat.set_shader_parameter('mark_strength', clampf(lerpf(0.55, 1.0, p), 0.0, 1.0))

func _enter_rock() -> void:
  _state = State.ENTERING
  _show_rock_at(_hover_pos + _dir * 6.0)
  _set_heat(0.3)
  _rock_tween = create_tween()
  _rock_tween.tween_property(_faller, 'position', _hover_pos, 0.7) \
    .set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
  _rock_tween.parallel().tween_method(_set_heat, 0.3, 1.0, 0.7)
  _rock_tween.tween_callback(func() -> void: _state = State.HOVER)


func _show_rock_at(pos: Vector3) -> void:
  _faller.position = pos
  _body.visible = true
  _trail.emitting = true
  if _heat < 1.0:
    _set_heat(1.0)


func _set_heat(h: float) -> void:
  _heat = h
  _rock_mat.set_shader_parameter('heat', h)
  _halo_mat.set_shader_parameter('intensity', 0.5 + 0.6 * h)
  _streak_mat.set_shader_parameter('intensity', 0.4 + 0.8 * h)
  _rock_light.light_energy = 1.4 * h


# --- Impact ----------------------------------------------------------------------------------

func _play_destroyed(plate: Node3D, victims: Array, surface_y: float) -> void:
  _contact(surface_y, 1.0, Color(1.0, 0.7, 0.35), 1.6, false)
  _debris.color_initial_ramp = _debris_mixed
  _debris.amount = 18
  _debris.restart()
  if plate:
    _shatter_plate(plate)
  for v in victims:
    _kill(v, true)
  get_tree().create_timer(0.15).timeout.connect(_sizzle.restart)
  await get_tree().create_timer(0.62).timeout


func _play_survived(plate: Node3D, victims: Array, surface_y: float) -> void:
  _contact(surface_y, 0.75, Color(1.0, 0.85, 0.6), 1.3, false)
  _debris.color_initial_ramp = _debris_rock
  _debris.amount = 9
  _debris.restart()
  _dust.restart()
  if plate:
    var y := plate.position.y
    var t := plate.create_tween()
    t.tween_property(plate, 'position:y', y - 0.07, 0.05).set_ease(Tween.EASE_OUT)
    t.tween_property(plate, 'position:y', y, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
  for v in victims:
    _kill(v, false)
  await get_tree().create_timer(0.4).timeout


#func _play_empty(victims: Array, surface_y: float) -> void:
  #_contact(surface_y, 0.6, Color(1.0, 0.45, 0.1), 1.1, true)
  ## The rock keeps going and plunges into the lava.
  #var t := create_tween()
  #t.tween_property(_faller, 'position:y', surface_y - 0.7, 0.12).set_ease(Tween.EASE_OUT)
  #t.tween_callback(_body.hide)
  #_splash.restart()
  #_crown.restart()
  #for v in victims:
    #_kill(v, true)
  #await get_tree().create_timer(0.45).timeout


## Things every outcome shares: hide the telegraph, flash, shockwave, shake.
func _contact(surface_y: float, power: float, wave_color: Color, wave_size: float, keep_body: bool) -> void:
  _shadows_on = false
  _shadow_top.visible = false
  #_shadow_lava.visible = false
  _trail.emitting = false
  if keep_body:
    # Glow ignores depth, so drop it before the rock goes under the lava.
    _halo.visible = false
    _streak_pivot.visible = false
  else:
    _body.visible = false
  if _badge and _badge.visible:
    var bt := create_tween()
    bt.tween_property(_badge, 'scale', Vector3.ZERO, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
    bt.tween_callback(_badge.hide)
  _impact_root.position.y = surface_y

  _flash_light.light_energy = 7.0 * power
  _flash_sprite.visible = true
  _flash_sprite.scale = Vector3.ONE * 1.2
  _flash_mat.set_shader_parameter('intensity', 1.6)
  var t := create_tween().set_parallel()
  t.tween_property(_flash_light, 'light_energy', 0.0, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
  t.tween_property(_flash_sprite, 'scale', Vector3.ONE * 2.2 * power, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
  t.tween_property(_flash_mat, 'shader_parameter/intensity', 0.0, 0.22)
  t.chain().tween_callback(_flash_sprite.hide)

  _wave.visible = true
  _wave.position.y = 0.012
  _wave.scale = Vector3.ONE * wave_size * 1.5
  _wave_mat.set_shader_parameter('color', wave_color)
  _wave_mat.set_shader_parameter('progress', 0.0)
  var w := create_tween()
  w.tween_property(_wave_mat, 'shader_parameter/progress', 1.0, 0.45)
  w.tween_callback(_wave.hide)

  _shake(shake_strength * power, 0.3)


func _shake(strength: float, duration: float) -> void:
  var cam := camera if camera else get_viewport().get_camera_3d()
  if cam == null:
    return
  var base := Vector2(cam.h_offset, cam.v_offset)
  var t := create_tween()
  t.tween_method(_shake_step.bind(cam, base, strength), 0.0, 1.0, duration)
  t.tween_callback(func() -> void:
    cam.h_offset = base.x
    cam.v_offset = base.y)


func _shake_step(k: float, cam: Camera3D, base: Vector2, strength: float) -> void:
  var a := strength * (1.0 - k) * (1.0 - k)
  cam.h_offset = base.x + _rng.randf_range(-a, a)
  cam.v_offset = base.y + _rng.randf_range(-a, a)


func _kill(victim: Node3D, sink: bool) -> void:
  if victim == null:
    return
  if victim.has_method('play_meteor_death'):
    victim.call('play_meteor_death', sink)
    return
  var s := victim.scale
  var t := victim.create_tween()
  t.tween_property(victim, 'scale', Vector3(s.x * 1.5, s.y * 0.15, s.z * 1.5), 0.06) \
    .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
  if sink:
    t.tween_property(victim, 'position:y', victim.position.y - 0.7, 0.5) \
      .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
  else:
    t.tween_interval(0.15)
    t.tween_property(victim, 'scale', Vector3.ZERO, 0.15)
  t.tween_callback(victim.hide)

func _cleanup_later() -> void:
  await get_tree().create_timer(1.4).timeout
  for s in _shards:
    if is_instance_valid(s):
      s.queue_free()
  _shards.clear()


# --- Plate shatter ---------------------------------------------------------------------------

func _shatter_plate(plate: Node3D) -> void:
  var box := _world_aabb(plate)
  plate.hide()
  _doomed_plate = plate
  if box.size == Vector3.ZERO:
    return
  var half := Vector2(box.size.x, box.size.z) * 0.5
  var h := box.size.y
  var centre := box.get_center()
  var hot_mat := StandardMaterial3D.new()
  hot_mat.albedo_color = Color(0.22, 0.1, 0.07)
  hot_mat.emission_enabled = true
  hot_mat.emission = Color(1.0, 0.42, 0.08)
  hot_mat.emission_energy_multiplier = 2.5

  # Crack centre: the meteor's spot on the plate, nudged a little so no two breaks look alike.
  var hit := Vector2(global_position.x - centre.x, global_position.z - centre.z)
  hit += Vector2(_rng.randf_range(-0.08, 0.08), _rng.randf_range(-0.08, 0.08))
  hit = hit.clamp(-half * 0.5, half * 0.5)

  for poly in _crack_polygons(hit, half, shard_count):
    var c := Vector2.ZERO
    for v in poly:
      c += v
    c /= poly.size()
    var shard := MeshInstance3D.new()
    shard.name = 'Shard'
    shard.mesh = _extrude_shard(poly, c, half, h, shard_top_material, shard_side_material, hot_mat)
    visual.add_child(shard)
    shard.global_position = Vector3(centre.x + c.x, box.position.y, centre.z + c.y)
    _shards.append(shard)
    _animate_shard(shard, c - hit, h)

  var t := create_tween()
  t.tween_property(hot_mat, 'emission_energy_multiplier', 0.4, 0.7).set_ease(Tween.EASE_OUT)


func _animate_shard(shard: Node3D, radial: Vector2, h: float) -> void:
  if radial.length() < 0.001:
    radial = Vector2.RIGHT.rotated(_rng.randf() * TAU)
  radial = radial.normalized()
  var out := Vector3(radial.x, 0.0, radial.y)
  var axis := out.cross(Vector3.UP).normalized()
  var start := shard.position
  var tilt := _rng.randf_range(0.2, 0.4)
  var yaw := Quaternion(Vector3.UP, _rng.randf_range(-0.35, 0.35))
  var t := shard.create_tween().set_parallel()
  # Pop apart: the punched centre goes down, outer edges tip up.
  t.tween_property(shard, 'position', start + out * _rng.randf_range(0.06, 0.12) + Vector3.UP * 0.03, 0.1) \
    .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
  t.tween_property(shard, 'quaternion', Quaternion(axis, tilt), 0.1) \
    .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
  # Sink: slow start, then gone under the lava.
  t.chain().tween_property(shard, 'position:y', start.y - h - 0.45, 0.5) \
    .set_delay(_rng.randf_range(0.0, 0.08)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
  t.tween_property(shard, 'quaternion', yaw * Quaternion(axis, tilt * 2.5), 0.55)


## Splits a rectangle (centre 0, half extents `half`) into `n` convex wedges radiating from `c`.
## Points are ordered by increasing atan2(z, x), which is clockwise seen from above (front face).
func _crack_polygons(c: Vector2, half: Vector2, n: int) -> Array[PackedVector2Array]:
  var events: Array = []
  var base := _rng.randf() * TAU
  for i in n:
    var a := base + (i + _rng.randf_range(-0.3, 0.3)) * TAU / n
    var dir := Vector2.from_angle(a)
    var tx := INF if absf(dir.x) < 0.0001 else (signf(dir.x) * half.x - c.x) / dir.x
    var tz := INF if absf(dir.y) < 0.0001 else (signf(dir.y) * half.y - c.y) / dir.y
    events.append([fposmod(a, TAU), c + dir * minf(tx, tz), true])
  for corner in [Vector2(half.x, half.y), Vector2(-half.x, half.y), Vector2(-half.x, -half.y), Vector2(half.x, -half.y)]:
    events.append([fposmod((corner - c).angle(), TAU), corner, false])
  events.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])

  var first := 0
  while not events[first][2]:
    first += 1
  var polys: Array[PackedVector2Array] = []
  var cur := PackedVector2Array([c, events[first][1]])
  for k in range(1, events.size() + 1):
    var e: Array = events[(first + k) % events.size()]
    cur.append(e[1])
    if e[2]:
      polys.append(cur)
      cur = PackedVector2Array([c, e[1]])
  return polys


func _extrude_shard(poly: PackedVector2Array, c: Vector2, half: Vector2, h: float,
    top_mat: Material, side_mat: Material, hot_mat: Material) -> ArrayMesh:
  var n := poly.size()
  var pts := PackedVector2Array()
  for v in poly:
    pts.append((v - c) * 0.94)
  var top := SurfaceTool.new()
  var outer := SurfaceTool.new()
  var inner := SurfaceTool.new()
  for st in [top, outer, inner]:
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var counts := [0, 0, 0]

  for i in range(1, n - 1):
    _tri(top, _v3(pts[0], h), _v3(pts[i], h), _v3(pts[i + 1], h), Vector3.UP)
    _tri(outer, _v3(pts[0], 0.0), _v3(pts[i + 1], 0.0), _v3(pts[i], 0.0), Vector3.DOWN)
    counts[0] += 1
    counts[1] += 1
  for i in n:
    var j := (i + 1) % n
    var a := pts[i]
    var b := pts[j]
    var nrm := Vector3(b.y - a.y, 0.0, a.x - b.x).normalized()
    var exterior := _same_side(poly[i], poly[j], half)
    var st: SurfaceTool = outer if exterior else inner
    _tri(st, _v3(a, h), _v3(a, 0.0), _v3(b, 0.0), nrm)
    _tri(st, _v3(a, h), _v3(b, 0.0), _v3(b, h), nrm)
    counts[1 if exterior else 2] += 1

  var mesh := ArrayMesh.new()
  var mats := [top_mat, side_mat, hot_mat]
  var tools := [top, outer, inner]
  for k in 3:
    if counts[k] > 0:
      tools[k].commit(mesh)
      mesh.surface_set_material(mesh.get_surface_count() - 1, mats[k])
  return mesh


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, nrm: Vector3) -> void:
  for v in [a, b, c]:
    st.set_normal(nrm)
    st.set_uv(Vector2(v.x + v.y, v.z + v.y))
    st.add_vertex(v)


func _v3(p: Vector2, y: float) -> Vector3:
  return Vector3(p.x, y, p.y)


func _same_side(p: Vector2, q: Vector2, half: Vector2) -> bool:
  for axis in 2:
    for s in [-1.0, 1.0]:
      var edge: float = s * half[axis]
      if absf(p[axis] - edge) < 0.002 and absf(q[axis] - edge) < 0.002:
        return true
  return false


# --- Helpers ---------------------------------------------------------------------------------

func _surface_height(plate: Node3D) -> float:
  if plate:
    return _world_aabb(plate).end.y - global_position.y
  return _surface_y


## Plate centre (x, z) and top (y), relative to the plate origin. Cached on the plate.
func _plate_info(pl: Node3D) -> Vector3:
  if not pl.has_meta(META_TOP):
    var b := _world_aabb(pl)
    var c := b.get_center()
    pl.set_meta(META_TOP, Vector3(c.x, b.end.y, c.z) - pl.global_position)
  return pl.get_meta(META_TOP)


func _mesh_instances(node: Node) -> Array[Node]:
  var list := node.find_children('*', 'MeshInstance3D', true, false)
  if node is MeshInstance3D:
    list.push_front(node)
  return list


func _world_aabb(node: Node3D) -> AABB:
  var out := AABB()
  var first := true
  for n in _mesh_instances(node):
    var mi := n as MeshInstance3D
    if mi.mesh == null:
      continue
    var b := mi.global_transform * mi.get_aabb()
    out = b if first else out.merge(b)
    first = false
  return out


func _first_material(node: Node) -> Material:
  for n in _mesh_instances(node):
    var mi := n as MeshInstance3D
    if mi.mesh and mi.mesh.get_surface_count() > 0:
      return mi.get_active_material(0)
  return null


# -------------------------
# setup

func _flat_mat(col: Color) -> StandardMaterial3D:
  var m := StandardMaterial3D.new()
  m.albedo_color = col
  m.roughness = 0.9
  return m


func _shader_mat(shader: Shader, params := {}) -> ShaderMaterial:
  var m := ShaderMaterial.new()
  m.shader = shader
  for k in params:
    m.set_shader_parameter(k, params[k])
  return m

func _setup_materials() -> void:
  _shadow_top_mat = _shader_mat(SHADOW_SHADER, {'urgency': 0.0})
  _shadow_top.material_override = _shadow_top_mat

  _rock_mat = _shader_mat(ROCK_SHADER, {'lead_dir': -_dir})
  _rock.material_override = _rock_mat

  _halo_mat = _shader_mat(GLOW_SHADER, {'shape': 0, 'falloff': 2.2})
  _halo.material_override = _halo_mat

  _streak_mat = _shader_mat(GLOW_SHADER, {'shape': 1, 'falloff': 1.6, 'color': Color(1.0, 0.6, 0.2)})
  _streak.material_override =_streak_mat

  _flash_mat = _shader_mat(GLOW_SHADER, {'shape': 0, 'falloff': 1.8, 'color': Color(1.0, 0.7, 0.4)})
  _flash_sprite.material_override = _flash_mat

  _wave_mat = _shader_mat(WAVE_SHADER)
  _wave.material_override = _wave_mat
