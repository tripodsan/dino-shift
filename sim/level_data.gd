extends Resource
class_name LevelData

@export var plates:Dictionary[Vector2i, PlateData] = {}

@export var features:Dictionary[Vector2i, FeatureData] = {}

@export var spares:Array[PlateData]

@export var max_id:int
