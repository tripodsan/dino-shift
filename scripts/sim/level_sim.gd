
extends Node
class_name LevelSim

var data:LevelData

var best_score:int # todo: not happy this lives here

var board_state:BoardState

var history:Array[BoardState] = []

signal state_updated()

signal level_updated()

func init(p_data:LevelData)->void:
  data = p_data
  best_score = GameController.save_file.get_level_best(data.level_id) # todo: not happy
  level_updated.emit.call_deferred()
  reset()

func reset()->void:
  board_state = BoardState.new()
  board_state.init(data)
  state_updated.emit()
  history.clear()

func set_best_score(best:int)->void:
  best_score = best
  level_updated.emit()

class Step extends RefCounted:
  var plate_moves:Array[BoardState.Change]
  var pawn_moves:Array[BoardState.Change]
  var env_moves:Array[BoardState.Change]
  var prev_state:BoardState
  var state:BoardState

func compute_next_step(pos:Vector2i, skip_plates:bool)->Step:
  var step:Step = Step.new()
  step.prev_state = board_state
  step.state = board_state.duplicate()
  if not skip_plates:
    step.plate_moves = board_state.shift_plates(step.state, pos)
  step.pawn_moves = board_state.move_pawns(step.state)
  step.env_moves = board_state.tick_environment(step.state)
  return step

func simulate(pos:Vector2i, skip_plates:bool)->Step:
  var step:Step = compute_next_step(pos, skip_plates)
  if step.env_moves.is_empty() and step.pawn_moves.is_empty() and step.plate_moves.is_empty():
    return null
  history.append(board_state)
  board_state = step.state
  state_updated.emit()
  return step

func get_spare_id()->int:
  return board_state.spares[0].id

func rotate_spare(dir:int)->BoardState.PathCell:
  return board_state.rotate_spare(dir)

func get_step_count()->int:
  return board_state.num_moves

func get_geyser(pos:Vector2i)->BoardState.Feat:
  return board_state.get_geyser(pos)

func can_undo()->bool:
  return not history.is_empty()

func undo()->BoardState:
  assert(can_undo())
  board_state = history.pop_back()
  state_updated.emit()
  return board_state
