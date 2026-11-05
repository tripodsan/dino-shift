extends Label

var fv := FontVariation.new()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
  fv.base_font = preload("res://fonts/Kablammo-Regular-VariableFont_MORF.ttf")
  add_theme_font_override("font", fv)

func _process(delta):
  var t := Time.get_ticks_msec() / 1000.0
  var morf_tag := TextServerManager.get_primary_interface().name_to_tag("MORF")
  fv.variation_opentype = { morf_tag: 30.0 + 30.0 * sin(t * 0.7) }
