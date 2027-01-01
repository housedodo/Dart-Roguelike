## What sits around the board (src/scene/room.js): the brass picture lamp and its
## beam, two lanterns, the shelf with its mug, bottles, spare darts and candle,
## a small barrel each side and dust turning in the lamplight.
extends "res://scene/props.gd"

const Merge := preload("res://scene/merge.gd")

const H := 1.73  # bull height
const BRASS := Color("a87a2c")
const IRON := Color("241a10")
const SHELF := Color("6e4025")
const BRACKET := Color("5a331d")
const BARREL := Color("7c4d2b")
const HOOP := Color("2e2a26")

var _lanterns: Array[Dictionary] = []
var _candle := {}
var _motes: Node3D
var _moving: Array = []


func _ready() -> void:
	_lamp()
	for x in [-0.495, 0.495]:
		_lantern(x, H + 0.235)
	_shelf()
	for at in [Vector2(-0.56, H - 0.47), Vector2(0.64, H - 0.45)]:
		_small_barrel(at.x, at.y)
	# Soft bounce from below so the shelf and barrels do not vanish.
	for x in [-0.5, 0.5]:
		_lamplight(Vector3(x, H - 0.28, 0.28), 0.06, 0.9)
	_dust()
	Merge.merge(self, _moving)


func _lamplight(at: Vector3, energy: float, reach: float, parent: Node3D = null) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_energy = energy
	light.omni_range = reach
	light.light_color = Color("ff9a3c")
	(parent if parent else self).add_child(light)
	_moving.append(light)
	return light


