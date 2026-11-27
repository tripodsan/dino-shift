extends Feature
class_name Dino

@onready var indicator: Node3D = $indicator
@onready var ind0: MeshInstance3D = $indicator/triangle
@onready var ind1: MeshInstance3D = $indicator/stem
@onready var debug: Node3D = $debug

var types:Dictionary[ItemData.TYPE, Dictionary] = {
  ItemData.TYPE.SPAWN: {
    'scn': preload('res://objects/dino_baby.tscn'),
    'mat': preload('res://objects/indicator_dino.material')
  },
  ItemData.TYPE.TREX: {
    'scn': preload('res://objects/dino_trex.tscn'),
    'mat': preload('res://objects/indicator_trex.material')
  }
}

@onready var visual: DinoVisual = $visual

func set_hint_skull(enable:bool)->void:
  if visual:
    visual.set_hint_skull(enable)

func _ready() -> void:
  if not Engine.is_editor_hint():
    debug.queue_free()
    debug = null
  indicator.visible = false
  if visual:
    remove_child(visual)
    visual.queue_free()

  visual = types[type].scn.instantiate()
  visual.rotation_degrees.y = -rot * 90
  ind0.material_override = types[type].mat
  ind1.material_override = types[type].mat
  add_child(visual)

func set_indicator(pos:Vector2i, dir:int)->void:
  pos -= Global.DIRS[dir]
  if dir < 0:
    indicator.visible = false
  else:
    indicator.visible = true
    indicator.global_position = Vector3(pos.x, 0, pos.y)
    indicator.global_rotation_degrees.y = -dir * 90

func set_rot_animated(r:int, tween:Tween = null)->Tween:
  set_rot(r)
  if _rot_modified:
    _rot_modified = false
    if not tween:
      tween = create_tween().set_ease(Tween.EASE_IN_OUT)
    Global.animate_rot_y(tween, visual, rot)
    return tween
  return null

func _process(_delta: float) -> void:
  if _rot_modified and visual:
    _rot_modified = false
    visual.rotation_degrees.y = -rot * 90
