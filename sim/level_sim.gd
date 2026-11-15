
extends Node
class_name LevelSim

var data:LevelData

var board_state:BoardState

func init(data:LevelData)->void:
  self.data = data
  reset()

func reset()->void:
  board_state = BoardState.new()
  board_state.init(data)

class Step extends RefCounted:
  var plate_moves:Array[BoardState.Change]
  var pawn_moves:Array[BoardState.Change]
  var prev_state:BoardState
  var state:BoardState

func simulate(pos:Vector2i, skip_plates:bool)->Step:
  var step:Step = Step.new()
  step.prev_state = board_state
  step.state = board_state.duplicate()
  if not skip_plates:
    step.plate_moves = board_state.shift_plates(step.state, pos)
  step.pawn_moves = board_state.move_pawns(step.state)
  # todo: tick environment
  board_state = step.state
  return step

func rotate_spare(dir:int)->BoardState.PathCell:
  return board_state.rotate_spare(dir)
