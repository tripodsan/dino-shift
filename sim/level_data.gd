extends Resource
class_name LevelData

@export var title:String = ''

@export var par:int = 1

@export var plates:Dictionary[Vector2i, ItemData] = {}

@export var features:Dictionary[Vector2i, ItemData] = {}

@export var spares:Array[ItemData]

@export var max_id:int

# not serialized
var modified:bool = false
