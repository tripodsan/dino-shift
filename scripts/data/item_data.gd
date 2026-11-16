extends Resource
class_name ItemData

enum TYPE {
  NONE = -1,
  # 0 - 15
  PLATE_0000 = 0b00000,
  PLATE_0001 = 0b00001,
  PLATE_0011 = 0b00011,
  PLATE_0101 = 0b00101,
  PLATE_0111 = 0b00111,
  PLATE_1111 = 0b01111,
  # 16 - 32
  ROCK_0000  = 0b10000,
  ROCK_0001  = 0b10001,
  ROCK_0011  = 0b10011,
  ROCK_0101  = 0b10101,
  ROCK_0111  = 0b10111,
  ROCK_1111  = 0b11111,
  # 128 - ...
  SPAWN = 128,
  EXIT = 129,
  VOLCANO = 130,
  METEOR = 131,
  TREX = 132,
  RAPTOR = 133,
  GEYSIR = 134
}

@export var type:TYPE = TYPE.NONE

@export var id:int = 0

@export var rot:int = 0

func isFeature()->bool:
  return type >= TYPE.SPAWN

func isPlate()->bool:
  return type >= TYPE.PLATE_0000 and type <= TYPE.ROCK_1111

func isFixed()->bool:
  return type >= TYPE.ROCK_0000 and type <= TYPE.ROCK_1111

func getPathMask()->int:
  return type & 0x000f

func to_json()->Dictionary:
  return {
    't': type,
    'i': id,
    'r': rot
  }

static func from_json(obj:Dictionary)->ItemData:
  var ret:ItemData = ItemData.new()
  ret.type = obj['t']
  ret.id = obj['i']
  ret.rot = obj['r']
  return ret
