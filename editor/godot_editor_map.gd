@tool
extends GridMap
class_name GodotEditorMap

@export var plate_mesh: Mesh
@export var plate_material: ShaderMaterial
@export_file_path("*.res") var out_path := "res://editor/tiles_meshlib.res"
@export_tool_button("Build library") var build_action = build

const PIECES := [   # name, base mask (N=1, E=2, S=4, W=8)
  ["end", 1], ["straight", 5], ["corner", 3], ["tee", 7], ["cross", 15], ["blank", 0],
]

func build() -> void:
  var lib := MeshLibrary.new()
  var id := 0
  for rock in [false, true]:
    for p in PIECES:
      var mat: ShaderMaterial = plate_material.duplicate()
      mat.set_shader_parameter("mask", p[1])
      mat.set_shader_parameter("stone", 1.0 if rock else 0.0)
      var mesh: Mesh = plate_mesh.duplicate()
      for s in mesh.get_surface_count():
        mesh.surface_set_material(s, mat)
      lib.create_item(id)
      lib.set_item_name(id, p[0] + ("_rock" if rock else ""))
      lib.set_item_mesh(id, mesh)
      id += 1
  # start, pass, nest and volcano: add their own meshes the same way
  var previews := EditorInterface.make_mesh_previews(
    range(id).map(func(i): return lib.get_item_mesh(i)), 64)
  for i in id:
    lib.set_item_preview(i, previews[i])
  var error = ResourceSaver.save(lib, out_path)
  if error != OK:
    printerr("Saving %s failed: %s" % [out_path, error_string(error)])
  else:
    EditorInterface.get_resource_filesystem().update_file(out_path)
    print("Built %d pieces" % id)
