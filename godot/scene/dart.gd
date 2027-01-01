## The house dart plus six to buy (src/scene/darts.js). Every dart has its tip at
## the origin and points towards -z. Their powers live in game/upgrades.gd.
extends RefCounted

const Parts := preload("res://scene/parts.gd")
const Loadout := preload("res://game/loadout.gd")


## `owned` are the fitted parts: each colours its piece of the dart, with one
## band for each level on the tip and barrel.
static func create(id: String = "house", owned: Dictionary = {}) -> Node3D:
	var dart := _design(id)
	for slot in ["shaft", "flight"]:
		for part in Loadout.fitted(owned, slot):
			var material := _material(Parts.colour(part), Parts.colour(part).darkened(0.75))
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
			for piece in dart.get_children():
				if piece.get_meta("slot", "") == slot:
					piece.material_override = material
	for part in Loadout.fitted(owned, "tip"):
		for level in owned[part]:
			_along(dart, 0.0034, 0.0034, 0.0045, 7, Parts.colour(part), 0.017 + level * 0.007, Parts.colour(part).darkened(0.6))
	for part in Loadout.fitted(owned, "barrel"):
		for level in owned[part]:
			_along(dart, 0.0064, 0.0064, 0.007, 7, Parts.colour(part), 0.046 + level * 0.012, Parts.colour(part).darkened(0.7))
	return dart


static func _design(id: String) -> Node3D:
	var dart := Node3D.new()
	# _along takes: front radius, back radius, length, sides, colour, centre along z
	match id:
		"corsair":
			_point(dart, Color("aaa79c"))
			_along(dart, 0.0034, 0.0042, 0.05, 6, Color("2b2b30"), 0.057)
			for z in [0.038, 0.057, 0.076]:
				_along(dart, 0.0046, 0.0046, 0.004, 6, Color("d9a53f"), z)
			_shaft(dart, Color("18130e"))
			_flights(dart, [Vector2(0, 0), Vector2(0.024, 0.008), Vector2(0.017, 0.018), Vector2(0.026, 0.028),
				Vector2(0.018, 0.034), Vector2(0.024, 0.05), Vector2(0, 0.034)], Color("26221f"), Color("0c0a08"))
			_gem(dart, 0.0048, Color("e8e0c8"), Vector3(0, 0, 0.125))
		"gull":
			_point(dart)
			_along(dart, 0.0032, 0.0045, 0.052, 5, Color("9a744c"), 0.058)
			_along(dart, 0.0048, 0.0048, 0.006, 5, Color("5a4030"), 0.07)
			_shaft(dart, Color("6a4a30"))
			_flights(dart, [Vector2(0, 0), Vector2(0.012, 0.012), Vector2(0.016, 0.034), Vector2(0.012, 0.056),
				Vector2(0.003, 0.07), Vector2(0, 0.046)], Color("f2efe2"), Color("2a2822"), 3, 0.5)
			_flights(dart, [Vector2(0, 0.044), Vector2(0.011, 0.056), Vector2(0.003, 0.07), Vector2(0, 0.056)],
				Color("5a6470"), Color.BLACK, 3, 0.52)
		"harpoon":
			_along(dart, 0.0003, 0.0022, 0.03, 4, Color("c6ccd0"), 0.015)
			for side in [-1.0, 1.0]:
				var barb := _along(dart, 0.0022, 0.0, 0.018, 4, Color("c6ccd0"), 0.022)
				barb.position.x = side * 0.0042
				barb.rotation = Vector3(PI / 2.0, 0.0, side * 0.4)
			_along(dart, 0.003, 0.003, 0.052, 6, Color("6a737a"), 0.056)
			for i in 7:
				_along(dart, 0.0044, 0.0044, 0.0045, 6, Color("c8a868"), 0.036 + i * 0.007)
			_shaft(dart, Color("4a2d1b"))
			_flights(dart, [Vector2(0, 0), Vector2(0.022, 0.03), Vector2(0.026, 0.056), Vector2(0.01, 0.04),
				Vector2(0, 0.034)], Color("2f6fa8"), Color("081828"))
		"bottle":
			_point(dart)
			var body := _gem(dart, 0.0085, Color(Color("35a060"), 0.86), Vector3(0, 0, 0.058), Color("0c3a1c"))
			body.scale = Vector3(0.75, 0.75, 3.2)
			_along(dart, 0.0038, 0.0038, 0.006, 8, Color("c79a3b"), 0.032)
			_along(dart, 0.0038, 0.0038, 0.006, 8, Color("c79a3b"), 0.084)
			_shaft(dart, Color("1f5a3a"))
			var outline := []
			for i in 9:
				var a := i / 8.0 * PI
				outline.append(Vector2(maxf(0.0, sin(a)) * 0.022, 0.024 - cos(a) * 0.024))
			_flights(dart, outline, Color("7fe0a0"), Color("143a22"))
		"kraken":
			_point(dart, Color("8fb8a8"))
			_along(dart, 0.0028, 0.0052, 0.054, 7, Color("6b3f86"), 0.058)
			for i in 9:
				var a := i * 2.1
				_gem(dart, 0.0018, Color("e0a8c8"), Vector3(cos(a) * 0.0045, sin(a) * 0.0045, 0.036 + i * 0.0055))
			_shaft(dart, Color("3a2250"), 0.0022)
			_flights(dart, [Vector2(0, 0), Vector2(0.012, 0.006), Vector2(0.022, 0.022), Vector2(0.017, 0.04),
				Vector2(0.026, 0.06), Vector2(0.018, 0.066), Vector2(0.009, 0.046), Vector2(0.011, 0.028),
				Vector2(0, 0.026)], Color("2f9c8c"), Color("0a2a26"))
		"captain":
			_point(dart, Color("fff0c0"))
			_along(dart, 0.0036, 0.0048, 0.048, 8, Color("f2c14e"), 0.056, Color("4a3206"))
			_along(dart, 0.0052, 0.0052, 0.005, 8, Color("fff0c0"), 0.036)
			_along(dart, 0.0052, 0.0052, 0.005, 8, Color("fff0c0"), 0.076)
			_gem(dart, 0.0062, Color("d01830"), Vector3(0, 0, 0.056), Color("500010"))
			_shaft(dart, Color("7a5a22"))
			_flights(dart, [Vector2(0, 0), Vector2(0.018, 0.012), Vector2(0.027, 0.052), Vector2(0.018, 0.036),
				Vector2(0.012, 0.054), Vector2(0.006, 0.036), Vector2(0, 0.05)], Color("f2c14e"), Color("4a3206"))
		_:
			_point(dart)
			_along(dart, 0.0035, 0.003, 0.05, 7, Color("c79a3b"), 0.057)
			_along(dart, 0.0042, 0.0042, 0.006, 7, Color("3b2b12"), 0.05)
			_along(dart, 0.0042, 0.0042, 0.006, 7, Color("3b2b12"), 0.064)
			_shaft(dart, Color("18130e"))
			_flights(dart, [Vector2(0, 0), Vector2(0.019, 0.016), Vector2(0.019, 0.042), Vector2(0, 0.032)],
				Color("c93a2c"), Color("2c0a06"))
	return dart


