extends PanelContainer
class_name GUILevelInfo

@export var sim:LevelSim

@onready var lab_level_title: Label = %lab_level_title
@onready var lab_step: Label = %lab_step
@onready var lab_par: Label = %lab_par
@onready var lab_level_intro: Label = %lab_level_intro
@onready var lab_best_title: Label = %lab_best_title
@onready var lab_best: Label = %lab_best

func _ready() -> void:
  sim.level_updated.connect(_on_level_updated)
  sim.state_updated.connect(_on_state_updated)

func _on_level_updated()->void:
  lab_level_title.text = sim.data.title
  lab_level_intro.text = sim.data.intro
  lab_par.text = str(sim.data.par)
  if sim.best_score > 0:
    lab_best.text = str(sim.best_score)
    lab_best.visible = true
    lab_best_title.visible = true
  else:
    lab_best.visible = false
    lab_best_title.visible = false

func _on_state_updated()->void:
  lab_step.text = str(sim.get_step_count())
