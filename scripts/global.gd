extends Node

const DIRS = [
  Vector2i.RIGHT,
  Vector2i.DOWN,
  Vector2i.LEFT,
  Vector2i.UP,
]

const PATH_MASK := [1, 2, 4, 8]

const ANIM_SPEED := 0.25

func clear_children(parent:Node)->void:
  for n:Node in parent.get_children():
    parent.remove_child(n)
    n.queue_free()

func grab_first_focus(parent:Control)->void:
  var ctl := parent.find_next_valid_focus()
  if ctl: ctl.grab_focus()

func rotate_mask(m:int, d:int)->int:
  var s:int = m << posmod(d, 4)
  return s & 0x0f | (s >> 4)

func format_mask(m:int)->String:
    return String.num_int64(m, 2).pad_zeros(4)

func gzip_encode(text: String)->PackedByteArray:
  var gzip = StreamPeerGZIP.new()
  gzip.start_compression()
  gzip.put_data(text.to_utf8_buffer())
  gzip.finish()
  return gzip.get_data(gzip.get_available_bytes())[1]

func gzip_decode(data:PackedByteArray)->String:
  var gzip = StreamPeerGZIP.new()
  gzip.start_decompression()
  gzip.put_data(data)
  return gzip.get_utf8_string(gzip.get_available_bytes())

func animate_rot_y(tween:Tween, node:Node3D, rot:int, time:float = ANIM_SPEED)->PropertyTweener:
  var to := posmod(-rot * 90, 360)
  var from := posmod(int(node.rotation_degrees.y), 360)
  var delta = to - from
  if delta != 0:
    if abs(delta) == 270:
      # avoid overturns
      delta /= -3
      from = to - delta
    return tween.tween_property(node, 'rotation_degrees:y', to, time).from(from)
  return null
