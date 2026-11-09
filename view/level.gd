extends Node3D
class_name Level

var scn_plate := preload('res://objects/plate.tscn')
var scn_nest := preload('res://objects/nest.tscn')
var scn_dino := preload('res://objects/dino.tscn')

@export var default_data:LevelData

@onready var plates: Node3D = $plates
@onready var terrain: Node3D = $terrain
@onready var arrows: Node3D = $arrows

var _sim:LevelSim
var _bb_min:Vector2i
var _bb_max:Vector2i

# [id, plate]
var _plates_cache:Dictionary[int, Plate] = {}

var _dino_cache:Dictionary[int, Dino] = {}

signal level_completed()

signal level_failed(event:BoardState.Event)

func init(sim:LevelSim) -> void:
  _sim = sim
  load_level()
  add_arrows()
  build_terrain()
  update_move_indicators()

func reset()->void:
  _sim.reset()
  _plates_cache.clear()
  _dino_cache.clear()
  remove_child(plates)
  plates.queue_free()
  plates = Node3D.new()
  add_child(plates)
  load_level()
  update_move_indicators()

func perform_move(pos:Vector2i, skip_plates:bool)->void:
  # wait until tween finished
  if _tween: return
  var step:LevelSim.Step = _sim.simulate(pos, skip_plates)
  _apply_plate_changes(step)
  _apply_pawn_steps(step)
  # _apply enironment

const MOVE_SPEED := 0.25

var _tween:Tween = null

func _apply_plate_changes(step:LevelSim.Step)->void:
  var changes:Array[BoardState.Change] = step.plate_moves
  if changes.is_empty(): return
  hide_move_indicators()
  var rider_sink:Dino = null
  assert(not _tween)
  _tween = create_tween() \
    .set_ease(Tween.EASE_IN_OUT)
  _tween.finished.connect(_on_move_anim_finished, CONNECT_ONE_SHOT)
  for c:BoardState.Change in changes:
    if c.type == BoardState.ChangeType.MOVE:
      var p:Plate = _plates_cache[c.cell.id]
      _tween.parallel().tween_property(p, 'position', Vector3(c.pos.x, 0, c.pos.y), MOVE_SPEED)
      if c.rider:
        if c.rider_hop:
          _tween_add_rider_hop(c.rider)
        else:
          var d:Dino = _dino_cache[c.rider.id]
          _tween.parallel().tween_property(d, 'position', Vector3(c.pos.x, 0, c.pos.y), MOVE_SPEED)

    elif c.type == BoardState.ChangeType.DELETE:
      var p:Plate = _plates_cache[c.cell.id]
      p.enable_hover(false)
      _tween.parallel().tween_property(p, 'position', Vector3(c.pos.x, -0.1, c.pos.y), MOVE_SPEED)
      if c.rider:
        if c.rider_hop:
          _tween_add_rider_hop(c.rider)
        else:
          rider_sink = _dino_cache[c.rider.id]
          _tween.parallel().tween_property(rider_sink, 'position', Vector3(c.pos.x, 0, c.pos.y), MOVE_SPEED)
      _tween.chain().tween_property(p, 'position', Vector3(0, -0.8, 0), MOVE_SPEED).as_relative()

    elif c.type == BoardState.ChangeType.SUBDUCT:
      var p:Plate = _plates_cache[c.cell.id]
      p.enable_hover(false)
      _tween.parallel().tween_property(p, 'position', Vector3(c.pos.x, -0.1, c.pos.y), MOVE_SPEED)
      # make subduction plate move a little
      var sp:Plate = _get_plate_at_pos(c.pos, step.state)
      if sp:
        var sd:Dino = _get_dino_at_pos(c.pos, step.prev_state)
        _tween.parallel().tween_method(_animate_subduction_plate.bind(sp, sd), 0.0, 1.0, MOVE_SPEED).set_trans(Tween.TRANS_LINEAR)
      if c.rider:
        _tween_add_rider_hop(c.rider)
      _tween.chain().tween_property(p, 'position', Vector3(0, -0.8, 0), MOVE_SPEED).as_relative()

    elif c.type == BoardState.ChangeType.ADD:
      # ensure spare plate is visible and at the correct location
      var p:Plate = _plates_cache[c.cell.id]
      p.enable_hover(true)
      var sp:Vector2i = c.pos - Global.DIRS[c.dir]
      p.position = Vector3i(sp.x, 0, sp.y)
      p.visible = true
      _tween.parallel().tween_property(p, 'position', Vector3(c.pos.x, 0, c.pos.y), MOVE_SPEED)

  if rider_sink:
    _tween.parallel().tween_property(rider_sink, 'position', Vector3(0, -2, 0), MOVE_SPEED * 3).as_relative()
    _tween.parallel().tween_property(rider_sink, 'rotation_degrees:y', 3*360, MOVE_SPEED * 3).as_relative()

