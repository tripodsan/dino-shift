@tool
extends Node3D
class_name Plate

@onready var collision: CollisionShape3D = $collision

@export_flags('E', 'S', 'W', 'N') var path_mask:int = 0:
  set(value):
    path_mask = value
    _dirty = true

@export var stone:bool = false:
  set(value):
    stone = value
    _dirty = true

@onready var _0011: Node3D = $'body/plates/plate_0011'
@onready var _0101: Node3D = $'body/plates/plate_0101'
@onready var _0111: Node3D = $'body/plates/plate_0111'
@onready var _1111: Node3D = $'body/plates/plate_1111'
@onready var _0000: Node3D = $'body/plates/plate_0000'
@onready var _0001: Node3D = $'body/plates/plate_0001'
@onready var _0011_rock: Node3D = $'body/plates/rock_0011'
@onready var _0101_rock: Node3D = $'body/plates/rock_0101'
@onready var _0111_rock: Node3D = $'body/plates/rock_0111'
@onready var _1111_rock: Node3D = $'body/plates/rock_1111'
@onready var _0000_rock: Node3D = $'body/plates/rock_0000'
@onready var _0001_rock: Node3D = $'body/plates/rock_0001'

class Geom:
  var node:Node3D
  var rot:int
  func _init(n:Node3D, r:int):
    node = n
    rot = r

@onready var MAPPING = {
  0b0000: Geom.new(_0000, 0),
  0b0001: Geom.new(_0001, 3),
  0b0010: Geom.new(_0001, 0),
  0b0011: Geom.new(_0011, 3),
  0b0100: Geom.new(_0001, 1),
  0b0101: Geom.new(_0101, 1),
  0b0110: Geom.new(_0011, 0),
  0b0111: Geom.new(_0111, 3),
  0b1000: Geom.new(_0001, 2),
  0b1001: Geom.new(_0011, 2),
  0b1010: Geom.new(_0101, 0),
  0b1011: Geom.new(_0111, 2),
  0b1100: Geom.new(_0011, 1),
  0b1101: Geom.new(_0111, 1),
  0b1110: Geom.new(_0111, 0),
  0b1111: Geom.new(_1111, 0),
}
@onready var MAPPING_ROCK = {
  0b0000: Geom.new(_0000_rock, 0),
  0b0001: Geom.new(_0001_rock, 3),
  0b0010: Geom.new(_0001_rock, 0),
  0b0011: Geom.new(_0011_rock, 3),
  0b0100: Geom.new(_0001_rock, 1),
  0b0101: Geom.new(_0101_rock, 1),
  0b0110: Geom.new(_0011_rock, 0),
  0b0111: Geom.new(_0111_rock, 3),
  0b1000: Geom.new(_0001_rock, 2),
  0b1001: Geom.new(_0011_rock, 2),
  0b1010: Geom.new(_0101_rock, 0),
  0b1011: Geom.new(_0111_rock, 2),
  0b1100: Geom.new(_0011_rock, 1),
  0b1101: Geom.new(_0111_rock, 1),
  0b1110: Geom.new(_0111_rock, 0),
  0b1111: Geom.new(_1111_rock, 0),
}

signal hover_enter()
signal hover_exit()

var _dirty:bool = false

var _visible_node:Node3D = null

func _ready() -> void:
  collision.disabled = true
  for n:Node3D in $body/plates.get_children():
    n.visible= false
    n.position = Vector3(0, -0.25, 0)
    n.scale = Vector3(0.95, 1.0, 0.95)
  _update_visual()

func _process(delta: float) -> void:
  if _dirty:
    _dirty = false
    _update_visual()

func _update_visual()->void:
  if _visible_node: _visible_node.visible = false
  var map:Geom = MAPPING_ROCK[path_mask] if stone else MAPPING[path_mask]
  map.node.visible = true
  map.node.rotation_degrees.y = -map.rot * 90
  _visible_node = map.node

func enable_hover(enable:bool)->void:
  collision.disabled = not enable

func _on_mouse_entered() -> void:
  hover_enter.emit()

func _on_mouse_exited() -> void:
  hover_exit.emit()
