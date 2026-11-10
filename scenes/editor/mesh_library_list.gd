@tool
extends ItemList
class_name MeshLibraryList

@export var libraries:Array[MeshLibrary] = []

@export_tool_button("Recreate List") var btn_recreate_list = _init_items;

func _init_items()->void:
  clear()
  for lib:MeshLibrary in libraries:
    for id:int in lib.get_item_list():
      var icon:Texture2D = EditorInterface.make_mesh_previews([lib.get_item_mesh(id)], 64)[0]
      #var icon:Texture2D = lib.get_item_preview(id)
      var item_name = lib.get_item_name(id)
      add_item(item_name, icon)
