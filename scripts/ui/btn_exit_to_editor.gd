extends Button

func _ready() -> void:
  visible = GameController.editor_level != null
