extends Node3D
class_name World

@export var current_level:Level

@onready var sim: LevelSim = $sim

@onready var lab_level_title: Label = %lab_level_title
@onready var lab_level_intro: Label = %lab_level_intro

signal level_completed()

signal level_failed(event:BoardState.Event)

signal spare_changed(p:Plate)

func _ready() -> void:
  if GameController.editor_level:
    current_level.default_data = GameController.editor_level
  load_level.call_deferred()

func load_level()->void:
  current_level.spare_changed.connect(_on_spare_changed)
  sim.init(current_level.default_data)
  current_level.init(sim)
  # todo - looks weird
  current_level.level_completed.connect(level_completed.emit)
  current_level.level_failed.connect(level_failed.emit)
  lab_level_title.text = current_level.default_data.title
  lab_level_intro.text = current_level.default_data.intro

func _unhandled_key_input(event):
  if event.is_action_pressed("rotate_left"):
    current_level.rotate_spare(-1)
  elif event.is_action_pressed("rotate_right"):
    current_level.rotate_spare(1)
  elif event.is_action_pressed("skip"):
    current_level.perform_move(Vector2i.ZERO, true)

func restart_level():
  current_level.reset()

func _on_spare_changed(p:Plate)->void:
  spare_changed.emit(p)

func _on_btn_rot_ccw_pressed() -> void:
  current_level.rotate_spare(-1)

func _on_btn_rot_cw_pressed() -> void:
  current_level.rotate_spare(1)
