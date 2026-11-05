
extends Node
class_name LevelSim

var data:LevelData

var board_state:BoardState

func init(data:LevelData)->void:
  self.data = data
  board_state = BoardState.new()
  board_state.init(data)

func make_move(pos:Vector2i)->Array[BoardState.Change]:
  var changes := board_state.make_move(pos)
  prints(changes)
  return changes

func rotate_spare(dir:int)->void:
  board_state.rotate_spare(dir)
