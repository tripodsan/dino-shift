extends Feature
class_name Dino

@onready var indicator: Node3D = $indicator
@onready var ind0: MeshInstance3D = $indicator/triangle
@onready var ind1: MeshInstance3D = $indicator/stem

var types:Dictionary[FeatureData.TYPE, Dictionary] = {
  FeatureData.TYPE.SPAWN: {
    'scn': preload('res://objects/dino_baby.tscn'),
    'mat': preload('res://objects/indicator_dino.material')
  },
  FeatureData.TYPE.TREX: {
    'scn': preload('res://objects/dino_trex.tscn'),
    'mat': preload('res://objects/indicator_trex.material')
  }
}

@onready var visual: DinoVisual = $visual

func _ready() -> void:
  indicator.visible = false
  if visual:
    remove_child(visual)
    visual.queue_free()

  visual = types[type].scn.instantiate()
  ind0.material_override = types[type].mat
  ind1.material_override = types[type].mat

  add_child(visual)

func set_indicator(dir:int)->void:
  if dir < 0:
    indicator.visible = false
  else:
    indicator.visible = true
    indicator.global_position = global_position
    indicator.global_rotation_degrees.y = -dir * 90