static func _material(colour: Color, glow := Color.BLACK) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.6
	if colour.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow != Color.BLACK:
		material.emission_enabled = true
		material.emission = glow
	return material


static func _add(dart: Node3D, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	dart.add_child(instance)
	return instance


## A cylinder laid along z: `front` radius faces the tip.
static func _along(dart: Node3D, front: float, back: float, length: float, sides: int,
		colour: Color, z: float, glow := Color.BLACK) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.bottom_radius = front
	cylinder.top_radius = back
	cylinder.height = length
	cylinder.radial_segments = sides
	cylinder.rings = 0
	var instance := _add(dart, cylinder, _material(colour, glow), Vector3(0, 0, z))
	instance.rotation.x = PI / 2.0
	return instance


static func _point(dart: Node3D, colour := Color("d9d6cc")) -> void:
	_along(dart, 0.0004, 0.0016, 0.032, 5, colour, 0.016)


static func _shaft(dart: Node3D, colour: Color, radius := 0.0018) -> void:
	_along(dart, radius, radius, 0.042, 5, colour, 0.103).set_meta("slot", "shaft")


static func _gem(dart: Node3D, radius: float, colour: Color, at: Vector3,
		glow := Color.BLACK) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 6
	sphere.rings = 2
	return _add(dart, sphere, _material(colour, glow), at)


## Flat flights. `outline` points are (width, distance from the flight root).
static func _flights(dart: Node3D, outline: Array, colour: Color, glow: Color,
		count := 4, twist := PI / 4.0) -> void:
	var points := PackedVector2Array(outline)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in Geometry2D.triangulate_polygon(points):
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(points[i].x, 0.0, points[i].y))
	var mesh := st.commit()
	var material := _material(colour, glow)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in count:
		var fin := _add(dart, mesh, material, Vector3(0, 0, 0.11))
		fin.set_meta("slot", "flight")
		fin.rotation.z = i * TAU / count + twist
