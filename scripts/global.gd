extends Node

const DIRS = [
  Vector2i.RIGHT,
  Vector2i.DOWN,
  Vector2i.LEFT,
  Vector2i.UP,
]

const PATH_MASK := [1, 2, 4, 8]

func rotate_mask(m:int, d:int)->int:
  for i in posmod(d, 4):
    m = (m >> 1) | (m << 3)&0xf
  return m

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