func _tween_add_rider_hop(p:BoardState.Pawn)->void:
  _tween.parallel().tween_subtween(_create_hop_tween(_dino_cache[p.id]))

func _animate_subduction_plate(value:float, p:Plate, d:Dino)->void:
  p.position.y = sin(PI * value) * 0.05
  if d:
    d.position.y = sin(PI * value) * 0.05

func _create_hop_tween(p:Node3D) -> Tween:
  var y0 := position.y
  var tw := create_tween()
  var t_up := MOVE_SPEED / 2.0
  var t_down := MOVE_SPEED / 2.0
  var height := 0.6
  # anticipation
  tw.tween_property(p, "scale", Vector3(1.15, 0.75, 1.15), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
  # rise: decelerate, stretch
  tw.tween_property(p, "position:y", y0 + height, t_up).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
  tw.parallel().tween_property(p, "scale", Vector3(0.9, 1.15, 0.9), t_up * 0.6)
  # fall: accelerate, back to normal
  tw.tween_property(p, "position:y", y0, t_down).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
  tw.parallel().tween_property(p, "scale", Vector3.ONE, t_down)
  # landing squash and settle
  tw.tween_property(p, "scale", Vector3(1.1, 0.85, 1.1), 0.04)
  tw.tween_property(p, "scale", Vector3.ONE, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
  return tw

func _apply_pawn_steps(step:LevelSim.Step)->void:
  var steps:Array[BoardState.Change] = step.pawn_moves
  if steps.is_empty(): return
  if not _tween:
    _tween = create_tween().set_ease(Tween.EASE_IN_OUT)
    _tween.finished.connect(_on_move_anim_finished, CONNECT_ONE_SHOT)

  for ps:BoardState.Change in steps:
    var d:Dino = _dino_cache[ps.rider.id]
    var rot:int = posmod(-ps.dir * 90, 360)
    var d_rot = rot - d.rotation_degrees.y
    if d_rot != 0:
      prints(d.rotation_degrees.y, '-->', rot, d_rot)
      if abs(d_rot) == 270:
        # avoid overturns
        d_rot /= -3
        d.rotation_degrees.y = rot - d_rot
      _tween.tween_property(d, 'rotation_degrees:y', rot, MOVE_SPEED)
    _tween.tween_property(d, 'position', Vector3(ps.pos.x, 0, ps.pos.y), MOVE_SPEED)

func _get_plate_at_pos(pos:Vector2i, board_state:BoardState)->Plate:
  var cell:BoardState.PathCell = board_state.cells.get(pos)
  return _plates_cache.get(cell.id) if cell else null

func _get_dino_at_pos(pos:Vector2i, board_state:BoardState)->Dino:
  var cell:BoardState.Pawn = board_state.pawns.get(pos)
  return _dino_cache.get(cell.id) if cell else null

func _on_move_anim_finished():
  _tween = null
  if _sim.board_state.final_event == BoardState.Event.WIN:
    level_completed.emit()
    return
  elif _sim.board_state.final_event:
    level_failed.emit(_sim.board_state.final_event)

  update_move_indicators()
  if selected_arrow:
    _on_arrow_hover_enter(selected_arrow)

func rotate_spare(dir:int)->void:
  if _tween and _tween.is_running():
    # wait until tween finished
    return
  _sim.rotate_spare(dir)
  var sp:Plate = _plates_cache[_sim.board_state.spares[0].id]
  _tween = create_tween() \
    .set_ease(Tween.EASE_IN_OUT);
  _tween.tween_property(sp, 'rotation_degrees:y', sp.rotation_degrees.y - dir * 90, MOVE_SPEED)
  _tween.finished.connect(_on_move_anim_finished, CONNECT_ONE_SHOT)

func hide_move_indicators()->void:
  for d:Dino in _dino_cache.values():
    d.set_indicator(-1)

func update_move_indicators()->void:
  var steps:Array[BoardState.Change] = _sim.board_state.get_pawn_move_directions()
  for ps:BoardState.Change in steps:
    var d:Dino = _dino_cache[ps.rider.id]
    d.set_indicator(ps.dir)


# -----------------------------------------
# init

func _create_plate(pos:Vector2i, pd:PlateData)->Plate:
    var p:Plate = scn_plate.instantiate()
    p.position = Vector3(pos.x, 0, pos.y)
    p.rotation_degrees.y = pd.rot * 90
    p.path_mask = pd.path_mask
    p.stone = 1 if pd.fixed else 0
    p.id = pd.id
    p.hover_enter.connect(_on_plate_hover_enter.bind(p))
    p.hover_exit.connect(_on_plate_hover_exit.bind(p))
    return p

func load_level()->void:
  _bb_min = Vector2i(INT32_MAX, INT32_MAX)
  _bb_max = Vector2i(INT32_MIN, INT32_MIN)
  for pos:Vector2i in _sim.data.plates:
    var pd:PlateData = _sim.data.plates[pos]
    _bb_min = _bb_min.min(pos)
    _bb_max = _bb_max.max(pos)
    var p := _create_plate(pos, pd)
    plates.add_child(p)
    p.enable_hover(true)
    assert(not _plates_cache.has(pd.id))
    _plates_cache[pd.id] = p
  for pos:Vector2i in _sim.data.features:
    var pd:FeatureData = _sim.data.features[pos]
    if pd.type == FeatureData.TYPE.GOAL:
      var n := scn_nest.instantiate()
      n.position = Vector3(pos.x, 0, pos.y)
      plates.add_child(n)
    elif pd.type == FeatureData.TYPE.SPAWN:
      var d:Dino= scn_dino.instantiate()
      d.position = Vector3(pos.x, 0, pos.y)
      d.rotation_degrees.y = posmod(-pd.rot * 90, 360)
      plates.add_child(d)
      _dino_cache[pd.id] = d
    elif pd.type == FeatureData.TYPE.TREX:
      var d:Dino= scn_dino.instantiate()
      d.type = &'trex'
      d.position = Vector3(pos.x, 0, pos.y)
      d.rotation_degrees.y = posmod(-pd.rot * 90, 360)
      plates.add_child(d)
      _dino_cache[pd.id] = d
  for pd:PlateData in _sim.data.spares:
    var p:Plate = _create_plate(Vector2i.ZERO, pd)
    plates.add_child(p)
    p.visible = false
    assert(not _plates_cache.has(pd.id))
    _plates_cache[pd.id] = p

# --------------------------------
# arrows

var scn_arrow := preload('res://objects/arrow.tscn')

var selected_arrow:Arrow

func add_arrows()->void:
  for pos:Vector2i in _sim.board_state.inputs:
    var arrow:Arrow = scn_arrow.instantiate()
    arrow.position = Vector3(pos.x, 0, pos.y)
    arrow.rotation_degrees.y = -90 * _sim.board_state.inputs[pos]
    arrow.hover_enter.connect(_on_arrow_hover_enter.bind(arrow))
    arrow.hover_exit.connect(_on_arrow_hover_exit.bind(arrow))
    arrow.clicked.connect(_on_arrow_clicked.bind(arrow))
    arrows.add_child(arrow)

func _on_arrow_hover_enter(arrow:Arrow)->void:
  selected_arrow = arrow
  if _tween and _tween.is_running(): return
  var sp:Plate = _plates_cache[_sim.board_state.spares[0].id]
  sp.position = Vector3i(arrow.position.x, 0, arrow.position.z)
  sp.visible = true

func _on_arrow_hover_exit(arrow:Arrow)->void:
  selected_arrow = null
  if _tween and _tween.is_running(): return
  var sp:Plate = _plates_cache[_sim.board_state.spares[0].id]
  sp.visible = false

func _on_arrow_clicked(arrow:Arrow)->void:
  perform_move(Vector2i(arrow.position.x, arrow.position.z), false)

func _on_plate_hover_enter(plate:Plate)->void:
  var pos:Vector2i = Vector2i(plate.position.x, plate.position.z)
  prints(_sim.board_state.cells.get(pos))

func _on_plate_hover_exit(plate:Plate)->void:
  pass

# --------------------------------
# terrain

const SPREAD := 10
const LAVA_MOAT := 1.6

var scn_land := preload('res://objects/land.tscn')
var scn_rock := preload('res://objects/rock.tscn')
var scn_tree := preload('res://objects/tree.tscn')

@export var noise:FastNoiseLite

func build_terrain()->void:
  for z in range(_bb_min.y - SPREAD, _bb_max.y + SPREAD + 1):
    for x in range(_bb_min.x - SPREAD, _bb_max.x + SPREAD + 1):
      var ox:int = _bb_min.x - x if x <  _bb_min.x else (x - _bb_max.x if x > _bb_max.x else 0)
      var oz:int = _bb_min.y - z if z <  _bb_min.y else (z - _bb_max.y if z > _bb_max.y else 0)
      var d = max(ox, oz) + 0.35 * min(ox, oz)
      if d == 0: continue
      var n = (noise.get_noise_2d(x, z) + 1) / 2.0
      var coast = LAVA_MOAT + 0.4 + n * 2.2;
      if d < coast: continue
      var inland = d - coast
      var height = min(1.1, 0.06 + floor(inland * 0.7) * 0.14 + noise.get_noise_2d(x * 10 , z * 10) * 0.18)

      var l:LandTile = scn_land.instantiate()
      l.position = Vector3(x, height - 0.2, z)
      l.type = LandTile.TYPE.STONE if inland < 0.9 else LandTile.TYPE.GRASS
      l.variant = 0 if noise.get_noise_2d(x * 20, z * 20) < 0 else 1

      if l.type == LandTile.TYPE.STONE:
        for i in range(randi() % 3):
          var r:Node3D = scn_rock.instantiate()
          r.rotation = Vector3(randf_range(-PI, PI), randf_range(-PI, PI), randf_range(-PI, PI))
          r.position.x = randf_range(-0.4, 0.4)
          r.position.z = randf_range(-0.4, 0.4)
          r.scale = Vector3(randf_range(0.6, 1), randf_range(0.7, 1), randf_range(0.5, 1))
          l.add_child(r)
      else:
        if randf() > 0.8:
          var r:Node3D = scn_tree.instantiate()
          r.rotation = Vector3(0, randf_range(-PI, PI), 0)
          r.position.x = randf_range(-0.4, 0.4)
          r.position.z = randf_range(-0.4, 0.4)
          var s := randf_range(0.8, 1.0)
          r.scale = Vector3(s, s, s)
          l.add_child(r)

      terrain.add_child(l)
