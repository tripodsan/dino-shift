@tool
extends ItemList
class_name MeshLibraryList

@export var libraries:Array[MeshLibrary] = []

@export_tool_button("Recreate List") var btn_recreate_list = _init_items;

var plate_titles = {
  '0000': 'Plane',
  '0001': 'Stub',
  '0011': 'Corner',
  '0111': 'Junction',
  '1111': 'Cross',
  '0101': 'Straight',
}

@export var metadata:Array[EditorItemMeta] = []

func _init_items()->void:
  clear()
  metadata.clear()
  for lib:MeshLibrary in libraries:
    for id:int in lib.get_item_list():
      var icon:Texture2D = EditorInterface.make_mesh_previews([lib.get_item_mesh(id)], 64)[0]
      #var icon:Texture2D = lib.get_item_preview(id)
      var item_name = lib.get_item_name(id)
      var segs = item_name.split('_', false)
      var mask = segs[0].bin_to_int()
      var title = plate_titles.get(segs[0])
      var fixed = segs.size() > 1 and segs[1] == 'rock'
      if fixed:
        title += '*'
      var idx:int = add_item(title, icon)
      assert(idx == metadata.size())
      metadata.append(EditorItemMeta.new(mask, fixed))
