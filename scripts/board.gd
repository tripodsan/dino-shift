extends Node3D
class_name Board

var scn_plate := preload('res://objects/plate.tscn')
var scn_nest := preload('res://objects/nest.tscn')
var scn_dino := preload('res://objects/dino.tscn')

var _bb_min:Vector2i
var _bb_max:Vector2i

# [id, plate]
var _plates_cache:Dictionary[int, Plate] = {}

var _dino_cache:Dictionary[int, Dino] = {}

func reset():
  _plates_cache.clear()
  _dino_cache.clear()
  for n:Node3D in get_children():
    remove_child(n)
    n.queue_free()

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

func get_dino(id:int)->Dino:
  return _dino_cache.get(id)

func get_dinos()->Array[Dino]:
  return _dino_cache.values()

func _create_plate(pos:Vector2i, pd:PlateData)->Plate:
    var p:Plate = scn_plate.instantiate()
    p.position = Vector3(pos.x, 0, pos.y)
    p.rotation_degrees.y = pd.rot * 90
    p.path_mask = pd.path_mask
    p.stone = 1 if pd.fixed else 0
    p.id = pd.id
    #p.hover_enter.connect(_on_plate_hover_enter.bind(p))
    #p.hover_exit.connect(_on_plate_hover_exit.bind(p))
    return p

func load_level(data:LevelData)->void:
  _bb_min = Vector2i(INT32_MAX, INT32_MAX)
  _bb_max = Vector2i(INT32_MIN, INT32_MIN)
  for pos:Vector2i in data.plates:
    var pd:PlateData = data.plates[pos]
    _bb_min = _bb_min.min(pos)
    _bb_max = _bb_max.max(pos)
    var p := _create_plate(pos, pd)
    add_child(p)
    p.enable_hover(true)
    assert(not _plates_cache.has(pd.id))
    _plates_cache[pd.id] = p
  for pos:Vector2i in data.features:
    var pd:FeatureData = data.features[pos]
    if pd.type == FeatureData.TYPE.GOAL:
      var n := scn_nest.instantiate()
      n.position = Vector3(pos.x, 0, pos.y)
      add_child(n)
    elif pd.type == FeatureData.TYPE.SPAWN:
      var d:Dino= scn_dino.instantiate()
      d.position = Vector3(pos.x, 0, pos.y)
      d.rotation_degrees.y = posmod(-pd.rot * 90, 360)
      add_child(d)
      _dino_cache[pd.id] = d
    elif pd.type == FeatureData.TYPE.TREX:
      var d:Dino= scn_dino.instantiate()
      d.type = &'trex'
      d.position = Vector3(pos.x, 0, pos.y)
      d.rotation_degrees.y = posmod(-pd.rot * 90, 360)
      add_child(d)
      _dino_cache[pd.id] = d
  for pd:PlateData in data.spares:
    var p:Plate = _create_plate(Vector2i.ZERO, pd)
    add_child(p)
    p.visible = false
    assert(not _plates_cache.has(pd.id))
    _plates_cache[pd.id] = p
