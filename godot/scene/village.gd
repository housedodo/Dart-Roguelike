## The street outside the windows (src/scene/village.js). It is real geometry, so
## the view shifts as you move. Its light is baked into vertex colours once,
## which gives lamp pools and moonlight without adding lights to the tavern.
extends Node3D

const Merge := preload("res://scene/merge.gd")

const STONE := Color("6a6660")
const TIMBER := Color("4a2a18")
const PLANKS := Color("7c4d2b")
const IRON := Color("2e2824")
const PLASTERS := [Color("a8865c"), Color("8a7a66"), Color("9a6a4c"), Color("b09a74"), Color("76705f")]
const ROOFS := [Color("6a2f24"), Color("39414f"), Color("57432c")]

## The night-walker is left out for now, like the people indoors.
const SHOW_PEOPLE := false

var _moon := Vector3(-0.35, 0.8, -0.5).normalized()
var _lamps: Array = []  # [position, reach, strength] used by the bake
var _lit: StandardMaterial3D
var _flat := {}
var _rng := RandomNumberGenerator.new()
var _smoke: Array[Dictionary] = []
var _walker: Node3D
var _legs: Array[Node3D] = []


func _ready() -> void:
	_rng.seed = 501
	_lit = StandardMaterial3D.new()
	_lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lit.vertex_color_use_as_albedo = true
	_lit.cull_mode = BaseMaterial3D.CULL_DISABLED
	# The lamps must all be known before anything is baked.
	for at in [Vector2(-3.4, 7.9), Vector2(0.2, 9.2), Vector2(4.9, 7.6), Vector2(4.6, 2.1)]:
		_lamps.append([Vector3(at.x, 2.0, at.y), 3.6, 1.7])
	# Light spilling from the houses and from the tavern's own windows.
	for at in [Vector2(-6, 9.6), Vector2(-1.8, 9.6), Vector2(2.6, 9.6), Vector2(6.2, 1.5), Vector2(6.2, 5.6)]:
		_lamps.append([Vector3(at.x, 1.1, at.y), 2.2, 0.8])
	_lamps.append([Vector3(-2.2, 1.7, 6.3), 2.0, 0.7])
	_lamps.append([Vector3(3.3, 1.7, 5.1), 2.0, 0.7])

	_sky()
	_cobbles()
	_houses()
	_furniture()
	if SHOW_PEOPLE:
		_night_walker()
	var moving: Array = _smoke.map(func(s): return s.puff)
	if _walker:
		moving.append(_walker)
	# No lamps reach out here, so one patch will do.
	Merge.merge(self, moving, 100.0)


# ---------- Building blocks ----------

## Unshaded, in one plain colour: skies, lit panes and lamp glass.
func _glowing(mesh: Mesh, colour: Color, at: Vector3, parent: Node3D = null) -> MeshInstance3D:
	if not _flat.has(colour):
		var made := StandardMaterial3D.new()
		made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		made.albedo_color = colour
		made.cull_mode = BaseMaterial3D.CULL_DISABLED
		_flat[colour] = made
	return _place(mesh, _flat[colour], at, parent)


func _place(mesh: Mesh, material: Material, at: Vector3, parent: Node3D) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position = at
	(parent if parent else self).add_child(instance)
	return instance


## A mesh that takes baked light. Set its position and turn before baking.
func _baked(source: Mesh, colour: Color, at: Vector3, parent: Node3D = null,
		turn := Vector3.ZERO) -> MeshInstance3D:
	var instance := _place(null, _lit, at, parent)
	instance.rotation = turn
	var place := instance.global_transform
	var arrays := source.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colours := PackedColorArray()
	colours.resize(points.size())
	for i in points.size():
		var p := place * points[i]
		var n := (place.basis * normals[i]).normalized()
		var moon := 0.1 + maxf(0.0, n.dot(_moon)) * 0.2
		var warm := 0.0
		for lamp in _lamps:
			var to: Vector3 = lamp[0] - p
			var distance := to.length()
			if distance >= lamp[1]:
				continue
			var facing := 0.35 + 0.65 * maxf(0.0, n.dot(to / maxf(distance, 0.001)))
			warm += lamp[2] * facing * pow(1.0 - distance / lamp[1], 2.0)
		colours[i] = Color(
			minf(1.0, colour.r * (moon * 0.75 + warm)),
			minf(1.0, colour.g * (moon * 0.9 + warm * 0.66)),
			minf(1.0, colour.b * (moon * 1.5 + warm * 0.34)))
	arrays[Mesh.ARRAY_COLOR] = colours
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	instance.mesh = mesh
	return instance


