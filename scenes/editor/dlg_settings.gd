extends PanelContainer
class_name LevelSettingsDialog

@onready var edit_title: LineEdit = $vbox/GridContainer/edit_title
@onready var edit_par: SpinBox = $vbox/GridContainer/edit_par
@onready var edit_intro: TextEdit = $vbox/GridContainer/edit_intro
@onready var edit_id: LineEdit = $vbox/GridContainer/edit_id

signal settings_applied(applied:bool)

var level_data:LevelData

func _ready():
  hide()

func open(data:LevelData)->void:
  level_data = data
  edit_title.text = data.title
  edit_par.value = data.par
  edit_intro.text = data.intro
  edit_id.text = data.level_id
  show()

func close()->void:
  settings_applied.emit(false)
  level_data = null
  hide()


func _on_btn_ok_pressed() -> void:
  level_data.title = edit_title.text.strip_edges()
  level_data.par = int(edit_par.value)
  level_data.intro = edit_intro.text.strip_edges()
  level_data.level_id = edit_id.text.strip_edges()
  level_data = null
  settings_applied.emit(true)
  hide()

func _on_btn_cancel_pressed() -> void:
  close()
