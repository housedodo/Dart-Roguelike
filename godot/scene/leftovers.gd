## What someone left behind: a half-smoked cigarette in an ashtray, its smoke
## still climbing, and a beer drunk halfway down.
extends "res://scene/props.gd"

const PUFFS := 90       # in each wisp
const LIFE := 5.0       # seconds from the ember to gone
const RISE := 0.46      # how high it gets

var _wisps: Array[Dictionary] = []  # {"from": the ember, "puffs", "turn"}


## Lay out an ashtray and a glass on a surface, at (x, z) on it.
func lay(top: float, ashtray: Vector2, glass: Vector2, turn: float) -> void:
	_ashtray(Vector3(ashtray.x, top, ashtray.y), turn)
	_half_beer(Vector3(glass.x, top, glass.y), turn)


func _ashtray(at: Vector3, turn: float) -> void:
	var tray := pivot(at.x, at.y, at.z)
	tray.rotation.y = turn
	var pewter := Color("6e7278")
	cyl(0.058, 0.05, 0.008, 10, pewter, 0.0, 0.004, 0.0, tray)
	ring(0.056, 0.007, pewter, 0.0, 0.017, 0.0, tray)
	# Ash and two stubs from earlier.
	cyl(0.03, 0.034, 0.003, 8, Color("8c8880"), -0.008, 0.009, 0.006, tray)
	for stub in [[Vector3(-0.022, 0.013, 0.014), 0.6], [Vector3(0.004, 0.013, -0.026), 2.4]]:
		var butt := pivot(stub[0].x, stub[0].y, stub[0].z, tray)
		butt.rotation.y = stub[1]
		_roll(butt, -0.009, 0.007, Color("b87838"))
		_roll(butt, 0.0, 0.011, Color("e8e2d2"))
		_roll(butt, 0.007, 0.004, Color("4a4642"))
	# The one still going, resting on the rim with its lit end in the air.
	var smoke := pivot(0.056, 0.028, 0.0, tray)
	smoke.rotation.z = 0.13
	_roll(smoke, 0.032, 0.022, Color("c8843c"))   # filter, outside the tray
	_roll(smoke, 0.0215, 0.002, Color("f2c14e"))
	_roll(smoke, 0.0025, 0.036, Color("f4efe2"))  # what is left of it
	_roll(smoke, -0.019, 0.007, Color("2e2824"))  # charred paper
	var ember := _roll(smoke, -0.0245, 0.004, Color("ff6a1e"))
	ember.material_override = Surfaces.material(Color("ff6a1e"), true)
	_roll(smoke, -0.032, 0.011, Color("b4aea4"))  # ash not yet tapped off
	_wisp(tray.transform * (smoke.transform * Vector3(-0.027, 0.004, 0.0)))


## A short length of cigarette lying along x.
func _roll(parent: Node3D, x: float, length: float, colour: Color) -> MeshInstance3D:
	var piece := cyl(0.0058, 0.0058, length, 7, colour, x, 0.0, 0.0, parent)
	piece.rotation.z = PI / 2.0
	return piece


func _wisp(from: Vector3) -> void:
	var puffs: Array[MeshInstance3D] = []
	for i in PUFFS:
		var mesh := SphereMesh.new()
		mesh.radius = 1.0
		mesh.height = 2.0
		mesh.radial_segments = 6
		mesh.rings = 3
		var puff := MeshInstance3D.new()
		puff.mesh = mesh
		var haze := StandardMaterial3D.new()
		haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		haze.albedo_color = Color(0.86, 0.86, 0.9, 0.0)
		puff.material_override = haze
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(puff)
		puffs.append(puff)
	_wisps.append({"from": from, "puffs": puffs, "turn": _wisps.size() * 2.1})
	animate(0.0)


## A handled pint, half empty, with rings of froth where the head used to be.
func _half_beer(at: Vector3, turn: float) -> void:
	var glass := pivot(at.x, at.y, at.z)
	glass.rotation.y = turn + 0.7
	var rim := Color("d9e8ee")
	cyl(0.036, 0.033, 0.012, 10, Color("a8c0c8"), 0.0, 0.006, 0.0, glass)
	cyl(0.034, 0.033, 0.058, 10, Color("c88a28"), 0.0, 0.041, 0.0, glass)  # the ale
	cyl(0.0345, 0.0345, 0.007, 10, Color("f2ead0"), 0.0, 0.073, 0.0, glass)
	ring(0.0365, 0.0018, Color("f2ead0"), 0.0, 0.104, 0.0, glass)         # lacing
	# The empty half: thin walls you can see through.
	var wall := cyl(0.038, 0.035, 0.14, 10, rim, 0.0, 0.078, 0.0, glass)
	(wall.mesh as CylinderMesh).cap_top = false
	(wall.mesh as CylinderMesh).cap_bottom = false
	var clear := StandardMaterial3D.new()
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.albedo_color = Color(rim, 0.16)
	clear.roughness = 0.1
	wall.material_override = clear
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring(0.0385, 0.0028, rim, 0.0, 0.148, 0.0, glass)
	for a in [0.9, -0.9, 2.3, -2.3]:
		box(0.003, 0.136, 0.003, rim, cos(a) * 0.0375, 0.08, sin(a) * 0.0375, glass)
	ring(0.024, 0.006, rim, 0.052, 0.076, 0.0, glass).rotation.x = PI / 2.0


## `t` is seconds since the room opened.
func animate(t: float) -> void:
	for wisp in _wisps:
		for i in PUFFS:
			var age := fposmod(t / LIFE + float(i) / PUFFS, 1.0)
			var puff: MeshInstance3D = wisp.puffs[i]
			# Straight off the ember, then curling wider as it climbs.
			var curl := age * age * 0.07
			var phase: float = age * 9.0 - t * 1.3 + wisp.turn
			puff.position = wisp.from + Vector3(sin(phase) * curl + age * age * 0.03,
				age * RISE, cos(phase * 0.7) * curl)
			var size := 0.0026 + age * 0.012
			puff.scale = Vector3(size, size * 2.4, size)
			puff.material_override.albedo_color.a = minf(age * 12.0, 1.0) * pow(1.0 - age, 1.4) * 0.13
