@tool
extends Node3D

@export_tool_button("Recreate Preview") var btn_recreate_list = _recreate_preview;

@export var libraries:Array[MeshLibrary] = []

@onready var scene_items: Node3D = $scene_items

func _recreate_preview()->void:
  for lib:MeshLibrary in libraries:
    for id:int in lib.get_item_list():
      var icon:Texture2D = EditorInterface.make_mesh_previews([lib.get_item_mesh(id)], 64)[0]
      lib.set_item_preview(id, icon)
