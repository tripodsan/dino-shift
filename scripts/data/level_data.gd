extends Resource
class_name LevelData

@export var level_id:String = ''

@export var title:String = ''

@export var intro:String = ''

@export var par:int = 1

@export var plates:Dictionary[Vector2i, ItemData] = {}

@export var features:Dictionary[Vector2i, ItemData] = {}

@export var spares:Array[ItemData]

@export var max_id:int

# not serialized
var modified:bool = false

func to_json()->Dictionary:
  var ret:={
    'title': title,
    'intro': intro,
    'par': par,
    'plates': {},
    'features': {},
    'spares': []
  }
  for p:Vector2i in plates:
    ret.plates[p] = plates[p].to_json()
  for p:Vector2i in features:
    ret.features[p] = features[p].to_json()
  for d:ItemData in spares:
    ret.spares.append(d.to_json())
  return ret

func is_empty()->bool:
  return title == '' and par == 1 and plates.is_empty() and features.is_empty() and spares.is_empty()

static func from_json(obj:Dictionary)->LevelData:
  var ret:LevelData = LevelData.new()
  ret.title = obj.get('title', '')
  ret.par = obj.get('par', 1)
  ret.intro = obj.get('intro', '')
  @warning_ignore('shadowed_variable')
  var plates:Dictionary = obj.get('plates', {})
  for str_pos:String in plates:
    var pos:Vector2i = str_to_var('Vector2i%s' % str_pos)
    ret.plates[pos] = ItemData.from_json(plates[str_pos])
    ret.plates[pos].id = ret.max_id
    ret.max_id += 1
  @warning_ignore('shadowed_variable')
  var features:Dictionary = obj.get('features', {})
  for str_pos:String in features:
    var pos:Vector2i = str_to_var('Vector2i%s' % str_pos)
    ret.features[pos] = ItemData.from_json(features[str_pos])
    ret.features[pos].id = ret.max_id
    ret.max_id += 1
  @warning_ignore('shadowed_variable')
  var spares:Array = obj.get('spares', [])
  for spare_str:Dictionary in spares:
    var spare:ItemData = ItemData.from_json(spare_str)
    spare.id = ret.max_id
    ret.spares.append(spare)
    ret.max_id += 1
  return ret

func to_share_string()->String:
  if is_empty(): return ''
  var json:String = JSON.stringify(to_json())
  var data:PackedByteArray = Global.gzip_encode(json)
  return Marshalls.raw_to_base64(data)

static func from_share_string(code:String)->LevelData:
  var data:PackedByteArray = Marshalls.base64_to_raw(code)
  var json:String = Global.gzip_decode(data)
  if not json: return null
  var obj:Dictionary = JSON.parse_string(json)
  if not obj: return null
  return LevelData.from_json(obj)
