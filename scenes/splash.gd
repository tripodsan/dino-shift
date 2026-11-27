extends Control

func _ready() -> void:
  GameController.show_title.call_deferred()
