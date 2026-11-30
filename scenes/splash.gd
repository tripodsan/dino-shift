extends Node3D

@onready var volcano: Volcano = $volcano
@onready var geysir: Geysir = $geysir
@onready var dino: Dino = $dino
@onready var meteor: Meteor = $meteor

func _ready() -> void:
  volcano.turns_left = 0
  geysir.turns_left = 0
  meteor.turns_left = 0
  dino.set_hint_skull(true)
  await get_tree().create_timer(0.2).timeout
  GameController.show_title.call_deferred()
