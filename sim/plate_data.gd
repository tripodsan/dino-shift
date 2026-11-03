extends Resource
class_name PlateData

enum TYPE { PATH, ROCK, SPAWN, GOAL, VOLCANO, METEOR, RAPTOR }

@export var type:TYPE = TYPE.PATH

@export var rot:int = 0

# path mask (E=1, S=2, W=4, N=8)
@export_flags('E', 'S', 'W', 'N') var path_mask:int = 0
