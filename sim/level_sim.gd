
extends Node
class_name LevelSim

var data:LevelData

var board_state:BoardState

func init(data:LevelData)->void:
  self.data = data
  board_state = BoardState.new()
  board_state.init(data)

func shift_plates(pos:Vector2i)->Array[BoardState.Change]:
  var changes := board_state.shift_plates(pos)
  prints(changes)
  return changes

func rotate_spare(dir:int)->void:
  board_state.rotate_spare(dir)

func move_pawns()->Array[BoardState.PawnStep]:
  var steps := board_state.move_pawns()
  prints(steps)
  return steps

func tick_environment():
  pass