## A soft round halo that always faces the player.
func _glow(size: float, strength: float, x: float, y: float, z: float, parent: Node3D = null) -> MeshInstance3D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gradient.colors = PackedColorArray([Color(1.0, 0.75, 0.35, strength),
		Color(1.0, 0.63, 0.24, strength * 0.35), Color(1.0, 0.55, 0.16, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	var made := StandardMaterial3D.new()
	made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	made.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	made.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	made.billboard_keep_scale = true
	made.albedo_texture = texture
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var halo := part(quad, Color.WHITE, Vector3(x, y, z), parent, true)
	halo.material_override = made
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_moving.append(halo)
	return halo


## The brass lamp above the board, with a faint beam under it.
func _lamp() -> void:
	var lamp := pivot(0.0, H + 0.33, 0.07)
	cyl(0.018, 0.085, 0.062, 9, BRASS, 0.0, 0.031, 0.0, lamp)
	cyl(0.02, 0.024, 0.026, 8, BRASS, 0.0, 0.072, 0.0, lamp)
	box(0.012, 0.075, 0.012, BRASS, 0.0, 0.115, -0.03, lamp)
	box(0.012, 0.012, 0.09, BRASS, 0.0, 0.148, -0.07, lamp)
	cyl(0.034, 0.034, 0.014, 8, BRASS, 0.0, 0.15, -0.115, lamp).rotation.x = PI / 2.0
	ball(0.022, Color("fff1c0"), 0.0, 0.002, 0.0, lamp).material_override = material(Color("fff1c0"), true)
	# The lamp must not shade its own light.
	for piece in lamp.get_children():
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow(0.2, 0.8, 0.0, 0.0, 0.01, lamp)

	var cone := CylinderMesh.new()
	cone.top_radius = 0.06
	cone.bottom_radius = 0.27
	cone.height = 0.42
	cone.radial_segments = 24
	cone.rings = 0
	cone.cap_top = false
	cone.cap_bottom = false
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
void fragment() {
	float height = 1.0 - clamp(UV.y * 2.0, 0.0, 1.0);
	ALBEDO = vec3(1.0, 0.72, 0.36);
	ALPHA = 0.11 * height * height * abs(normalize(NORMAL).z);
}
"""
	var light := ShaderMaterial.new()
	light.shader = shader
	var beam := part(cone, Color.WHITE, Vector3(0.0, H + 0.115, 0.07), null, true)
	beam.material_override = light
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_moving.append(beam)


## A hanging lantern with a faceted glass body.
func _lantern(x: float, y: float) -> void:
	var lantern := pivot(x, y, 0.03)
	# Hung from the rail, so no chain crosses the pub's name.
	box(0.009, 0.11, 0.009, IRON, 0.0, 0.14, 0.0, lantern)
	box(0.012, 0.012, 0.11, IRON, 0.0, 0.195, -0.05, lantern)
	cyl(0.012, 0.048, 0.036, 6, IRON, 0.0, 0.075, 0.0, lantern)
	cyl(0.044, 0.03, 0.065, 6, Color("ffb845"), 0.0, 0.026, 0.0, lantern, true)
	cyl(0.03, 0.018, 0.04, 6, Color("ffa030"), 0.0, -0.027, 0.0, lantern, true)
	ball(0.018, Color("fff3c4"), 0.0, 0.012, 0.036, lantern).material_override = material(Color("fff3c4"), true)
	cyl(0.028, 0.022, 0.018, 6, IRON, 0.0, -0.056, 0.0, lantern)
	for piece in lantern.get_children():
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # the light sits inside
	_lanterns.append({
		"glow": _glow(0.36, 0.7, 0.0, 0.0, 0.04, lantern),
		"light": _lamplight(Vector3(0.0, 0.0, 0.09), 0.16, 1.6, lantern),
	})


func _shelf() -> void:
	var y := H - 0.338  # low enough to clear an enlarged board
	box(0.94, 0.026, 0.15, SHELF, 0.12, y, 0.005)
	box(0.94, 0.02, 0.012, SHELF, 0.12, y - 0.02, 0.07)
	for x in [-0.24, 0.48]:
		box(0.03, 0.08, 0.07, SHELF, x, y - 0.05, -0.03)
	var top := y + 0.013

	# A mug with a head on it.
	var mug := pivot(-0.255, top, 0.02)
	mug.scale = Vector3.ONE * 0.88
	cyl(0.036, 0.04, 0.085, 10, Color("9a5a2c"), 0.0, 0.043, 0.0, mug)
	for h in [0.016, 0.07]:
		cyl(0.0405, 0.0405, 0.009, 10, Color("4a4038"), 0.0, h, 0.0, mug)
	ring(0.025, 0.007, Color("6a4127"), -0.037, 0.043, 0.0, mug).rotation.x = PI / 2.0
	for foam in [[-0.016, 0.09, 0.022], [0.012, 0.094, 0.024], [0.002, 0.103, 0.018], [0.03, 0.07, 0.012]]:
		ball(foam[2], Color("f5ecd2"), foam[0], foam[1], 0.008, mug)

	# Spare darts on a cloth.
	var spares := pivot(-0.1, top, 0.025)
	box(0.13, 0.004, 0.085, Color("d8c394"), 0.0, 0.002, 0.012, spares).rotation.y = 0.3
	for spec in [Vector2(-0.008, 0.25), Vector2(0.022, 0.4)]:
		var dart := pivot(0.0, 0.012, spec.x, spares)
		dart.rotation.y = spec.y
		for piece in [[0.006, 0.006, 0.05, 0.0, Color("c79a3b")], [0.001, 0.004, 0.028, 0.039, Color("d9d6cc")],
				[0.012, 0.003, 0.03, -0.04, Color("b98c34")]]:
			cyl(piece[0], piece[1], piece[2], 6, piece[4], piece[3], 0.0, 0.0, dart).rotation.z = -PI / 2.0

	for spec in [[0.165, 0.0, Color("7a1f28")], [0.21, -0.005, Color("1f6b3e")]]:
		var bottle := pivot(spec[0], top, spec[1])
		bottle.scale = Vector3.ONE * 0.84
		cyl(0.022, 0.023, 0.08, 7, spec[2], 0.0, 0.04, 0.0, bottle)
		cyl(0.008, 0.022, 0.022, 7, spec[2], 0.0, 0.091, 0.0, bottle)
		cyl(0.008, 0.008, 0.032, 6, spec[2], 0.0, 0.116, 0.0, bottle)
		cyl(0.0235, 0.0235, 0.03, 7, Color("e8d6ab"), 0.0, 0.035, 0.0, bottle)

	cyl(0.034, 0.038, 0.01, 8, BRASS, 0.268, top + 0.005, 0.02)
	cyl(0.013, 0.014, 0.058, 7, Color("f5e6c8"), 0.268, top + 0.039, 0.02)
	var flame := cyl(0.0, 0.009, 0.032, 5, Color("ffe08a"), 0.268, top + 0.088, 0.02, null, true)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_moving.append(flame)
	_candle = {
		"flame": flame,
		"glow": _glow(0.17, 0.8, 0.268, top + 0.09, 0.03),
		"light": _lamplight(Vector3(0.268, top + 0.1, 0.06), 0.06, 0.8),
	}


func _small_barrel(x: float, y: float) -> void:
	var barrel := pivot(x, y, 0.06)
	cyl(0.11, 0.092, 0.11, 10, BARREL, 0.0, 0.055, 0.0, barrel)
	cyl(0.092, 0.11, 0.11, 10, BARREL, 0.0, -0.055, 0.0, barrel)
	cyl(0.092, 0.092, 0.008, 10, Color("8f5c33"), 0.0, 0.112, 0.0, barrel)
	for hoop in [[0.106, 0.07], [0.106, -0.07], [0.113, 0.0]]:
		cyl(hoop[0], hoop[0], 0.016, 10, HOOP, 0.0, hoop[1], 0.0, barrel)
	box(0.28, 0.03, 0.22, BRACKET, x, y - 0.13, 0.05)
	box(0.04, 0.14, 0.14, BRACKET, x, y - 0.21, -0.01)


## Motes drifting in the lamp's cone.
func _dust() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 501
	var speck := BoxMesh.new()
	speck.size = Vector3.ONE * 0.003
	var motes := MultiMesh.new()
	motes.transform_format = MultiMesh.TRANSFORM_3D
	motes.mesh = speck
	motes.instance_count = 70
	for i in motes.instance_count:
		var h := rng.randf()
		var r := (0.26 - h * 0.2) * sqrt(rng.randf())
		var a := rng.randf() * TAU
		motes.set_instance_transform(i, Transform3D(Basis(),
			Vector3(cos(a) * r, H - 0.09 + h * 0.4, absf(sin(a)) * r)))
	var made := StandardMaterial3D.new()
	made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	made.albedo_color = Color(1.0, 0.84, 0.54, 0.5)
	var dust := MultiMeshInstance3D.new()
	dust.multimesh = motes
	dust.material_override = made
	dust.position.z = 0.07
	add_child(dust)
	_motes = dust


static func _flicker(t: float, phase: float) -> float:
	return 1.0 + sin(t * 7.0 + phase) * 0.06 + sin(t * 17.0 + phase * 3.0) * 0.045


func animate(t: float) -> void:
	for i in _lanterns.size():
		var f := _flicker(t, i * 2.0)
		_lanterns[i].glow.scale = Vector3.ONE * f
		_lanterns[i].light.light_energy = 0.16 * f
	var f := _flicker(t, 5.0)
	_candle.flame.scale.y = 1.0 + sin(t * 13.0) * 0.18
	_candle.glow.scale = Vector3.ONE * f
	_candle.light.light_energy = 0.06 * f
	_motes.rotation.y = sin(t * 0.25) * 0.12
	_motes.position.y = sin(t * 0.4) * 0.006
