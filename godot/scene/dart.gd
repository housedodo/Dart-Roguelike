## A dart put together from a tip, a barrel and a flight (src/scene/darts.js).
## Every dart has its tip at the origin and points towards -z. What the parts do
## lives in game/upgrades.gd.
extends RefCounted

const Parts := preload("res://scene/parts.gd")
const Loadout := preload("res://game/loadout.gd")


## `build` maps a slot to a bought part. `owned` are the prize fittings: each
## colours its piece of the dart, with one band for each level on the tip and barrel.
static func create(build: Dictionary = {}, owned: Dictionary = {}) -> Node3D:
	var dart := _design(build)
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


static func _design(build: Dictionary) -> Node3D:
	var dart := Node3D.new()
	_tip(dart, build.get("tip", "plainTip"))
	_barrel(dart, build.get("barrel", "plainBarrel"))
	_flight(dart, build.get("flight", "plainFlight"))
	return dart


# _along takes: front radius, back radius, length, sides, colour, centre along z

## Barrels: front and back radius, colour, band colour, number of bands.
const BARRELS := {
	"plainBarrel": [0.0035, 0.003, "c79a3b", "3b2b12", 2],
	"captain": [0.0036, 0.0048, "f2c14e", "fff0c0", 2],
	"tungsten": [0.0046, 0.0046, "5c616b", "2a2c31", 5],
	"knurled": [0.0038, 0.0038, "a9aeb6", "4a4e55", 7],
	"cork": [0.0052, 0.0046, "c08a54", "6e4524", 1],
	"lead": [0.0058, 0.0058, "3f4652", "222630", 1],
	"bamboo": [0.0036, 0.0036, "c9b458", "5e7a2a", 3],
	"silver": [0.0033, 0.0033, "dde3ea", "8c96a4", 4],
	"anchor": [0.0028, 0.006, "2f4460", "c6ccd0", 2],
}
## Flights: the outline, its colour and its glow.
const FLIGHTS := {
	"plainFlight": ["square", "c93a2c", "2c0a06"],
	"peacock": ["round", "1f8f8a", "07302e"],
	"raven": ["swept", "2a2638", "0a0814"],
	"phoenix": ["flame", "ff7a22", "5a1e00"],
	"swallow": ["forked", "2b4fa0", "081438"],
	"albatross": ["long", "e8ecf2", "30343a"],
	"parrot": ["round", "4fbf3a", "123a0a"],
	"owl": ["broad", "a0703c", "2c1a08"],
}
## Half a flight: (width, distance from its root).
const OUTLINES := {
	"square": [[0, 0], [0.019, 0.016], [0.019, 0.042], [0, 0.032]],
	"round": [[0, 0], [0.015, 0.006], [0.023, 0.022], [0.021, 0.038], [0.01, 0.048], [0, 0.036]],
	"swept": [[0, 0], [0.01, 0.018], [0.026, 0.062], [0.012, 0.046], [0, 0.03]],
	"flame": [[0, 0], [0.017, 0.012], [0.012, 0.026], [0.025, 0.036], [0.014, 0.044], [0.021, 0.064], [0.006, 0.048], [0, 0.034]],
	"forked": [[0, 0], [0.015, 0.018], [0.022, 0.066], [0.008, 0.04], [0, 0.03]],
	"long": [[0, 0], [0.012, 0.01], [0.012, 0.062], [0, 0.07]],
	"broad": [[0, 0], [0.027, 0.014], [0.027, 0.034], [0.012, 0.04], [0, 0.034]],
}


