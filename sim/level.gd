extends Node
class_name LevelSim

var data:LevelData

var arrows:Dictionary[Vector2i, int] = {}

var dinos:Dictionary[Vector2i, PlateData] = {}

var spare:PlateData

func init(p_data:LevelData)->void:
  data = p_data.duplicate(true)
  init_arrows()
  init_objects()
  spare = PlateData.new() # todo: define in level editor
  spare.path_mask = 1 + 4

func init_objects()->void:
  for pos:Vector2i in data.cells:
    var pd:PlateData = data.cells[pos]
    if pd.type == PlateData.TYPE.SPAWN:
      dinos[pos] = pd

func init_arrows()->void:
  for pos:Vector2i in data.cells:
    for i in 4:
      var d:Vector2i = Global.DIRS[i]
      var p := pos + d
      if data.cells.has(p): continue
      # check if there is a static rock in opposite direction
      var blocked := false
      var check := pos
      while not blocked and data.cells.has(check):
        var pd:PlateData = data.cells[check]
        if pd.type != PlateData.TYPE.PATH:
          blocked = true
        check = check - d
      if not blocked:
        arrows[p] = posmod(2 + i, 4)

func make_move(pos:Vector2i)->void:
  var dir:int = arrows[pos]
  prints('move %s -> %d' % [pos, dir])
