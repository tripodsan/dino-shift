extends Area3D
class_name Arrow

var _hover:bool = false

var _modified:bool = false

var _reset_position:Vector3

@onready var shape: Node3D = $shape

signal hover_enter()
signal hover_exit()

var dir:int

func _ready() -> void:
  _reset_position = shape.position

func _process(_delta:float)->void:
  if _modified:
    _modified = false
    shape.position = _reset_position
    if _hover:
      shape.position.y -= 0.05

func _on_mouse_entered() -> void:
  _hover = true
  _modified = true
  hover_enter.emit()

func _on_mouse_exited() -> void:
  _hover = false
  _modified = true
  hover_exit.emit()
