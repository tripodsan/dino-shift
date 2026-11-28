@tool
extends Node
class_name SoundClip

@export var stream:AudioStream

@export var volume_adjust:float

## Prevents the same sfx played concurrently
@export var exclusive:bool

@export_tool_button('Play') var btn_play = _test_play

func _test_play():
  var player := AudioStreamPlayer.new()
  player.bus = &'sfx'
  player.stream = stream
  player.volume_db = volume_adjust
  player.finished.connect(func (): player.queue_free(), CONNECT_ONE_SHOT)
  add_child(player)
  player.play()
