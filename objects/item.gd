extends Node3D
class_name Item

@export var type:ItemData.TYPE: set = set_type

@export var id:int

@export var rot:int: set = set_rot

var _rot_modified:bool = false

var _type_modified:bool = false

func set_type(t:ItemData.TYPE)->void:
  if t != type:
    _type_modified = true
    type = t

func set_rot(r:int)->void:
  r = posmod(r, 4)
  if r != rot:
    _rot_modified = true
    rot = r

## Set the rot to the given direction [code]r[/code] and animate it.
## Returns a tween if [code]rot[/code] was changed
func set_rot_animated(r:int, _tween:Tween = null)->Tween:
  set_rot(r)
  return null
