extends Node3D
class_name Level

var scn_plate := preload('res://objects/plate.tscn')
var scn_nest := preload('res://objects/nest.tscn')
var scn_dino := preload('res://objects/dino.tscn')

@export var default_data:LevelData

@onready var plates: Node3D = $plates
@onready var terrain: Node3D = $terrain
@onready var arrows: Node3D = $arrows

var _sim:LevelSim
var _bb_min:Vector2i
var _bb_max:Vector2i

func init(sim:LevelSim) -> void:
  _sim = sim
  load_level()
  add_arrows()
  build_terrain()

func _make_move(pos:Vector2i)->void:
  _sim.make_move(pos)

# -----------------------------------------
# init

func load_level()->void:
  _bb_min = Vector2i(INT32_MAX, INT32_MAX)
  _bb_max = Vector2i(INT32_MIN, INT32_MIN)
  for pos:Vector2i in _sim.data.cells:
    var pd:PlateData = _sim.data.cells[pos]
    _bb_min = _bb_min.min(pos)
    _bb_max = _bb_max.max(pos)
    var p:Plate = scn_plate.instantiate()
    p.position = Vector3(pos.x, 0, pos.y)
    p.rotation_degrees.y = pd.rot * 90
    p.path_mask = pd.path_mask
    p.stone = 0 if pd.type == PlateData.TYPE.PATH else 1
    plates.add_child(p)
  for pos:Vector2i in _sim.data.features:
    var pd:PlateData = _sim.data.features[pos]
    if pd.type == PlateData.TYPE.GOAL:
      var n := scn_nest.instantiate()
      n.position = Vector3(pos.x, 0, pos.y)
      plates.add_child(n)
    elif pd.type == PlateData.TYPE.SPAWN:
      var d := scn_dino.instantiate()
      d.position = Vector3(pos.x, 0, pos.y)
      d.rotation_degrees.y = pd.rot * 90
      plates.add_child(d)

# --------------------------------
# arrows

var scn_arrow := preload('res://objects/arrow.tscn')

var selected_arrow:Arrow

func add_arrows()->void:
  for pos:Vector2i in _sim.arrows:
    var arrow:Arrow = scn_arrow.instantiate()
    arrow.position = Vector3(pos.x, 0, pos.y)
    arrow.rotation_degrees.y = -90 * _sim.arrows[pos]
    arrow.hover_enter.connect(_on_arrow_hover_enter.bind(arrow))
    arrow.hover_exit.connect(_on_arrow_hover_exit.bind(arrow))
    arrow.clicked.connect(_on_arrow_clicked.bind(arrow))
    arrows.add_child(arrow)

func _on_arrow_hover_enter(arrow:Arrow)->void:
  selected_arrow = arrow
  prints('selected', arrow.position)

func _on_arrow_hover_exit(arrow:Arrow)->void:
  selected_arrow = null

func _on_arrow_clicked(arrow:Arrow)->void:
  _make_move(Vector2i(arrow.position.x, arrow.position.z))


# --------------------------------
# terrain

const SPREAD := 10
const LAVA_MOAT := 1.6

var scn_land := preload('res://objects/land.tscn')
var scn_rock := preload('res://objects/rock.tscn')
var scn_tree := preload('res://objects/tree.tscn')

@export var noise:FastNoiseLite

func build_terrain()->void:
  for z in range(_bb_min.y - SPREAD, _bb_max.y + SPREAD + 1):
    for x in range(_bb_min.x - SPREAD, _bb_max.x + SPREAD + 1):
      var ox:int = _bb_min.x - x if x <  _bb_min.x else (x - _bb_max.x if x > _bb_max.x else 0)
      var oz:int = _bb_min.y - z if z <  _bb_min.y else (z - _bb_max.y if z > _bb_max.y else 0)
      var d = max(ox, oz) + 0.35 * min(ox, oz)
      if d == 0: continue
      var n = (noise.get_noise_2d(x, z) + 1) / 2.0
      var coast = LAVA_MOAT + 0.4 + n * 2.2;
      if d < coast: continue
      var inland = d - coast
      var height = min(1.1, 0.06 + floor(inland * 0.7) * 0.14 + noise.get_noise_2d(x * 10 , z * 10) * 0.18)

      var l:LandTile = scn_land.instantiate()
      l.position = Vector3(x, height - 0.2, z)
      l.type = LandTile.TYPE.STONE if inland < 0.9 else LandTile.TYPE.GRASS
      l.variant = 0 if noise.get_noise_2d(x * 20, z * 20) < 0 else 1

      if l.type == LandTile.TYPE.STONE:
        for i in range(randi() % 3):
          var r:Node3D = scn_rock.instantiate()
          r.rotation = Vector3(randf_range(-PI, PI), randf_range(-PI, PI), randf_range(-PI, PI))
          r.position.x = randf_range(-0.4, 0.4)
          r.position.z = randf_range(-0.4, 0.4)
          r.scale = Vector3(randf_range(0.6, 1), randf_range(0.7, 1), randf_range(0.5, 1))
          l.add_child(r)
      else:
        if randf() > 0.8:
          var r:Node3D = scn_tree.instantiate()
          r.rotation = Vector3(0, randf_range(-PI, PI), 0)
          r.position.x = randf_range(-0.4, 0.4)
          r.position.z = randf_range(-0.4, 0.4)
          var s := randf_range(0.8, 1.0)
          r.scale = Vector3(s, s, s)
          l.add_child(r)

      terrain.add_child(l)
