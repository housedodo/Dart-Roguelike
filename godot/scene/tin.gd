## The worn tin on the stall's counter: four compartments, one for each part of
## the dart, holding what is fitted.
extends Node3D

const Parts := preload("res://scene/parts.gd")
const Loadout := preload("res://game/loadout.gd")

var _held: Node3D


func _ready() -> void:
	var tin := Color("6f7a72")
	_box(self, Vector3(0.2, 0.012, 0.42), Vector3(0, 0.006, 0), Color("3f4a44"))
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.012, 0.04, 0.42), Vector3(side * 0.1, 0.026, 0), tin)
		_box(self, Vector3(0.2, 0.04, 0.012), Vector3(0, 0.026, side * 0.21), tin)
	for z in [-0.105, 0.0, 0.105]:
		_box(self, Vector3(0.19, 0.026, 0.006), Vector3(0, 0.02, z), tin)
	# The lid, leaning open behind, rusty at the corner.
	var lid := _box(self, Vector3(0.012, 0.18, 0.42), Vector3(0.14, 0.09, 0), tin)
	lid.rotation.z = -0.35
	_box(self, Vector3(0.014, 0.05, 0.07), Vector3(0.155, 0.13, -0.17), Color("8a4a24"))
	_held = Node3D.new()
	add_child(_held)


func set_parts(owned: Dictionary) -> void:
	for child in _held.get_children():
		_held.remove_child(child)
		child.queue_free()
	var slots := ["tip", "barrel", "shaft", "flight"]
	var sizes := [Vector3(0.015, 0.015, 0.06), Vector3(0.028, 0.028, 0.065),
		Vector3(0.012, 0.012, 0.08), Vector3(0.032, 0.006, 0.06)]
	for i in slots.size():
		for id in Loadout.fitted(owned, slots[i]):
			# One piece for each level.
			for level in owned[id]:
				_box(_held, sizes[i], Vector3(-0.045 + level * 0.04, 0.026, -0.1575 + i * 0.105), Parts.colour(id))


func _box(parent: Node3D, size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.6
	material.emission_enabled = true
	material.emission = colour * 0.12
	var instance := MeshInstance3D.new()
	instance.mesh = box
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
	return instance
