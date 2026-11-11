extends Resource
class_name EditorItemMeta

@export var path_mask:int

@export var fixed:bool

func _init(p:int = 0, f:bool = false)->void:
  path_mask = p
  fixed = f
