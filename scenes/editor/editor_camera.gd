extends Node3D

@export var camera:Camera3D
@export var smoothing := 30.0
@export var zoom_step := 1.15      # multiplier per wheel notch
@export var zoom_smoothing := 12.0
@export var min_size := 2.0
@export var max_size := 100.0

var dragging := false
var target_pos: Vector3
var target_size: float

var ground := Plane(Vector3.UP, 0.0)

func _ready() -> void:
  target_pos = camera.global_position
  target_size = camera.size

func _units_per_px(s: float) -> float:
  var vp := get_viewport().get_visible_rect().size
  return s / (vp.y if camera.keep_aspect == Camera3D.KEEP_HEIGHT else vp.x)

# World offset (in the camera plane) from the screen center to a pixel, at a given size
func _plane_offset(px: Vector2, s: float) -> Vector3:
  var d := (px - get_viewport().get_visible_rect().size * 0.5) * _units_per_px(s)
  var b := camera.global_transform.basis
  return b.x * d.x - b.y * d.y

func _mouse_on_ground(pos: Vector2) -> Vector3:
  return ground.intersects_ray(camera.project_ray_origin(pos), camera.project_ray_normal(pos))

func _unhandled_input(event: InputEvent) -> void:
  if event is InputEventMouseButton:
    match event.button_index:
      MOUSE_BUTTON_RIGHT:
        dragging = event.pressed
      MOUSE_BUTTON_WHEEL_UP:
        if event.pressed:
          target_size = clampf(target_size / zoom_step, min_size, max_size)
      MOUSE_BUTTON_WHEEL_DOWN:
        if event.pressed:
          target_size = clampf(target_size * zoom_step, min_size, max_size)
  elif event is InputEventMouseMotion and dragging:
    var old_p := _mouse_on_ground(event.position - event.relative)
    var new_p := _mouse_on_ground(event.position)
    if old_p != null and new_p != null:
      target_pos += old_p - new_p

func _process(delta: float) -> void:
   # Zoom toward cursor
  var new_size := lerpf(camera.size, target_size, 1.0 - exp(-zoom_smoothing * delta))
  var mouse := get_viewport().get_mouse_position()
  var shift := _plane_offset(mouse, camera.size) - _plane_offset(mouse, new_size)
  camera.size = new_size
  camera.global_position += shift
  target_pos += shift

  camera.global_position = camera.global_position.lerp(target_pos, 1.0 - exp(-smoothing * delta))
