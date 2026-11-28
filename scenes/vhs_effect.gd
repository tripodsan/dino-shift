@tool
class_name VhsRewindEffect
extends ColorRect

## Full-screen VHS rewind overlay. Place under a CanvasLayer above the board,
## assign a ShaderMaterial using vhs_rewind.gdshader.

signal peak_reached

@export var ramp_in_time := 0.12
@export var hold_time := 0.15
@export var ramp_out_time := 0.3

var _tween: Tween

@export_tool_button("test") var btn_test = play

func _ready() -> void:
  set_anchors_preset(Control.PRESET_FULL_RECT)
  mouse_filter = Control.MOUSE_FILTER_IGNORE
  _set_intensity(0.0)
  visible = false


## Plays the effect. `peak_reached` fires at full distortion, which is the
## moment to swap the board back to its previous state.
func play() -> void:
  if _tween:
    _tween.kill()
  visible = true
  _tween = create_tween()
  _tween.tween_method(_set_intensity, 0.0, 1.0, ramp_in_time) \
    .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
  _tween.tween_callback(peak_reached.emit)
  _tween.tween_interval(hold_time)
  _tween.tween_method(_set_intensity, 1.0, 0.0, ramp_out_time) \
    .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
  _tween.tween_callback(func() -> void: visible = false)

  SoundController.play_tape_sound(ramp_in_time, hold_time, ramp_out_time)
  await _tween.finished


func _set_intensity(value: float) -> void:
  (material as ShaderMaterial).set_shader_parameter(&'intensity', value)
