extends ItemList
class_name MeshLibraryList

@export var libraries:Array[MeshLibrary] = []

var plate_titles = {
  '0000': 'Plane',
  '0001': 'Stub',
  '0011': 'Corner',
  '0111': 'Junction',
  '1111': 'Cross',
  '0101': 'Straight',
}

var feature_titles = {
  'spawn': 'Start',
  'trex': 'T-Rex',
  'goal': 'Exit'
}

@export var metadata:Array[EditorItemMeta] = []

func _ready() -> void:
  _init_items()

func _init_items()->void:
  clear()
  metadata.clear()
  for lib:MeshLibrary in libraries:
    for id:int in lib.get_item_list():
      var icon:Texture2D = lib.get_item_preview(id)
      var item_name = lib.get_item_name(id)
      if feature_titles.has(item_name):
        var idx:int = add_item(feature_titles[item_name], icon)
        assert(idx == metadata.size())
        var meta:EditorItemMeta = EditorItemMeta.new()
        meta.feature = FeatureData.TYPE[item_name.to_upper()]
        metadata.append(meta)
        continue

      var segs = item_name.split('_', false)
      var mask = segs[0].bin_to_int()
      var title = plate_titles.get(segs[0])
      var fixed = segs.size() > 1 and segs[1] == 'rock'
      if fixed:
        title += '*'
      var idx:int = add_item(title, icon)
      assert(idx == metadata.size())
      var meta:EditorItemMeta = EditorItemMeta.new()
      meta.path_mask = mask
      meta.fixed = fixed
      metadata.append(meta)
