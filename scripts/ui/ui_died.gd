extends CenterContainer
class_name UIFailed

@onready var lab_failed_trex: Label = %lab_failed_trex
@onready var lab_failed_lava: Label = %lab_failed_lava
@onready var lab_failed_meteor: Label = %lab_failed_meteor
@onready var lab_failed_vulcano: Label = %lab_failed_vulcano
@onready var lab_failed_raptor: Label = %lab_failed_raptor
@onready var lab_failed_geyser: Label = %lab_failed_geyser
@onready var lab_failed_lava_field: Label = %lab_failed_lava_field

@onready var btn_exit_to_title: Button = $PanelContainer/VBoxContainer/btn_exit_to_title
@onready var btn_exit_to_editor: Button = $PanelContainer/VBoxContainer/btn_exit_to_editor

@onready var msgs:Dictionary[BoardState.Event, Label] = {
  BoardState.Event.FAIL_TREX: lab_failed_trex,
  BoardState.Event.FAIL_LAVA: lab_failed_lava,
  BoardState.Event.FAIL_METEOR: lab_failed_meteor,
  BoardState.Event.FAIL_VULCANO: lab_failed_vulcano,
  BoardState.Event.FAIL_RAPTOR: lab_failed_raptor,
  BoardState.Event.FAIL_GEYSER: lab_failed_geyser,
  BoardState.Event.FAIL_LAVA_PLATE: lab_failed_lava_field,
}

func set_fail_reason(evt:BoardState.Event):
  for e:BoardState.Event in msgs:
    msgs[e].visible = e == evt
