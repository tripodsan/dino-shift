extends CanvasLayer

const SHAPES := {
  &'default': preload('res://assets/kenny/hand_point.svg'),
  &'walk':    preload('res://assets/kenny/steps.svg'),
  &'nav_0':   preload('res://assets/kenny/shift_0.svg'),
  &'nav_1':   preload('res://assets/kenny/shift_1.svg'),
  &'nav_2':   preload('res://assets/kenny/shift_2.svg'),
  &'nav_3':   preload('res://assets/kenny/shift_3.svg'),
  &'wait':   preload('res://assets/kenny/busy_hourglass_outline.svg'),
}

const SHAPE_IDS := {
  &'default': Input.CURSOR_ARROW,
  &'walk': Input.CURSOR_POINTING_HAND,
  &'nav_0': Input.CURSOR_VSIZE,
  &'nav_1': Input.CURSOR_HSIZE,
  &'nav_2': Input.CURSOR_BDIAGSIZE,
  &'nav_3': Input.CURSOR_FDIAGSIZE,
  &'wait': Input.CURSOR_BUSY,
}
const HOTSPOTS := {
  &'default': Vector2i(5, 5),
  &'walk':    Vector2i(16, 16),
  &'nav_0':   Vector2i(0, 0),
  &'nav_1':   Vector2i(0, 0),
  &'nav_2':   Vector2i(0, 0),
  &'nav_3':   Vector2i(0, 0),
  &'wait':   Vector2i(0, 0)
}

@onready var sprite: Sprite2D = $Sprite2D

var software := false
var shape := &'wait'

func _ready():
  layer = 128
  sprite.centered = false
  for key in SHAPES:
    Input.set_custom_mouse_cursor(SHAPES[key], SHAPE_IDS[key], HOTSPOTS[key])
  set_software(false)
  set_shape.call_deferred(&'wait')

func set_shape(new_shape: StringName):
  if new_shape != shape:
    shape = new_shape
    _apply()

func set_default_shape()->void:
  set_shape(&'default')

func set_direction(dir:int)->void:
  set_shape('nav_%d' % posmod(dir, 4))

func set_software(on: bool):
  software = on
  prints('switch to', 'software' if on else 'hardware', 'cursor mode.')
  Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if on else Input.MOUSE_MODE_VISIBLE
  sprite.visible = on
  _apply()

func _apply():
  if software:
    sprite.texture = SHAPES[shape]
    sprite.offset = -HOTSPOTS[shape]
  else:
    Input.set_default_cursor_shape(SHAPE_IDS[shape])

func _process(_delta: float):
  if software:
    var s := get_viewport().get_final_transform().get_scale() / DisplayServer.screen_get_scale()
    scale = Vector2.ONE / s
    sprite.position = get_viewport().get_mouse_position() * s

func _notification(what: int):
  if what == NOTIFICATION_WM_MOUSE_EXIT and software:
    sprite.visible = false
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
  elif what == NOTIFICATION_WM_MOUSE_ENTER:
    if software:
      sprite.visible = true
      Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
    else:
      # workaround for macos bug that sometimes looses the HW cursor
      _reapply.call_deferred()

func _reapply():
  for key in SHAPES:
    Input.set_custom_mouse_cursor(SHAPES[key], SHAPE_IDS[key], HOTSPOTS[key])
  Input.set_default_cursor_shape(SHAPE_IDS[shape])

func _unhandled_input(event: InputEvent):
  if event.is_action_pressed(&'toggle_recording_cursor'):
    set_software(not software)