## Boxes are cut into small faces so baked light can vary across them.
func _box(w: float, h: float, d: float, colour: Color, x: float, y: float, z: float,
		parent: Node3D = null, turn := Vector3.ZERO) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = Vector3(w, h, d)
	box.subdivide_width = clampi(roundi(w / 0.3), 1, 24) - 1
	box.subdivide_height = clampi(roundi(h / 0.3), 1, 24) - 1
	box.subdivide_depth = clampi(roundi(d / 0.3), 1, 24) - 1
	return _baked(box, colour, Vector3(x, y, z), parent, turn)


func _cylinder(top: float, bottom: float, h: float, sides: int) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = h
	mesh.radial_segments = sides
	mesh.rings = 2
	return mesh


func _cyl(top: float, bottom: float, h: float, sides: int, colour: Color, x: float, y: float, z: float,
		parent: Node3D = null, turn := Vector3.ZERO) -> MeshInstance3D:
	return _baked(_cylinder(top, bottom, h, sides), colour, Vector3(x, y, z), parent, turn)


func _quad(w: float, h: float) -> QuadMesh:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(w, h)
	return mesh


# ---------- The scene ----------

func _sky() -> void:
	var image := Image.create(512, 256, false, Image.FORMAT_RGB8)
	var top := Color("0c1028")
	var middle := Color("1e2750")
	var low := Color("4a3f62")
	for y in 256:
		var k := minf(1.0, y / 140.0)
		var shade := top.lerp(middle, k / 0.7) if k < 0.7 else middle.lerp(low, (k - 0.7) / 0.3)
		image.fill_rect(Rect2i(0, y, 512, 1), shade)
	for i in 260:
		var star := Color("fff4d8") if _rng.randf() < 0.15 else Color("8890b8")
		image.set_pixel(_rng.randi_range(0, 511), _rng.randi_range(0, 114), star)
	for cloud in [[40, 80, 90], [200, 100, 120], [360, 70, 70], [420, 108, 80]]:
		image.fill_rect(Rect2i(cloud[0], cloud[1], cloud[2], 3), Color("3a3a5e"))
		image.fill_rect(Rect2i(cloud[0] + 14, cloud[1] - 2, cloud[2] / 2, 2), Color("3a3a5e"))
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var dome := SphereMesh.new()
	dome.radius = 21.0
	dome.height = 42.0
	dome.radial_segments = 24
	dome.rings = 12
	_place(dome, material, Vector3(0, 0, 3), null)
	for at in [Vector3(-9, 7.5, 19), Vector3(17, 6.5, 12)]:  # a moon for each window side
		var moon := SphereMesh.new()
		moon.radius = 0.7
		moon.height = 1.4
		moon.radial_segments = 10
		moon.rings = 5
		_glowing(moon, Color("f0e8c8"), at)


func _cobbles() -> void:
	# One quad per stone, over a dark bed.
	var plane := PlaneMesh.new()
	plane.size = Vector2(24, 21)
	plane.subdivide_width = 60
	plane.subdivide_depth = 52
	_baked(plane, Color("25221f"), Vector3(2, -0.1, 7.5))
	var stone := PlaneMesh.new()
	stone.size = Vector2(0.2, 0.16)
	# Only the street the windows look out on needs stones.
	for row in 40:
		for column in 70:
			var v := _rng.randf_range(0.27, 0.45)
			_baked(stone, Color(v, v * 0.93, v * 0.83),
				Vector3(-7.0 + column * 0.22 + (row % 2) * 0.11, -0.095, 6.3 + row * 0.1 * 1.0))
	for row in 60:
		for column in 14:
			var v := _rng.randf_range(0.27, 0.45)
			_baked(stone, Color(v, v * 0.93, v * 0.83),
				Vector3(3.3 + column * 0.22 + (row % 2) * 0.11, -0.095, -2.0 + row * 0.18))


