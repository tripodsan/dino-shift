extends Node3D
class_name Board

var scn_plate := preload('res://objects/plate.tscn')

var ITEM_SCENES:Dictionary[ItemData.TYPE, PackedScene] = {
  ItemData.TYPE.SPAWN: preload('res://objects/dino.tscn'),
  ItemData.TYPE.EXIT:  preload('res://objects/nest.tscn'),
  ItemData.TYPE.VOLCANO:  preload('res://objects/volcano.tscn'),
  #ItemData.TYPE.METEOR
  ItemData.TYPE.TREX:  preload('res://objects/dino.tscn'),
  #ItemData.TYPE.RAPTOR
  ItemData.TYPE.GEYSER: preload('res://objects/geyser.tscn')
}

@export var level_editor_mode:bool = false

var _bb_min:Vector2i
var _bb_max:Vector2i

# [id, plate]
var _plates_cache:Dictionary[int, Plate] = {}

# [id, plate]
var _features_cache:Dictionary[int, Feature] = {}

func reset():
  _plates_cache.clear()
  _features_cache.clear()
  Global.clear_children(self)

func get_plate(id:int)->Plate:
  return _plates_cache.get(id)

func add_plate(id:int, p:Plate)->void:
  assert(not _plates_cache.has(id))
  _plates_cache[id] = p
  p.reparent(self)

func delete_plate(id:int)->void:
  var plate:Plate = _plates_cache.get(id)
  assert(plate)
  if plate:
    remove_child(plate)
    plate.queue_free()
    _plates_cache.erase(id)

func get_feature(id:int)->Feature:
  return _features_cache.get(id)

func add_feature(id:int, d:Feature)->void:
  assert(not _features_cache.has(id))
  _features_cache[id] = d
  d.reparent(self)

func delete_feature(id:int)->void:
  var feat:Feature = _features_cache.get(id)
  if feat:
    remove_child(feat)
    feat.queue_free()
    _features_cache.erase(id)

func get_features()->Array[Feature]:
  return _features_cache.values()

func get_item_by_data(d:ItemData)->Item:
  if d.is_plate():
    return _plates_cache.get(d.id)
  return _features_cache.get(d.id)

func create_plate_node(pos:Vector2i, d:ItemData)->Plate:
  var p:Plate = scn_plate.instantiate()
  p.position = Vector3(pos.x, 0, pos.y)
  p.rot = d.rot
  p.type = d.type
  p.id = d.id
  return p

func create_feature_node(pos:Vector2i, d:ItemData)->Feature:
  var f:Feature = ITEM_SCENES[d.type].instantiate()
  f.position = Vector3(pos.x, 0, pos.y)
  f.rot = d.rot
  f.type = d.type
  f.id = d.id
  f.editor_mode = level_editor_mode
  # todo: should probably done via the board_state
  if d.type == ItemData.TYPE.GEYSER or d.type == ItemData.TYPE.VOLCANO:
    f.turns_total = d.get_prop(&'tt', 3)
    f.turns_left = d.get_prop(&'tl', f.turns_total)
  return f

func load_level(data:LevelData)->void:
  _bb_min = Vector2i(INT32_MAX, INT32_MAX)
  _bb_max = Vector2i(INT32_MIN, INT32_MIN)
  for pos:Vector2i in data.plates:
    var d:ItemData = data.plates[pos]
    _bb_min = _bb_min.min(pos)
    _bb_max = _bb_max.max(pos)
    var p := create_plate_node(pos, d)
    add_child(p)
    p.enable_hover(true)
    assert(not _plates_cache.has(d.id))
    _plates_cache[d.id] = p
  for pos:Vector2i in data.features:
    var d:ItemData = data.features[pos]
    var f:= create_feature_node(pos, d)
    _features_cache[d.id] = f
    add_child(f)
    if d.type == ItemData.TYPE.GEYSER:
      var pd:ItemData = data.plates.get(pos)
      if pd:
        _plates_cache.get(pd.id).set_cracked(true)

  for pd:ItemData in data.spares:
    var p:Plate = create_plate_node(Vector2i.ZERO, pd)
    add_child(p)
    p.visible = false
    assert(not _plates_cache.has(pd.id))
    _plates_cache[pd.id] = p
