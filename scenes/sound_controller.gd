extends Node

@onready var bg_player: AudioStreamPlayer = $bg_player
@onready var intro_player: AudioStreamPlayer = $intro_player
@onready var sfx_players: Node = $sfx_players
@onready var clips: Node = $clips

const CTL_SFX_GROUP = &'sfx_default' # todo: maybe have different sound themes later

var sfx_clips:Dictionary[StringName, SoundClip] = {}

var sfx_playing:Dictionary[StringName, bool] = {}

var sfx_looped:Dictionary[StringName, AudioStreamPlayer] = {}

var current_clip:String

var bus_idx_bgm:int
var bus_idx_sfx:int
var bus_idx_amb:int

func _ready() -> void:
  GameController.state_changed.connect(_on_game_state_changed)
  GameController.settings.changed.connect(_on_game_settings_changed)
  bus_idx_bgm = AudioServer.get_bus_index(&'bgm')
  bus_idx_sfx = AudioServer.get_bus_index(&'sfx')
  bus_idx_amb = AudioServer.get_bus_index(&'ambient')
  get_tree().node_added.connect(_on_node_added)
  get_viewport().gui_focus_changed.connect(_on_focus_changed)
  for n:SoundClip in clips.get_children():
    sfx_clips[n.name] = n
  process_mode = Node.PROCESS_MODE_ALWAYS
  _on_game_settings_changed()

# -----------------------------------------
# UI Sounds

var _last_focus: Control

func _on_node_added(node: Node)->void:
  if not node is BaseButton: return
  if not node.is_in_group(CTL_SFX_GROUP): return
  var button := node as BaseButton
  if not button.pressed.is_connected(_on_btn_pressed):
    button.pressed.connect(_on_btn_pressed)
    button.mouse_entered.connect(_on_btn_hover.bind(button))
    #button.focus_entered.connect(_on_btn_hover.bind(button))  # for keyboard/gamepad navigation

func _on_btn_pressed()->void:
  play_sfx(&'ui_btn_click')

func _on_focus_changed(control: Control) -> void:
  var previous := _last_focus
  _last_focus = control
  # Focus didn't come from a visible control: the menu just opened, so stay silent
  if not is_instance_valid(previous) or not previous.is_visible_in_tree():
    return
  # A mouse click also moves focus, and the click sound already covers that
  if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
    return
  if control is BaseButton and not control.disabled and control.is_in_group(CTL_SFX_GROUP):
    play_sfx(&'ui_btn_focus')

func _on_btn_hover(button: BaseButton) -> void:
  if not button.disabled:
    play_sfx(&'ui_btn_focus')


# -----------------------------------------
# BGM

func _on_game_state_changed(state:GameController.STATE)->void:
  match state:
    GameController.STATE.TITLE, \
    GameController.STATE.LEVEL_SELECT, \
    GameController.STATE.LEVEL_EDITOR:
      bgm_quiet(false)
      play_title()
    GameController.STATE.PLAY:
      bgm_quiet(false)
      play_level()
    GameController.STATE.LEVEL_SUCCESS:
      bgm_quiet(true)
      play_sfx(&'level_win')
    GameController.STATE.LEVEL_FAILED, \
    GameController.STATE.PAUSED:
      bgm_quiet(true)
  #
    #if !bg_player.playing || current_clip == "title":
      #bg_player.volume_db = 0
      #bg_player.play()
      #current_clip = "level_%d" % level.nr
      #bg_player.get_stream_playback().switch_to_clip_by_name(current_clip)
  #elif level.state == Level.State.FINISHED:
    #play_title()
  #elif level.state == Level.State.DESTROYED:
    #play_title()

func play_bgm_track(track:StringName)->void:
  if current_clip != track:
    current_clip = track
    bg_player.play()
    bg_player.get_stream_playback().switch_to_clip_by_name(current_clip)

func play_level():
  play_bgm_track(&'level_0')

func play_title():
  play_bgm_track(&'title')

func bgm_quiet(enabled:bool)->void:
  AudioServer.set_bus_effect_enabled(bus_idx_bgm, 0, enabled)

func tween_sfx(tween:Tween, clip_name:StringName)->void:
  tween.tween_callback(play_sfx.bind(clip_name))

func _get_free_player()->AudioStreamPlayer:
  for p:AudioStreamPlayer in sfx_players.get_children():
    if !p.playing:
      return p
  var player:AudioStreamPlayer = AudioStreamPlayer.new()
  player.bus = &'sfx'
  sfx_players.add_child(player)
  return  player

func _on_stream_finished(clip_name:StringName)->void:
  sfx_playing.erase(clip_name)

func play_sfx(clip_name:StringName, toggle:bool = false, volume_db:float = 0.0)->void:
  #prints('play', clip_name)
  var clip:SoundClip = sfx_clips[clip_name]
  var player:AudioStreamPlayer = _get_free_player()
  if clip.exclusive:
    if sfx_playing.has(clip_name):
      return
    sfx_playing[clip_name] = true
    player.finished.connect(_on_stream_finished.bind(clip_name), CONNECT_ONE_SHOT)

  player.stream = clip.stream
  player.volume_db = volume_db if clip.volume_adjust == 0.0 else clip.volume_adjust
  player.play()
  if toggle:
    sfx_looped[clip_name] = player

func stop_sfx(clip_name:StringName)->void:
  var player:AudioStreamPlayer = sfx_looped.get(clip_name)
  if player:
    player.stop()
    sfx_looped.erase(clip_name)

func _on_game_paused()->void:
  Global.change_volume(bg_player, -20)

func _on_game_resumed()->void:
  Global.change_volume(bg_player, 0)

func play_intro():
  intro_player.volume_db = -80
  intro_player.play()
  Global.change_volume(intro_player, 0, 1.0)

func stop_intro():
  Global.change_volume(intro_player, -80, 3.0, true)

func play_tape_sound(ramp_in_time, hold_time, ramp_out_time) -> void:
  var low_pass := AudioServer.get_bus_effect(bus_idx_bgm, 1) as AudioEffectLowPassFilter
  AudioServer.set_bus_effect_enabled(bus_idx_bgm, 1, true)
  var shift := AudioServer.get_bus_effect(bus_idx_bgm, 2) as AudioEffectPitchShift
  AudioServer.set_bus_effect_enabled(bus_idx_bgm, 2, true)
  var tween := create_tween().set_parallel()
  tween.tween_property(shift, 'pitch_scale', 2.5, ramp_in_time)
  tween.tween_property(low_pass, 'cutoff_hz', 1800.0, ramp_in_time)
  tween.chain().tween_interval(hold_time)
  tween.chain().tween_property(shift, 'pitch_scale', 1.0, ramp_out_time)
  tween.parallel().tween_property(low_pass, 'cutoff_hz', 20000.0, ramp_out_time)
  tween.tween_callback(func (): AudioServer.set_bus_effect_enabled(bus_idx_bgm, 1, false))
  tween.tween_callback(func (): AudioServer.set_bus_effect_enabled(bus_idx_bgm, 2, false))
  play_sfx(&'rewind')

# ---------------------------------
# settings
func _on_game_settings_changed()->void:
  AudioServer.set_bus_volume_linear(0, GameController.settings.vol_master)
  AudioServer.set_bus_volume_linear(bus_idx_bgm, GameController.settings.vol_music)
  AudioServer.set_bus_volume_linear(bus_idx_sfx, GameController.settings.vol_sfx)
