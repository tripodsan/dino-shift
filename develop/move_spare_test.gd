extends Node2D

var gs:GridSelect = GridSelect.new()

func cart2map(v:Vector2)->Vector2i:
  return Vector2i((v.x - 16) / 32, (v.y - 16) / 32)

func _ready() -> void:
  for n:Sprite2D in get_children():
    var pos = cart2map(n.position)
    gs.add_item(pos, n)

func _unhandled_input(event):
  if event.is_action_pressed('plate_left'):
    move_spare(2)
  elif event.is_action_pressed('plate_right'):
    move_spare(0)
  elif event.is_action_pressed('plate_up'):
    move_spare(3)
  elif event.is_action_pressed('plate_down'):
    move_spare(1)

func move_spare(d:int)->void:
  var n:GridSelect.GSItem = gs.get_selected()
  var next:GridSelect.GSItem
  if not n:
    n = gs.select_first()
  else:
    next = gs.select_neighbour(n, d)
    if next:
      n.obj.modulate = Color.WHITE
  if next:
    next.obj.modulate = Color.GREEN
