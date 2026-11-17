extends Feature
class_name Geysir

@onready var geysir: MeshInstance3D = $visual/geysir


signal erupted(cell: Vector3i)

#@export var grid_map: GridMap
#@export var crack_material: ShaderMaterial  # ShaderMaterial using plate_cracks.gdshader
@export var turns_total := 5
@export var glow_tween_time := 0.45

var turns_left := 0
var glow := 0.0
var _hidden := false

@onready var _steam: CPUParticles3D = $steam
@onready var _plume: CPUParticles3D = $plume
var _tween: Tween

func _ready():
  # doesn't look good and it easier to turn off here
  geysir.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

#func _ready() -> void:
  turns_left = turns_total
  #_attach_crack_pass()
  #crack_material.set_shader_parameter("geyser_pos", global_position)
  #_steam = _make_puffs(24, false)
  #_plume = _make_puffs(48, true)
  _setup_plume(_plume)
  add_child(_steam)
  add_child(_plume)
  _apply_glow(0.0)
  erupt()


## Call once per finished turn.
func on_turn_ended() -> void:
  turns_left -= 1
  if turns_left <= 0:
    erupt()
  else:
    animate_glow(1.0 - float(turns_left) / float(turns_total))


func erupt() -> void:
  animate_glow(1.0, 0.12)
  _plume.restart()
  #erupted.emit(grid_map.local_to_map(grid_map.to_local(global_position)))
  await get_tree().create_timer(1.3).timeout
  turns_left = turns_total
  animate_glow(0.0, 0.8)


func animate_glow(target: float, time := glow_tween_time) -> void:
  if _tween:
    _tween.kill()
  _tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
  _tween.tween_method(_apply_glow, glow, target, time)


## Call when a slide starts moving the plate off (or onto) the geyser.
## Steam keeps going: it belongs to the geyser spot, not the plate.
func hide_cracks() -> void:
  _hidden = true
  if _tween:
    _tween.kill()
  #crack_material.set_shader_parameter("crack_glow", 0.0)


## Call when the slide has finished: the new plate's cracks regrow from the vent.
func show_cracks() -> void:
  _hidden = false
  var target := glow
  glow = 0.0
  animate_glow(target, 0.6)


func _apply_glow(v: float) -> void:
  glow = v
  #if not _hidden:
    #crack_material.set_shader_parameter("crack_glow", v)
  # Steam: off when cold, then faster/bigger puffs as the countdown runs down.
  # (Changing `amount` restarts the emitter, so scale speed and size instead.)
  _steam.emitting = v > 0.05
  _steam.speed_scale = lerpf(0.5, 1.8, v)
  _steam.scale_amount_min = lerpf(0.5, 1.0, v)
  _steam.scale_amount_max = lerpf(0.8, 1.6, v)


## Adds the crack shader as next_pass on every material in the MeshLibrary.
## Plate materials are shared resources, so sliding proxies that reuse the same
## meshes get the cracks too.
#func _attach_crack_pass() -> void:
  #var lib := grid_map.mesh_library
  #for id in lib.get_item_list():
    #var mesh := lib.get_item_mesh(id)
    #if mesh == null:
      #continue
    #for s in mesh.get_surface_count():
      #var mat := mesh.surface_get_material(s)
      #if mat and mat.next_pass == null:
        #mat.next_pass = crack_material


## Chunky low-poly steam puffs: opaque spheres that grow then shrink away,
## so there is no alpha sorting and they read as "toy" steam.
func _make_puffs(amount: int, one_shot: bool) -> CPUParticles3D:
  var p := CPUParticles3D.new()
  var sphere := SphereMesh.new()
  sphere.radius = 0.07
  sphere.height = 0.14
  sphere.radial_segments = 6
  sphere.rings = 3
  var mat := StandardMaterial3D.new()
  mat.vertex_color_use_as_albedo = true
  mat.roughness = 1.0
  sphere.material = mat
  p.mesh = sphere
  p.amount = amount
  p.one_shot = one_shot
  p.local_coords = false  # puffs stay in the world when anything moves
  p.lifetime = 1.3
  p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
  p.emission_box_extents = Vector3(0.22, 0.0, 0.22)
  p.direction = Vector3.UP
  p.spread = 14.0
  p.gravity = Vector3(0.0, 0.5, 0.0)  # gentle buoyancy
  p.initial_velocity_min = 0.35
  p.initial_velocity_max = 0.6
  p.damping_min = 0.3
  p.damping_max = 0.6
  var scale_curve := Curve.new()
  scale_curve.add_point(Vector2(0.0, 0.2))
  scale_curve.add_point(Vector2(0.25, 1.0))
  scale_curve.add_point(Vector2(1.0, 0.0))
  p.scale_amount_curve = scale_curve
  var ramp := Gradient.new()
  ramp.set_color(0, Color(1.0, 0.55, 0.25))  # lit from the cracks below
  ramp.set_color(1, Color(0.95, 0.95, 0.95))
  ramp.add_point(0.35, Color(1.0, 0.92, 0.85))
  p.color_ramp = ramp
  p.position.y = 0.02
  return p


func _setup_plume(p: CPUParticles3D) -> void:
  p.emitting = false
  p.explosiveness = 0.85
  p.lifetime = 1.1
  p.spread = 7.0
  p.emission_box_extents = Vector3(0.12, 0.0, 0.12)
  p.initial_velocity_min = 3.0
  p.initial_velocity_max = 4.2
  p.gravity = Vector3(0.0, -2.5, 0.0)
  p.damping_min = 1.0
  p.damping_max = 1.5
  p.scale_amount_min = 1.6
  p.scale_amount_max = 2.6
  var ramp := Gradient.new()
  ramp.set_color(0, Color(1.0, 1.0, 0.9))
  ramp.set_color(1, Color(0.85, 0.85, 0.85))
  p.color_ramp = ramp
