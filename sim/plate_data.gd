extends Resource
class_name PlateData

@export var id:int = 0

@export var rot:int = 0

@export var fixed:bool = false

# path mask (E=1, S=2, W=4, N=8)
@export_flags('E', 'S', 'W', 'N') var path_mask:int = 0
