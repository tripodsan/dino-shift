extends Resource
class_name LevelList

@export var levels: Array[LevelData] = []

class Info:
  var data:LevelData
  var score:int
  var stars:int
  var unlocked:bool

func index_of(level: LevelData) -> int:
  return levels.find(level)

func next_after(level: LevelData) -> LevelData:
  var i := levels.find(level)
  if i == -1 or i + 1 >= levels.size():
    return null
  return levels[i + 1]

func _calc_stars(score:int, par:int)->int:
  if score == 0: return 0
  if score <= par: return 3
  if score <= ceil(par * 1.5): return 2
  return 1

func get_level_infos(save_file:SaveFile)->Array[Info]:
  var ret:Array[Info] = []
  var was_solved := true
  for d:LevelData in levels:
    var i:Info = Info.new()
    i.data = d
    i.score = save_file.get_level_best(d.level_id)
    i.stars = _calc_stars(i.score, d.par)
    i.unlocked = was_solved
    was_solved = i.stars > 0
    ret.append(i)
  return ret
