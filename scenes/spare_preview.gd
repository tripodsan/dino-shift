extends Node3D

@onready var plate: Plate = $plate

@export var world:World

func _ready() -> void:
  world.spare_changed.connect(_on_spare_changed)

func _on_spare_changed(p:Plate)->void:
  if p.path_mask != plate.path_mask:
    plate.path_mask = p.path_mask
    plate.rotation = p.rotation
  else:
    var _tween:Tween = create_tween() \
      .set_ease(Tween.EASE_IN_OUT);
    _tween.tween_property(plate, 'rotation_degrees:y', p.rotation_degrees.y, 0.25)
