extends PanelContainer
class_name LevelItemSettingsDialog

@onready var subtitle: Label = $vbox/subtitle
@onready var edit_total: SpinBox = $vbox/GridContainer/edit_total
@onready var edit_start: SpinBox = $vbox/GridContainer/edit_start

signal settings_applied(data:ItemData)

var item_data:ItemData

func _ready():
  hide()

func open(data:ItemData)->void:
  item_data = data
  subtitle.text = ItemData.TYPE.find_key(data.type).to_pascal_case()
  edit_total.value = data.props.get(&'tt', 3)
  edit_start.value = data.props.get(&'tl', 3)
  show()

func close()->void:
  settings_applied.emit(null)
  item_data = null
  hide()


func _on_btn_ok_pressed() -> void:
  item_data.props.set(&'tt', edit_total.value)
  item_data.props.set(&'tl', edit_start.value)
  settings_applied.emit(item_data)
  item_data = null
  hide()

func _on_btn_cancel_pressed() -> void:
  close()
