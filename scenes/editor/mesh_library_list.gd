extends ItemList
class_name MeshLibraryList

@export var libraries:Array[MeshLibrary] = []

var item_titles = {
  'plate_0000': 'Plane',
  'plate_0001': 'Stub',
  'plate_0011': 'Corner',
  'plate_0111': 'Junction',
  'plate_1111': 'Cross',
  'plate_0101': 'Straight',

  'rock_0000': 'Plane*',
  'rock_0001': 'Stub*',
  'rock_0011': 'Corner*',
  'rock_0111': 'Junction*',
  'rock_1111': 'Cross*',
  'rock_0101': 'Straight*',

  'dino': 'Start',
  'trex': 'T-Rex',
  'raptor': 'Raptor',
  'exit': 'Exit',
  'geyser': 'Geyser',
  'volcano': 'Volcano',
  'meteor': 'Meteor'
}

var metadata:Array[ItemData] = []

func _ready() -> void:
  _init_items()

func _init_items()->void:
  clear()
  metadata.clear()
  for lib:MeshLibrary in libraries:
    for id:int in lib.get_item_list():
      var icon:Texture2D = lib.get_item_preview(id)
      var item_name = lib.get_item_name(id)
      var idx:int = add_item(item_titles[item_name], icon)
      assert(idx == metadata.size())
      var meta:ItemData = ItemData.new()
      meta.type = ItemData.TYPE[item_name.to_upper()]
      metadata.append(meta)
