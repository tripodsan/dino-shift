extends Node3D
class_name Level

@onready var board: Board = $plates
@onready var terrain: Node3D = $terrain
@onready var arrows: Node3D = $arrows

var _sim:LevelSim

var grid_select:GridSelect = GridSelect.new()

signal level_completed()

signal level_failed(event:BoardState.Event)

signal spare_changed(p:Plate)

signal arrow_hover_enter(arrow:Arrow)
signal arrow_hover_exit(arrow:Arrow)

var current_spare_pos:Vector2i = Vector2i.MIN
var pending_spare_pos:Vector2i = Vector2i.MIN

func _ready() -> void:
  board.dino_clicked.connect(_on_dino_clicked)

func init(sim:LevelSim) -> void:
  _sim = sim
  board.load_level(_sim.data)
  grid_select = GridSelect.new()
  add_arrows()
  build_terrain()
  _update_move_indicators()
  _notify_spare_change.call_deferred()
  #tutorial_check.call_deferred()

#func tutorial_check():
  #if _sim.data.level_id == '01-path-finding-101':
    #for f:Feature in board.get_features():
      #if f is Dino:
        #f.welcome_animation()

func clear()->void:
  Global.clear_children(terrain)
  Global.clear_children(arrows)
  board.reset()

func reset()->void:
  if _tween:
    _tween.kill()
    _tween = null
  _sim.reset()
  board.reset()
  board.load_level(_sim.data)
  _update_move_indicators()
  _notify_spare_change()

const MOVE_SPEED := 0.25

var _tween:Tween = null

func _on_dino_clicked(_id:int)->void:
  perform_move(Vector2i.ZERO, true)

func perform_move(pos:Vector2i, skip_plates:bool)->void:
  # wait until tween finished
  if _tween: return
  var step:LevelSim.Step = _sim.simulate(pos, skip_plates)
  if not step: return
  _hide_move_indicators()
  if not skip_plates:
    SoundController.play_sfx(&'plate_slide')
  _tween = create_tween().set_ease(Tween.EASE_IN_OUT)
  _tween.finished.connect(_on_move_anim_finished, CONNECT_ONE_SHOT)
  _apply_plate_changes(step)
  _apply_pawn_steps(step)
  _apply_environment(step)
  if not _tween.has_tweeners():
    _tween.kill()
    _on_move_anim_finished()

func can_undo()->bool:
  return _sim.can_undo()

func undo()->void:
  board.reset_from_state(_sim.undo())
  _update_move_indicators()
  _notify_spare_change()

# hack to freeze the level during the rewind animation
func freeze()->void:
  if _tween:
    _tween.kill()
    _tween = null
  board.freeze()

func _apply_plate_changes(step:LevelSim.Step)->void:
  var changes:Array[BoardState.Change] = step.plate_moves
  if not changes.is_empty():
    _move_plates(_tween, changes, step)

