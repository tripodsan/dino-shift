extends Label

var morf_tag: int
var last_morf := -1.0
var fv := FontVariation.new()

func _ready() -> void:
  fv.base_font = preload("res://fonts/Kablammo-Regular-VariableFont_MORF.ttf")
  add_theme_font_override("font", fv)
  morf_tag = TextServerManager.get_primary_interface().name_to_tag("MORF")

func _process(_delta):
  var t := Time.get_ticks_msec() / 1000.0
  var m := snappedf(30.0 + 30.0 * sin(t * 0.7), 1.0)   # 0, 2, 4 … 60 → at most 31 versions
  if m != last_morf:
    last_morf = m
    fv.variation_opentype = { morf_tag: m }
