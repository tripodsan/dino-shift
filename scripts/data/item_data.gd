extends Resource
class_name ItemData

const FEATURE_OFFSET = 0x1000
const MASK_CRACKED = 0b10_0000

enum TYPE {
  NONE = -1,
  # 0 - 15
  PLATE_0000 = 0b0_0000,
  PLATE_0001 = 0b0_0001,
  PLATE_0011 = 0b0_0011,
  PLATE_0101 = 0b0_0101,
  PLATE_0111 = 0b0_0111,
  PLATE_1111 = 0b0_1111,
  # 16 - 32
  ROCK_0000  = 0b1_0000,
  ROCK_0001  = 0b1_0001,
  ROCK_0011  = 0b1_0011,
  ROCK_0101  = 0b1_0101,
  ROCK_0111  = 0b1_0111,
  ROCK_1111  = 0b1_1111,
  # 32 - 64
  PLATE_0000_CRACKED = 0b10_0000,
  PLATE_0001_CRACKED = 0b10_0001,
  PLATE_0011_CRACKED = 0b10_0011,
  PLATE_0101_CRACKED = 0b10_0101,
  PLATE_0111_CRACKED = 0b10_0111,
  PLATE_1111_CRACKED = 0b10_1111,
  # 64 - 128
  ROCK_0000_CRACKED  = 0b11_0000,
  ROCK_0001_CRACKED  = 0b11_0001,
  ROCK_0011_CRACKED  = 0b11_0011,
  ROCK_0101_CRACKED  = 0b11_0101,
  ROCK_0111_CRACKED  = 0b11_0111,
  ROCK_1111_CRACKED  = 0b11_1111,
  # 0x1000 - ...
  DINO  =   FEATURE_OFFSET,
  EXIT =    FEATURE_OFFSET + 1,
  VOLCANO = FEATURE_OFFSET + 2,
  METEOR =  FEATURE_OFFSET + 3,
  TREX =    FEATURE_OFFSET + 4,
  RAPTOR =  FEATURE_OFFSET + 5,
  GEYSER =  FEATURE_OFFSET + 6
}

@export var type:TYPE = TYPE.NONE

@export var id:int = 0

@export var rot:int = 0

@export var props:Dictionary

func is_feature()->bool:
  return type >= TYPE.DINO

func is_plate()->bool:
  return type >= TYPE.PLATE_0000 and type <= TYPE.ROCK_1111

static func is_type_fixed(p_type:TYPE)->bool:
  return p_type >= TYPE.ROCK_0000 and p_type <= TYPE.ROCK_1111

func is_fixed()->bool:
  return ItemData.is_type_fixed(type)

static func is_type_predator(p_type:TYPE)->bool:
  return p_type == TYPE.TREX or p_type == TYPE.RAPTOR

func is_predator()->bool:
  return ItemData.is_type_predator(type)

func has_props()->bool:
  return type == TYPE.VOLCANO or type == TYPE.METEOR or type == TYPE.GEYSER

func get_prop(name:StringName, default:Variant)->Variant:
  return props.get(name, default) if props else default

func get_path_mask()->int:
  return type & 0x000f

func to_json()->Dictionary:
  var ret = {
    't': type,
    'i': id,
    'r': rot
  }
  if props:
    ret.p = props
  return ret

static func from_json(obj:Dictionary)->ItemData:
  var ret:ItemData = ItemData.new()
  ret.type = obj['t']
  ret.id = obj['i']
  ret.rot = obj['r']
  if obj.has('p'):
    ret.props = obj.get('p')
  return ret
