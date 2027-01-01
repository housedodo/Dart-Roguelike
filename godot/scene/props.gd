## Shared helpers for building the room out of simple shapes. Every helper takes
## an optional parent, for parts that move together.
extends Node3D

const Surfaces := preload("res://scene/surfaces.gd")


func material(colour: Color, glows := false) -> StandardMaterial3D:
	return Surfaces.material(colour, glows)


func part(mesh: Mesh, colour: Color, at: Vector3, parent: Node3D = null, glows := false) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material(colour, glows)
	if glows:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position = at
	(parent if parent else self).add_child(instance)
	return instance


func box(w: float, h: float, d: float, colour: Color, x: float, y: float, z: float,
		parent: Node3D = null, glows := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(w, h, d)
	var piece := part(mesh, colour, Vector3(x, y, z), parent, glows)
	if not glows and Surfaces.runs_across(w, h, d):
		piece.material_override = Surfaces.material(colour, false, true)
	return piece


func cyl(top: float, bottom: float, height: float, sides: int, colour: Color,
		x: float, y: float, z: float, parent: Node3D = null, glows := false) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 0
	return part(mesh, colour, Vector3(x, y, z), parent, glows)


func ball(r: float, colour: Color, x: float, y: float, z: float, parent: Node3D = null) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 8
	mesh.rings = 3
	return part(mesh, colour, Vector3(x, y, z), parent)


## A tapered rod from `a` to `b`.
func limb(a: Vector3, b: Vector3, r1: float, r2: float, colour: Color, parent: Node3D = null) -> MeshInstance3D:
	var rod := cyl(r2, r1, a.distance_to(b), 6, colour, 0.0, 0.0, 0.0, parent)
	rod.position = (a + b) / 2.0
	rod.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	return rod


## A ring lying flat; rotate it to stand it up.
func ring(radius: float, thickness: float, colour: Color, x: float, y: float, z: float,
		parent: Node3D = null) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thickness
	mesh.outer_radius = radius + thickness
	mesh.rings = 12
	mesh.ring_segments = 4
	return part(mesh, colour, Vector3(x, y, z), parent)


## An empty node for parts that move together.
func pivot(x: float, y: float, z: float, parent: Node3D = null) -> Node3D:
	var node := Node3D.new()
	node.position = Vector3(x, y, z)
	(parent if parent else self).add_child(node)
	return node


## Painted lettering, facing +z before `turn`.
func lettering(text: String, height: float, colour: Color, x: float, y: float, z: float,
		turn := 0.0, parent: Node3D = null) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.outline_size = 7  # thicker strokes survive the pixel pass
	label.outline_modulate = colour
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD  # solid, so the pixel pass sees it
	label.modulate = colour
	label.position = Vector3(x, y, z)
	label.rotation.y = turn
	(parent if parent else self).add_child(label)
	return label
