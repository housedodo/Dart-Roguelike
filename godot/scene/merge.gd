## Joins the meshes that never move, one per material and patch of floor, to cut
## draw calls (src/scene/merge.js). Patches keep each mesh near few lights.
extends RefCounted


## Merge every mesh under `root`, leaving out the subtrees in `moving`.
static func merge(root: Node3D, moving: Array = [], patch := 2.0) -> void:
	var groups := {}
	_collect(root, Transform3D.IDENTITY, moving, patch, groups)
	for key in groups:
		var entries: Array = groups[key]
		if entries.size() < 2:
			continue
		var tool := SurfaceTool.new()
		for entry in entries:
			tool.append_from(entry[0].mesh, 0, entry[1])
		var merged := MeshInstance3D.new()
		merged.mesh = tool.commit()
		merged.material_override = key[0]
		merged.cast_shadow = key[1]
		root.add_child(merged)
		for entry in entries:
			entry[0].get_parent().remove_child(entry[0])
			entry[0].queue_free()


static func _collect(node: Node3D, at: Transform3D, moving: Array, patch: float, groups: Dictionary) -> void:
	for child in node.get_children():
		if not child is Node3D or child in moving or not child.visible:
			continue
		var place: Transform3D = at * child.transform
		if child is MeshInstance3D and child.material_override and child.get_child_count() == 0:
			var key := [child.material_override, child.cast_shadow,
				floori(place.origin.x / patch), floori(place.origin.z / patch)]
			if not groups.has(key):
				groups[key] = []
			groups[key].append([child, place])
		else:
			_collect(child, place, moving, patch, groups)