func _move_plates(tween:Tween, changes:Array[BoardState.Change], step:LevelSim.Step):
  for c:BoardState.Change in changes:
    if c.type == BoardState.ChangeType.MOVE:
      var p:Plate = board.get_plate(c.cell.id)
      p.set_cracked(false)
      tween.parallel().tween_property(p, 'position', Vector3(c.pos.x, 0, c.pos.y), MOVE_SPEED)
      if _sim.get_geyser(c.pos):
        tween.parallel().tween_callback(func (): p.set_cracked(true)).set_delay(MOVE_SPEED)
      if c.rider:
        #if c.rider.dead:
          #var d:Dino = board.get_feature(c.rider.id)
          #_tween.tween_subtween(_create_dino_death_tween(d))
        if c.rider_hop:
          _tween_add_rider_hop(tween, c.rider)
        else:
          var d:Dino = board.get_feature(c.rider.id)
          tween.parallel().tween_property(d, 'position', Vector3(c.pos.x, 0, c.pos.y), MOVE_SPEED)
    elif c.type == BoardState.ChangeType.DELETE:
      var p:Plate = board.get_plate(c.cell.id)
      p.set_cracked(false)
      tween.parallel().tween_subtween(_create_plate_sink_tween(p, c.pos))
      if c.rider:
        if c.rider_hop > 0:
          _tween_add_rider_hop(tween, c.rider)
        elif c.rider_hop < 0:
          _tween_add_rider_bounce(tween, c.rider, c.dir)
        else:
          _tween_add_rider_sink(tween, c.rider, c.pos)

    elif c.type == BoardState.ChangeType.SUBDUCT:
      var p:Plate = board.get_plate(c.cell.id)
      p.set_cracked(false)
      tween.parallel().tween_subtween(_create_plate_sink_tween(p, c.pos))
      # make subduction plate move a little
      var sp:Plate = _get_plate_at_pos(c.pos, step.state)
      if sp:
        var sd:Dino = _get_dino_at_pos(c.pos, step.prev_state)
        tween.parallel().tween_method(_animate_subduction_plate.bind(sp, sd), 0.0, 1.0, MOVE_SPEED).set_trans(Tween.TRANS_LINEAR)
      if c.rider:
        _tween_add_rider_hop(tween, c.rider)

    elif c.type == BoardState.ChangeType.ADD:
      # ensure spare plate is visible and at the correct location
      var p:Plate = board.get_plate(c.cell.id)
      var sp:Vector2i = c.pos - Global.DIRS[c.dir]
      p.position = Vector3i(sp.x, 0, sp.y)
      p.visible = true
      p.plate_preview = false
      tween.parallel().tween_property(p, 'position', Vector3(c.pos.x, 0, c.pos.y), MOVE_SPEED)
      if _sim.get_geyser(c.pos):
        tween.parallel().tween_callback(func (): p.set_cracked(true)).set_delay(MOVE_SPEED)


    elif c.type == BoardState.ChangeType.CREATE:
      var p:Plate = board.create_plate_node(c.pos, c.cell.data)
      board.add_child(p)
      board.add_plate(p.id, p)
      var s := p.scale
      p.scale *= 0.9
      tween.parallel().tween_property(p, 'scale', s, MOVE_SPEED)

    elif c.type == BoardState.ChangeType.ERASE:
      tween.tween_callback(board.delete_plate.bind(c.cell.id))

func _tween_add_rider_hop(tween:Tween, p:BoardState.Pawn)->void:
  tween.parallel().tween_subtween(_create_hop_tween(board.get_feature(p.id)))

func _tween_add_rider_bounce(tween:Tween, p:BoardState.Pawn, dir:int)->void:
  var d:Dino = board.get_feature(p.id)
  var b:Tween = _create_bounce_tween(d, dir)
  b.tween_property(d, 'position', Vector3(0, -2, 0), MOVE_SPEED * 3).as_relative()
  b.parallel().tween_property(d, 'rotation_degrees:y', 3*360, MOVE_SPEED * 3).as_relative()
  tween.parallel().tween_subtween(b)

func _tween_add_rider_sink(tween:Tween, p:BoardState.Pawn, pos:Vector2i)->void:
  var d:Dino = board.get_feature(p.id)
  var t:Tween = create_tween()
  SoundController.tween_sfx(t, &'fail_lava')
  t.tween_property(d, 'position', Vector3(pos.x, 0, pos.y), MOVE_SPEED)
  t.tween_property(d, 'position', Vector3(pos.x, -2, pos.y), MOVE_SPEED * 3)
  t.parallel().tween_property(d, 'rotation_degrees:y', 3*360, MOVE_SPEED * 3).as_relative()
  tween.parallel().tween_subtween(t)

func _animate_subduction_plate(value:float, p:Plate, d:Dino)->void:
  p.position.y = sin(PI * value) * 0.05
  if d:
    d.position.y = sin(PI * value) * 0.05

