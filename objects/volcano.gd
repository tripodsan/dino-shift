@tool
extends Feature
class_name Volcano

@export var caldera_mat:ShaderMaterial
@export var plate_mat:ShaderMaterial
@onready var debug: Node3D = $visual/debug
@onready var lava_plate: MeshInstance3D = $visual/vulcano/lava_plate
@onready var volcano: MeshInstance3D = $visual/vulcano/volcano
@onready var visual: Node3D = $visual

func _ready() -> void:
  if not Engine.is_editor_hint():
    debug.queue_free()
  volcano.set_surface_override_material(1, caldera_mat)
  lava_plate.set_surface_override_material(1, plate_mat)

func _process(_delta: float) -> void:
  if _rot_modified and visual:
    _rot_modified = false
    visual.rotation_degrees.y = -rot * 90
