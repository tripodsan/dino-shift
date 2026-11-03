@tool
extends Node3D

@onready var map: EditorMap = $map
@onready var objects: Node3D = $objects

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
  for c in map.get_used_cells():
    var name := map.mesh_library.get_item_name(map.get_cell_item(c))   # e.g. "corner", "corner_rock", "nest"
    var b := map.get_basis_with_orthogonal_index(map.get_cell_item_orientation(c))
    var rot := int(round(-b.get_euler().y / (PI / 2.0)))
    var kind := name.trim_suffix("_rock")
    var pd:PlateData = PlateData.new()
    pd.rot = rot
    pd.type = PlateData.TYPE.ROCK if name.ends_with('_rock') else PlateData.TYPE.PATH
    pd.path_mask = BASE.get(kind, 0)
    cells[Vector2i(c.x, c.z)] = pd

  var features:Dictionary[Vector2i, PlateData]= {}
  for n in objects.get_children():
    var pd:PlateData = PlateData.new()
    pd.type = PlateData.TYPE[n.name.to_upper()]
    features[Vector2i(n.position.x, n.position.z)] = pd

  data.cells = cells
  data.features = features
  ResourceSaver.save(data)
  print("Baked %d cells, %d features" % [cells.size(), features.size()])