static func _tip(dart: Node3D, id: String) -> void:
	match id:
		"harpoon":
			_along(dart, 0.0003, 0.0022, 0.03, 4, Color("c6ccd0"), 0.015)
			for side in [-1.0, 1.0]:
				var barb := _along(dart, 0.0022, 0.0, 0.018, 4, Color("c6ccd0"), 0.022)
				barb.position.x = side * 0.0042
				barb.rotation = Vector3(PI / 2.0, 0.0, side * 0.4)
		"corsair":
			_point(dart, Color("aaa79c"))
			# A gold hook curling back from the point.
			var hook := _along(dart, 0.0, 0.0022, 0.02, 5, Color("f2c14e"), 0.018, Color("4a3206"))
			hook.position.y = 0.006
			hook.rotation.x = PI / 2.0 - 0.6
			_along(dart, 0.0046, 0.0046, 0.005, 6, Color("d9a53f"), 0.03)
		"needle":
			_along(dart, 0.0002, 0.0008, 0.044, 5, Color("eef2f6"), 0.01)
			_gem(dart, 0.0024, Color("c9d2da"), Vector3(0, 0, 0.03))
		"lodestone":
			_point(dart, Color("6a6e76"))
			_along(dart, 0.0036, 0.0036, 0.006, 8, Color("c23526"), 0.022)
			_along(dart, 0.0036, 0.0036, 0.006, 8, Color("2f6fa8"), 0.029)
		"bullhorn":
			_point(dart, Color("e8d6ab"))
			for side in [-1.0, 1.0]:
				var horn := _along(dart, 0.0, 0.002, 0.016, 5, Color("f5ecd6"), 0.022)
				horn.position.y = side * 0.005
				horn.rotation.x = PI / 2.0 + side * 0.55
		"broadhead":
			var blade := _along(dart, 0.0003, 0.0075, 0.026, 4, Color("c6ccd0"), 0.016)
			blade.scale = Vector3(1.0, 1.0, 0.25)
		"chisel":
			var edge := _along(dart, 0.004, 0.0018, 0.028, 4, Color("9aa0a8"), 0.017)
			edge.scale = Vector3(1.0, 1.0, 0.3)
			_along(dart, 0.0036, 0.0036, 0.007, 6, Color("6e4524"), 0.03)
		"diamond":
			_point(dart)
			_gem(dart, 0.0048, Color("9fe8ff"), Vector3(0, 0, 0.024), Color("1a5a78"))
		"nail":
			_along(dart, 0.0003, 0.0018, 0.03, 4, Color("8a5a36"), 0.015)
			_along(dart, 0.0048, 0.0048, 0.003, 8, Color("a06a3e"), 0.031)
		_:
			_point(dart)


static func _barrel(dart: Node3D, id: String) -> void:
	if id == "bottle":
		var body := _gem(dart, 0.0085, Color(Color("35a060"), 0.86), Vector3(0, 0, 0.058), Color("0c3a1c"))
		body.scale = Vector3(0.75, 0.75, 3.2)
		_along(dart, 0.0038, 0.0038, 0.006, 8, Color("c79a3b"), 0.032)
		_along(dart, 0.0038, 0.0038, 0.006, 8, Color("c79a3b"), 0.084)
		return
	var look: Array = BARRELS[id]
	var glow := Color("4a3206") if id == "captain" else Color.BLACK
	_along(dart, look[0], look[1], 0.05, 8, Color(look[2]), 0.057, glow)
	var wide := maxf(look[0], look[1]) + 0.0006
	for i in look[4]:
		_along(dart, wide, wide, 0.004, 8, Color(look[3]), 0.057 + (i - (look[4] - 1) / 2.0) * 0.007)
	if id == "captain":
		_gem(dart, 0.0062, Color("d01830"), Vector3(0, 0, 0.056), Color("500010"))


## The flight brings its own shaft.
static func _flight(dart: Node3D, id: String) -> void:
	match id:
		"gull":
			_shaft(dart, Color("6a4a30"))
			_flights(dart, [Vector2(0, 0), Vector2(0.012, 0.012), Vector2(0.016, 0.034), Vector2(0.012, 0.056),
				Vector2(0.003, 0.07), Vector2(0, 0.046)], Color("f2efe2"), Color("2a2822"), 3, 0.5)
			_flights(dart, [Vector2(0, 0.044), Vector2(0.011, 0.056), Vector2(0.003, 0.07), Vector2(0, 0.056)],
				Color("5a6470"), Color.BLACK, 3, 0.52)
		"kraken":
			_shaft(dart, Color("3a2250"), 0.0022)
			_flights(dart, [Vector2(0, 0), Vector2(0.012, 0.006), Vector2(0.022, 0.022), Vector2(0.017, 0.04),
				Vector2(0.026, 0.06), Vector2(0.018, 0.066), Vector2(0.009, 0.046), Vector2(0.011, 0.028),
				Vector2(0, 0.026)], Color("2f9c8c"), Color("0a2a26"))
		_:
			var look: Array = FLIGHTS[id]
			_shaft(dart, Color("18130e"))
			var outline: Array = OUTLINES[look[0]].map(func(p): return Vector2(p[0], p[1]))
			_flights(dart, outline, Color(look[1]), Color(look[2]))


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
