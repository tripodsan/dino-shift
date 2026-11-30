extends Node3D

@onready var volcano: Volcano = $volcano
@onready var geysir: Geysir = $geysir
@onready var dino: Dino = $dino
@onready var meteor: Meteor = $meteor

func _ready() -> void:
  CursorController.set_shape(&'wait')
  volcano.turns_left = 0
  geysir.turns_left = 0
  dino.set_hint_skull(true)
  meteor.impact_finished.connect(GameController.show_title, CONNECT_ONE_SHOT)
  meteor.impact()