func _create_plate_sink_tween(p:Node3D, pos:Vector2i)->Tween:
  var t:Tween = create_tween()
  var s:=p.scale
  t.tween_property(p, 'position', Vector3(pos.x, -0.1, pos.y), MOVE_SPEED)
  t.parallel().tween_property(p, 'scale', s * 0.9, MOVE_SPEED)
  t.tween_property(p, 'position', Vector3(pos.x, -0.8, pos.y), MOVE_SPEED)
  t.tween_property(p, 'scale', s, 0.0)
  return t


func _create_hop_tween(p:Dino) -> Tween:
  var y0 := position.y
  var tw := create_tween()
  var t_up := MOVE_SPEED / 2.0
  var t_down := MOVE_SPEED / 2.0
  var height := 0.6
  # anticipation
  tw.tween_property(p.visual, "scale", Vector3(1.15, 0.75, 1.15), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
  # rise: decelerate, stretch
  tw.tween_property(p, "position:y", y0 + height, t_up).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
  tw.parallel().tween_property(p.visual, "scale", Vector3(0.9, 1.15, 0.9), t_up * 0.6)
  # fall: accelerate, back to normal
  tw.tween_property(p, "position:y", y0, t_down).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
  tw.parallel().tween_property(p.visual, "scale", Vector3.ONE, t_down)
  # landing squash and settle
  tw.tween_property(p.visual, "scale", Vector3(1.1, 0.85, 1.1), 0.04)
  tw.tween_property(p.visual, "scale", Vector3.ONE, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
  return tw

func _create_bounce_tween(p:Dino, dir:int) -> Tween:
  var y0 := position.y
  var tw := create_tween()
  var t_up := MOVE_SPEED / 2.0
  var t_down := MOVE_SPEED / 2.0
  var height := 0.6
  # anticipation
  tw.tween_property(p.visual, "scale", Vector3(1.15, 0.75, 1.15), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
  # rise: decelerate, stretch
  tw.tween_property(p, "position:y", y0 + height, t_up).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
  tw.parallel().tween_property(p, "scale", Vector3(0.9, 1.15, 0.9), t_up * 0.6)
  # fall: accelerate, back to normal
  tw.tween_property(p, "position:y", y0, t_down).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
  prints(dir)
  if dir % 2 == 0:
    tw.parallel().tween_property(p, "position:x", 1 - dir, t_down).as_relative().set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_IN)
  else:
    tw.parallel().tween_property(p, "position:z", 2 - dir, t_down).as_relative().set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_IN)

  tw.parallel().tween_property(p.visual, "scale", Vector3.ONE, t_down)
  return tw

func _apply_pawn_steps(step:LevelSim.Step)->void:
  var steps:Array[BoardState.Change] = step.pawn_moves
  if steps.is_empty(): return

  for ps:BoardState.Change in steps:
    var d:Dino = board.get_feature(ps.rider.id)
    if ps.type == BoardState.ChangeType.FAIL:
      _tween.tween_subtween(_create_dino_death_tween(d))
    elif ps.type == BoardState.ChangeType.MOVE:
      d.set_rot_animated(ps.dir, _tween)
      SoundController.tween_sfx(_tween, &'dino_step')
      _tween.tween_property(d, 'position', Vector3(ps.pos.x, 0, ps.pos.y), MOVE_SPEED)

func _get_plate_at_pos(pos:Vector2i, board_state:BoardState)->Plate:
  var cell:BoardState.PathCell = board_state.cells.get(pos)
  return board.get_plate(cell.id) if cell else null

func _get_dino_at_pos(pos:Vector2i, board_state:BoardState)->Dino:
  var cell:BoardState.Pawn = board_state.pawns.get(pos)
  return board.get_feature(cell.id) if cell else null

func _on_move_anim_finished():
  _tween = null
  if _sim.board_state.final_event == BoardState.Event.WIN:
    level_completed.emit()
    return
  elif _sim.board_state.final_event:
    level_failed.emit(_sim.board_state.final_event)
  var selected:GridSelect.GSItem = grid_select.get_selected()
  pending_spare_pos = selected.pos if selected else Vector2i.MIN
  _update_spare_plate(true)
  _notify_spare_change()

func rotate_spare(dir:int)->void:
  if _tween and _tween.is_running():
    # wait until tween finished
    return
  var s:BoardState.PathCell = _sim.rotate_spare(dir)
  var p:Plate = board.get_plate(s.id)
  _tween = p.set_rot_animated(s.data.rot)
  SoundController.play_sfx(&'ui_rot_left' if dir < 0 else &'ui_rot_right')
  if _tween:
    _tween.finished.connect(_on_move_anim_finished, CONNECT_ONE_SHOT)
    _update_move_indicators()
    _notify_spare_change()

func _hide_move_indicators()->void:
  for d:Feature in board.get_features():
    if d is Dino:
      d.set_indicator(Vector2i.ZERO, -1)
      d.set_hint_skull(false)

func _update_move_indicators()->void:
  _hide_move_indicators()
  var skull_enabled = GameController.settings.show_death_hints
  var step = _sim.compute_next_step(current_spare_pos, current_spare_pos == Vector2i.MIN)
  for ps:BoardState.Change in step.pawn_moves:
    var d:Dino = board.get_feature(ps.rider.id)
    if ps.type == BoardState.ChangeType.MOVE:
      d.set_indicator(ps.pos, ps.dir)
    elif ps.type == BoardState.ChangeType.FAIL and skull_enabled:
      d.set_hint_skull(true)
  for ps:BoardState.Change in step.plate_moves:
    if ps.type == BoardState.ChangeType.FAIL and skull_enabled:
      var d:Dino = board.get_feature(ps.rider.id)
      d.set_hint_skull(true)
  for ps:BoardState.Change in step.env_moves:
    if ps.type == BoardState.ChangeType.FAIL and skull_enabled:
      var d:Dino = board.get_feature(ps.rider.id)
      d.set_hint_skull(true)

func _create_dino_death_tween(d:Dino)->Tween:
  var t:Tween = create_tween()
  if _sim.board_state.final_event == BoardState.Event.FAIL_TREX or _sim.board_state.final_event == BoardState.Event.FAIL_RAPTOR:
    SoundController.tween_sfx(t, &'fail_trex')
  elif _sim.board_state.final_event == BoardState.Event.FAIL_LAVA_PLATE:
    SoundController.tween_sfx(t, &'fail_lava_plate')

  t.parallel().tween_property(d, 'rotation_degrees:y', 3*360, MOVE_SPEED * 3).as_relative()
  t.parallel().tween_property(d, 'scale', Vector3(0.4, 0.4, 0.4), MOVE_SPEED * 3)
  t.parallel().tween_callback(func (): d.hide()).set_delay(MOVE_SPEED * 3)
  return t

func _apply_environment(step:LevelSim.Step)->void:
  var env_tween:Tween = null
  for c:BoardState.Change in step.env_moves:
    if c.type != BoardState.ChangeType.TICK and c.type != BoardState.ChangeType.ERUPT: continue
    if not env_tween:
      env_tween = create_tween()
    var f:BoardState.Feat = c.feat
    match f.type:
      ItemData.TYPE.GEYSER, ItemData.TYPE.VOLCANO:
        var g:Feature = board.get_feature(f.id)
        if c.type == BoardState.ChangeType.ERUPT:
          env_tween.parallel().tween_callback(func (): g.turns_left = 0)
          if f.type == ItemData.TYPE.VOLCANO:
            var move_tween:Tween = create_tween()
            _move_plates(move_tween, step.env_moves, step)
            env_tween.parallel().tween_subtween(move_tween).set_delay(0.5)
          if c.rider:
            var d:Dino = board.get_feature(c.rider.id)
            env_tween.parallel().tween_subtween(_create_dino_death_tween(d)).set_delay(0.2)
            if step.state.final_event:
              env_tween.tween_interval(0.2)
          if not step.state.final_event:
            env_tween.parallel().tween_callback(func (): g.turns_left = g.turns_total).set_delay(1.25)
        else:
          env_tween.parallel().tween_callback(func (): g.turns_left = f.turns_left)
      ItemData.TYPE.METEOR:
        var g:Meteor = board.get_feature(f.id)
        if c.type == BoardState.ChangeType.ERUPT:
          g.target_plate = board._plates_cache.get(c.cell.id)
          env_tween.parallel().tween_callback(func (): g.turns_left = 0)
          env_tween.tween_await(g.impact_finished)
          if c.rider:
            var d:Dino = board.get_feature(c.rider.id)
            g.target_pawn = d
        else:
          env_tween.parallel().tween_callback(func (): g.turns_left = f.turns_left)

  if env_tween:
    _tween.tween_subtween(env_tween)


# --------------------------------
# arrows / spares

var scn_arrow := preload('res://objects/arrow.tscn')

func add_arrows()->void:
  for pos:Vector2i in _sim.board_state.inputs:
    var d:int = _sim.board_state.inputs[pos]
    var f:BoardState.Feat = _sim.board_state.features.get(pos + Global.DIRS[d])
    if f and f.type == ItemData.TYPE.VOLCANO: continue
    var arrow:Arrow = scn_arrow.instantiate()
    arrow.dir = _sim.board_state.inputs[pos]
    arrow.position = Vector3(pos.x, 0, pos.y)
    arrow.rotation_degrees.y = -90 * _sim.board_state.inputs[pos]
    arrow.hover_enter.connect(arrow_hover_enter.emit.bind(arrow))
    arrow.hover_exit.connect(arrow_hover_exit.emit.bind(arrow))
    arrows.add_child(arrow)
    grid_select.add_item(pos, arrow)

func select_arrow(arrow:Arrow)->void:
  grid_select.select_obj(arrow)
  pending_spare_pos = grid_select.get_selected().pos
  _update_spare_plate()

func deselect_arrow(_arrow:Arrow)->void:
  grid_select.deselect()
  pending_spare_pos = Vector2i.MIN
  _update_spare_plate()

func _update_spare_plate(force_update:bool = false)->void:
  if _tween and _tween.is_running():
    # when animation is running, don't change the plate
    return
  if not force_update and pending_spare_pos == current_spare_pos:
    return
  var sp:Plate = board.get_plate(_sim.get_spare_id())
  current_spare_pos = pending_spare_pos
  if current_spare_pos == Vector2i.MIN:
    sp.visible = false
  else:
    sp.position = Vector3(current_spare_pos.x, 0, current_spare_pos.y)
    sp.visible = true
    sp.plate_preview = true
    SoundController.play_sfx(&'ui_move_plate')
  _update_move_indicators()

func submit_spare()->void:
  var selected:GridSelect.GSItem = grid_select.get_selected()
  if selected:
    perform_move(selected.pos, false)

func move_spare(dir:int)->void:
  if _tween and _tween.is_running(): return
  var selected:GridSelect.GSItem = grid_select.get_selected()
  if not selected:
    selected = grid_select.select_first()
  else:
    selected = grid_select.select_neighbour(selected, dir)
  if selected:
    pending_spare_pos = selected.pos
    _update_spare_plate()

func _notify_spare_change()->void:
  var sp:Plate = board.get_plate(_sim.get_spare_id())
  spare_changed.emit(sp)

# --------------------------------
# terrain

const SPREAD := 10
const LAVA_MOAT := 1.6

var scn_land := preload('res://objects/land.tscn')
var scn_rock := preload('res://objects/rock.tscn')
var scn_tree := preload('res://objects/tree.tscn')

@export var noise:FastNoiseLite

func build_terrain()->void:
  var _bb_min:Vector2i = board._bb_min
  var _bb_max:Vector2i = board._bb_max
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
