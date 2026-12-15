
@tool
extends EditorScenePostImport

func _post_import(scene: Node) -> Object:
	fix_colors(scene)
	return scene

func fix_colors(node: Node) -> void:
	if node is MeshInstance3D and node.mesh != null:
		for i in range(node.mesh.get_surface_count()):
			var arrays = node.mesh.surface_get_arrays(i)
			var colors = arrays[Mesh.ARRAY_COLOR]

			if colors != null and not colors.is_empty():
				var mat = node.get_active_material(i)

				if mat is BaseMaterial3D:
					var fixed = mat.duplicate()
					fixed.vertex_color_use_as_albedo = true
					fixed.vertex_color_is_srgb = false
					node.set_surface_override_material(i, fixed)

	for child in node.get_children():
		fix_colors(child)