func _houses() -> void:
	# width, height, plaster, roof, which windows are lit
	var back := [[2.6, 2.5, 0, 0, [1, 0, 1]], [2.1, 3.0, 2, 1, [0, 1, 1]], [2.9, 2.35, 3, 2, [1, 1, 0]],
		[2.2, 2.8, 1, 0, [0, 1, 0]], [2.7, 2.45, 4, 1, [1, 0, 1]], [2.4, 2.7, 0, 2, [1, 1, 0]], [2.5, 2.4, 2, 0, [0, 1]]]
	var side := [[2.4, 2.7, 3, 1, [1, 0, 1]], [2.6, 2.4, 2, 0, [0, 1, 1]], [2.2, 3.0, 0, 2, [1, 1, 0]],
		[2.5, 2.5, 1, 1, [1, 0, 0]], [2.3, 2.6, 4, 0, [0, 1]]]
	var along := 0.0
	for spec in back:  # across the street behind the tavern
		_house(-9.5 + along + spec[0] / 2.0, 10.6, PI, spec)
		along += spec[0] + 0.12
	along = 0.0
	for spec in side:  # and along the side
		_house(7.4, -3.6 + along + spec[0] / 2.0, -PI / 2.0, spec)
		along += spec[0] + 0.12


## Built facing +z, then turned to face the tavern.
func _house(x: float, z: float, turn: float, spec: Array) -> void:
	var w: float = spec[0]
	var h: float = spec[1]
	var lights: Array = spec[4]
	var house := Node3D.new()
	house.position = Vector3(x, 0, z)
	house.rotation.y = turn
	add_child(house)
	var depth := 1.4
	var front := depth / 2.0
	_box(w, h, depth, PLASTERS[spec[2]], 0, h / 2.0, 0, house)
	_box(w + 0.06, 0.28, depth + 0.06, STONE, 0, 0.14, 0, house)
	for px in [-w / 2.0 + 0.05, w / 2.0 - 0.05]:
		_box(0.1, h, 0.08, TIMBER, px, h / 2.0, front, house)
	for py in [1.35, h - 0.06]:
		_box(w, 0.1, 0.08, TIMBER, 0, py, front, house)
	for brace in [[-w / 4.0, 0.7], [w / 4.0, -0.7]]:  # crooked braces
		_box(0.07, h - 1.4, 0.05, TIMBER, brace[0], (h + 1.35) / 2.0, front, house, Vector3(0, 0, brace[1] * 0.6))
	var door := -w / 2.0 + 0.45
	_box(0.5, 1.05, 0.06, PLANKS, door, 0.52, front + 0.01, house)
	_box(0.62, 0.09, 0.12, TIMBER, door, 1.1, front + 0.03, house)

	var panes: Array[Vector2] = []
	var px := door + 0.85
	while px < w / 2.0 - 0.2:
		panes.append(Vector2(px, 0.82))
		px += 0.75
	px = -w / 2.0 + 0.5
	while px < w / 2.0 - 0.2:
		panes.append(Vector2(px, 1.92))
		px += 0.8
	for i in panes.size():
		var on: bool = lights[i % lights.size()] == 1
		var at := panes[i]
		_glowing(_quad(0.34, 0.38), Color("ffc468") if on else Color("141c30"), Vector3(at.x, at.y, front + 0.05), house)
		for bar in [[0.42, 0.05, 0, 0.21], [0.46, 0.06, 0, -0.22], [0.05, 0.42, -0.19, 0], [0.05, 0.42, 0.19, 0],
				[0.025, 0.4, 0, 0], [0.36, 0.025, 0, 0]]:
			_box(bar[0], bar[1], 0.05, TIMBER, at.x + bar[2], at.y + bar[3], front + 0.07, house)

	# Gabled roof: a triangular prism running along the street.
	var roof := PrismMesh.new()
	roof.size = Vector3(depth + 0.36, 0.75, w + 0.14)
	roof.subdivide_depth = 6
	_baked(roof, ROOFS[spec[3]], Vector3(0, h + 0.375, 0), house, Vector3(0, PI / 2.0, 0))
	var chimney := w / 4.0
	_box(0.24, 0.65, 0.24, STONE, chimney, h + 0.6, -0.15, house)
	for i in 3:
		var puff := SphereMesh.new()
		puff.radius = 0.11
		puff.height = 0.22
		puff.radial_segments = 6
		puff.rings = 3
		var smoke := StandardMaterial3D.new()
		smoke.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smoke.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smoke.albedo_color = Color("6a6a80")
		_smoke.append({"puff": _place(puff, smoke, Vector3.ZERO, house), "material": smoke,
			"at": Vector3(chimney, h + 1.0, -0.15), "offset": i / 3.0 + _rng.randf() * 0.2})


