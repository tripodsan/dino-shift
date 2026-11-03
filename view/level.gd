extends Node3D
class_name Level

var scn_plate := preload('res://objects/plate.tscn')
var scn_nest := preload('res://objects/nest.tscn')

@export var data:LevelData

@onready var plates: Node3D = $plates

func _ready() -> void:
  load_level()

func load_level()->void:
  for pos:Vector2i in data.cells:
    var pd:PlateData = data.cells[pos]
    var p:Plate = scn_plate.instantiate()
    p.position = Vector3(pos.x, 0, pos.y)
    p.path_mask = pd.path_mask
    p.stone = 0 if pd.type == PlateData.TYPE.PATH else 1
    plates.add_child(p)
  for pos:Vector2i in data.features:
    var pd:PlateData = data.features[pos]
    if pd.type == PlateData.TYPE.GOAL:
      var n := scn_nest.instantiate()
      n.position = Vector3(pos.x, 0, pos.y)
      plates.add_child(n)
