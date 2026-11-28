extends Item
class_name Feature

var editor_mode:bool = false

func freeze(enabled:bool)->void:
  process_mode = Node.PROCESS_MODE_DISABLED if enabled else Node.PROCESS_MODE_ALWAYS