func _furniture() -> void:
	for at in [Vector2(-3.4, 7.9), Vector2(0.2, 9.2), Vector2(4.9, 7.6), Vector2(4.6, 2.1)]:  # lamp posts
		_cyl(0.05, 0.07, 0.16, 6, STONE, at.x, 0.08, at.y)
		_cyl(0.025, 0.035, 1.9, 6, IRON, at.x, 1.0, at.y)
		_glowing(_cylinder(0.1, 0.07, 0.2, 6), Color("ffc45a"), Vector3(at.x, 2.03, at.y))
		_cyl(0.01, 0.14, 0.1, 6, IRON, at.x, 2.18, at.y)

	for at in [Vector2(-3.9, 8.5), Vector2(-3.5, 8.9), Vector2(5.9, 4.4)]:  # barrels
		_cyl(0.2, 0.17, 0.26, 10, PLANKS, at.x, 0.4, at.y)
		_cyl(0.17, 0.2, 0.26, 10, PLANKS, at.x, 0.14, at.y)
		for y in [0.07, 0.27, 0.47]:
			_cyl(0.207, 0.207, 0.03, 10, IRON, at.x, y, at.y)
	_box(0.4, 0.4, 0.4, PLANKS, 5.8, 0.2, 3.8, null, Vector3(0, 0.4, 0))
	_box(0.3, 0.3, 0.3, PLANKS, 5.8, 0.55, 3.8, null, Vector3(0, -0.2, 0))

	# Hand cart.
	_box(1.0, 0.24, 0.55, PLANKS, -1.5, 0.45, 8.1)
	for z in [7.78, 8.42]:
		var wheel := TorusMesh.new()
		wheel.inner_radius = 0.205
		wheel.outer_radius = 0.275
		wheel.rings = 10
		wheel.ring_segments = 4
		_baked(wheel, TIMBER, Vector3(-1.6, 0.26, z), null, Vector3(PI / 2.0, 0, 0))
		_box(0.44, 0.04, 0.03, TIMBER, -1.6, 0.26, z)
		_box(0.04, 0.44, 0.03, TIMBER, -1.6, 0.26, z)
		_box(0.7, 0.05, 0.05, TIMBER, -0.8, 0.5, z, null, Vector3(0, 0, 0.18))

	# Well.
	_cyl(0.45, 0.48, 0.5, 10, STONE, 5.2, 0.25, 6.4)
	_glowing(_cylinder(0.36, 0.36, 0.01, 10), Color("0a1420"), Vector3(5.2, 0.505, 6.4))
	for dx in [-0.4, 0.4]:
		_box(0.07, 1.1, 0.07, TIMBER, 5.2 + dx, 0.9, 6.4)
	_cyl(0.0, 0.66, 0.38, 4, ROOFS[0], 5.2, 1.6, 6.4, null, Vector3(0, PI / 4.0, 0))


## Paces the street with a lantern.
func _night_walker() -> void:
	_walker = Node3D.new()
	add_child(_walker)
	for dz in [-0.07, 0.07]:
		var leg := BoxMesh.new()
		leg.size = Vector3(0.09, 0.42, 0.09)
		_legs.append(_glowing(leg, Color("1c1a2a"), Vector3(0, 0.22, dz), _walker))
	_glowing(_cylinder(0.1, 0.22, 0.65, 7), Color("2c2a40"), Vector3(0, 0.72, 0), _walker)
	var head := SphereMesh.new()
	head.radius = 0.11
	head.height = 0.22
	head.radial_segments = 8
	head.rings = 4
	_glowing(head, Color("a8724c"), Vector3(0, 1.16, 0), _walker)
	_glowing(_cylinder(0.0, 0.2, 0.16, 7), Color("1a1420"), Vector3(0, 1.29, 0), _walker)
	var lantern := BoxMesh.new()
	lantern.size = Vector3(0.08, 0.11, 0.08)
	_glowing(lantern, Color("ffd070"), Vector3(0, 0.6, 0.26), _walker)


func animate(t: float) -> void:
	for smoke in _smoke:
		var k := fmod(t * 0.16 + smoke.offset, 1.0)
		smoke.puff.position = smoke.at + Vector3(k * 0.4, k * 1.1, 0)
		smoke.puff.scale = Vector3.ONE * (0.5 + k * 1.4)
		smoke.material.albedo_color.a = 0.5 * (1.0 - k)
	if not _walker:
		return
	# Back and forth along the back street, turning at each end.
	var span := 9.0
	var s := fmod(t * 0.45, span * 2.0)
	var forward := s < span
	_walker.position = Vector3((s if forward else span * 2.0 - s) - 5.5, absf(sin(t * 5.0)) * 0.025 - 0.08, 8.7)
	_walker.rotation.y = PI / 2.0 if forward else -PI / 2.0
	for i in _legs.size():
		_legs[i].rotation.z = sin(t * 5.0 + i * PI) * 0.35
