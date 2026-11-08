@tool
extends Node3D

@onready var map: GodotEditorMap = $map
@onready var objects: Node3D = $objects
@onready var spares_map:GodotEditorMap = $spares

@export var data: LevelData
@export_tool_button("Bake Level Data") var bake_action = bake

# base mask of each piece in its unrotated pose (N=1, E=2, S=4, W=8)
const BASE := { "end": 1, "straight": 5, "corner": 3, "tee": 7, "cross": 15 }

func rotate_mask(m: int, quarter_turns: int) -> int:
  for i in posmod(quarter_turns, 4):
    m = ((m << 1) | (m >> 3)) & 15   # N→E→S→W
  return m

func bake() -> void:
  var cells:Dictionary[Vector2i, PlateData]= {}
  var id:int = 0
  for c in map.get_used_cells():
    var name := map.mesh_library.get_item_name(map.get_cell_item(c))   # e.g. "corner", "corner_rock", "nest"
    var b := map.get_basis_with_orthogonal_index(map.get_cell_item_orientation(c))
    var rot := int(round(b.get_euler().y / (PI / 2.0)))
    var kind := name.trim_suffix("_rock")
    var pd:PlateData = PlateData.new()
    pd.id = id
    pd.rot = rot
    pd.fixed = name.ends_with('_rock')
    pd.path_mask = BASE.get(kind, 0)
    cells[Vector2i(c.x, c.z)] = pd
    id += 1

  var spares:Array[PlateData]
  for c in spares_map.get_used_cells():
    var name := spares_map.mesh_library.get_item_name(spares_map.get_cell_item(c))   # e.g. "corner", "corner_rock", "nest"
    var b := spares_map.get_basis_with_orthogonal_index(spares_map.get_cell_item_orientation(c))
    var rot := int(round(-b.get_euler().y / (PI / 2.0)))
    var kind := name.trim_suffix("_rock")
    var pd:PlateData = PlateData.new()
    pd.id = id
    pd.rot = rot
    pd.fixed = name.ends_with('_rock')
    pd.path_mask = BASE.get(kind, 0)
    spares.append(pd)
    id += 1

  var features:Dictionary[Vector2i, FeatureData]= {}
  for n:Node3D in objects.get_children():
    var pd:FeatureData = FeatureData.new()
    pd.id = id
    pd.type = FeatureData.TYPE[n.name.to_upper()]
    prints(n.rotation_degrees.y)
    pd.rot = posmod(-round(n.rotation_degrees.y / 90), 4)
    features[Vector2i(n.position.x, n.position.z)] = pd
    id += 1

  data.plates = cells
  data.features = features
  data.spares = spares
  ResourceSaver.save(data)
  print("Baked %d cells, %d features" % [cells.size(), features.size()])
