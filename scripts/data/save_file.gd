extends Resource
class_name SaveFile

const PATH = 'user://save.json'

@export var levels:Dictionary[String, int] = {}

static func load()->SaveFile:
  var sf:SaveFile = SaveFile.new()
  if FileAccess.file_exists(PATH):
    var data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
    for id:String in data.levels:
      sf.levels[id] = int(data.levels[id])
  return sf

func save()->void:
  var file = FileAccess.open(PATH, FileAccess.WRITE)
  file.store_string(JSON.stringify({ 'levels': levels }))

func clear()->void:
  levels.clear()
  save()

func is_empty()->bool:
  return levels.is_empty()

func set_level_best(level_id:String, best:int)->int:
  var lb:int = levels.get(level_id, 0)
  if lb == 0 or best < lb:
    lb = best
    levels[level_id] = lb
    save()
  return lb

func get_level_best(level_id:String)->int:
  return levels.get(level_id, 0)
