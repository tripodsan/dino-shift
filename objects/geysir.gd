extends Feature
class_name Geysir

@onready var geysir: MeshInstance3D = $visual/geysir

func _ready():
  # doesn't look good and it easier to turn off here
  geysir.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
