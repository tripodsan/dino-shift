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
