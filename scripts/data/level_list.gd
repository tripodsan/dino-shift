extends Resource
class_name LevelList

@export var levels: Array[LevelData] = []

func index_of(level: LevelData) -> int:
  return levels.find(level)

func next_after(level: LevelData) -> LevelData:
  var i := levels.find(level)
  if i == -1 or i + 1 >= levels.size():
    return null
  return levels[i + 1]
