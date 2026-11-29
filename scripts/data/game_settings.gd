extends Resource
class_name GameSettings

var quiet:bool = false

@export var show_death_hints:bool = true:
  set(v):
    if show_death_hints != v:
      show_death_hints = v
      if not quiet: emit_changed()

@export var vol_master:float = 0.8:
  set(v):
    if vol_master != v:
      vol_master = v
      if not quiet: emit_changed()

@export var vol_music:float = 0.8:
  set(v):
    if vol_music != v:
      vol_music = v
      if not quiet: emit_changed()

@export var vol_sfx:float = 0.8:
  set(v):
    if vol_sfx != v:
      vol_sfx = v
      if not quiet: emit_changed()

func revert(old:GameSettings)->void:
  quiet = true
  show_death_hints = old.show_death_hints
  vol_master = old.vol_master
  vol_music = old.vol_music
  vol_sfx = old.vol_sfx
  quiet = false
  emit_changed()
