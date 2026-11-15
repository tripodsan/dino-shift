extends PanelContainer
class_name EditorAlertDialog

@onready var lab_title: Label = $vbox/lab_title
@onready var lab_info: Label = $vbox/lab_info

signal closed()

func _ready():
  hide()

func open(msg:String, title:String = 'Alert')->EditorAlertDialog:
  lab_title.text = title
  lab_info.text = msg
  show()
  return self

func close()->void:
  hide()
  closed.emit()

func _on_btn_close_pressed() -> void:
  close()
