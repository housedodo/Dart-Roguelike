## The fire in the hearth, in four designs, and the light it throws. The light
## wanders with the flames, so the shadows it casts move with them.
## The origin is on the floor, in the middle of the opening.
extends Node3D

const Surfaces := preload("res://scene/surfaces.gd")

const NAMES := ["Classic flames", "Living flame", "Glowing coals", "Campfire blaze"]
const LOG := Color("4a2a18")

const FLAME_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 heart : source_color;
uniform vec3 body : source_color;
uniform vec3 tip : source_color;
uniform float seed;
uniform float speed = 1.0;
uniform float sway = 0.4;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	// Snapped to a coarse grid, to match the pixel look.
	vec2 uv = (floor(UV * vec2(18.0, 28.0)) + 0.5) / vec2(18.0, 28.0);
	float t = TIME * speed + seed * 7.0;
	float up = 1.0 - uv.y;
	float x = uv.x - 0.5 + (noise(vec2(up * 3.0 - t * 2.4, seed)) - 0.5) * sway * up;
	float width = 0.5 * pow(1.0 - up, 0.8) * smoothstep(0.0, 0.18, up + 0.06)
		* (0.45 + 1.1 * noise(vec2(x * 6.0 + seed, up * 5.0 - t * 5.0)));
	if (abs(x) >= width) {
		discard;
	}
	float core = 1.0 - abs(x) / width - up * 0.9;
	ALBEDO = core > 0.45 ? heart : (core > 0.12 ? body : tip);
}
"""

var design := 0

var _shader: Shader
var _light: OmniLight3D
var _home := Vector3(0.0, 0.6, -0.48)
var _noise := FastNoiseLite.new()
var _cones: Array[MeshInstance3D] = []
var _coals: Array[StandardMaterial3D] = []
var _parts: Node3D
var _energy := 0.75
var _amount := 0.2
var _speed := 1.0


func _ready() -> void:
	_noise.seed = 501
	_noise.frequency = 1.0
	_shader = Shader.new()
	_shader.code = FLAME_SHADER
	_light = OmniLight3D.new()
	_light.shadow_enabled = true
	add_child(_light)
	build(1)  # Living flame


func build(index: int) -> void:
	design = posmod(index, NAMES.size())
	if _parts:
		remove_child(_parts)
		_parts.queue_free()
	_parts = Node3D.new()
	add_child(_parts)
	_cones.clear()
	_coals.clear()
	match design:
		0: _classic()
		1: _living()
		2: _coal_bed()
		3: _campfire()


func _lamp(colour: Color, energy: float, reach: float, amount: float, speed: float) -> void:
	_light.light_color = colour
	_light.omni_range = reach
	_energy = energy
	_amount = amount
	_speed = speed


func _mesh(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	_parts.add_child(instance)
	return instance


## A log between two points.
func _log(a: Vector3, b: Vector3, radius := 0.05) -> void:
	var wood := CylinderMesh.new()
	wood.top_radius = radius * 0.85
	wood.bottom_radius = radius
	wood.height = a.distance_to(b)
	wood.radial_segments = 7
	wood.rings = 0
	_mesh(wood, Surfaces.material(LOG), (a + b) / 2.0).quaternion = Quaternion(Vector3.UP, (b - a).normalized())


func _crossed_logs() -> void:
	for side in [-1.0, 1.0]:
		_log(Vector3(side * 0.1 - 0.22, 0.09, -side * 0.11), Vector3(side * 0.1 + 0.22, 0.09, side * 0.11), 0.055)


## A flat sheet of moving flame, and a second turned across it.
func _sheet(x: float, y: float, z: float, width: float, height: float, colours: Array,
		seed_value: float, speed := 1.0, sway := 0.4) -> void:
	var material := ShaderMaterial.new()
	material.shader = _shader
	material.set_shader_parameter("heart", colours[0])
	material.set_shader_parameter("body", colours[1])
	material.set_shader_parameter("tip", colours[2])
	material.set_shader_parameter("seed", seed_value)
	material.set_shader_parameter("speed", speed)
	material.set_shader_parameter("sway", sway)
	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	for turn in [0.0, 0.6]:
		var sheet := _mesh(quad, material, Vector3(x, y + height / 2.0, z))
		sheet.rotation.y = turn
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _sparks(amount: int, colour: Color, lifetime: float, slowest: float, fastest: float, width: float) -> void:
	var spark := BoxMesh.new()
	spark.size = Vector3.ONE * 0.012
	spark.material = Surfaces.material(colour, true)
	var sparks := CPUParticles3D.new()
	sparks.mesh = spark
	sparks.amount = amount
	sparks.lifetime = lifetime
	sparks.preprocess = lifetime
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents = Vector3(width, 0.02, 0.03)
	sparks.direction = Vector3.UP
	sparks.spread = 18.0
	sparks.initial_velocity_min = slowest
	sparks.initial_velocity_max = fastest
	sparks.gravity = Vector3(0.0, 0.06, 0.0)
	sparks.scale_amount_min = 0.4
	sparks.scale_amount_max = 1.0
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.position = Vector3(0.0, 0.18, -0.02)
	_parts.add_child(sparks)


## Pointed flames over two crossed logs, as in the web version.
func _classic() -> void:
	_lamp(Color("ff7a28"), 0.75, 4.0, 0.08, 2.0)
	_crossed_logs()
	for flame in [[-0.14, 0.24, Color("ff7a20"), 0.0], [0.02, 0.36, Color("ffa030"), 0.0],
			[0.15, 0.22, Color("ff6a18"), 0.0], [0.0, 0.2, Color("ffe08a"), -0.08]]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = flame[1] * 0.24
		cone.height = flame[1]
		cone.radial_segments = 5
		cone.rings = 0
		var made := _mesh(cone, Surfaces.material(flame[2], true), Vector3(flame[0], 0.12 + flame[1] / 2.0, flame[3]))
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cones.append(made)
	_sparks(16, Color("ffb040"), 1.4, 0.18, 0.42, 0.2)


## Soft tongues of fire that lick and curl.
func _living() -> void:
	_lamp(Color("ff8228"), 0.8, 4.2, 0.055, 1.3)
	_crossed_logs()
	var colours := [Color("fff0a8"), Color("ff9a20"), Color("c8300c")]
	_sheet(-0.14, 0.08, 0.02, 0.3, 0.42, colours, 1.3, 0.7, 0.26)
	_sheet(0.04, 0.09, 0.05, 0.4, 0.58, colours, 4.7, 0.6, 0.26)
	_sheet(0.16, 0.08, -0.03, 0.26, 0.36, colours, 8.2, 0.8, 0.26)
	_sparks(7, Color("ffb040"), 1.8, 0.12, 0.3, 0.2)


## A low red bed of coals that breathes, with a few blue tongues.
func _coal_bed() -> void:
	_lamp(Color("ff4a1c"), 0.65, 3.6, 0.07, 0.7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for colour in [Color("ff3a0c"), Color("ff8a18"), Color("7a1808")]:
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = colour
		glow.set_meta("base", colour)
		_coals.append(glow)
	var ash := Surfaces.material(Color("241a16"))
	for i in 110:
		var lump := BoxMesh.new()
		lump.size = Vector3.ONE * rng.randf_range(0.03, 0.065)
		var x := rng.randf_range(-0.33, 0.33)
		var heap := 0.1 * (1.0 - absf(x) / 0.36)
		var coal := _mesh(lump, _coals[i % 3] if i % 4 else ash,
			Vector3(x, 0.02 + rng.randf() * heap, rng.randf_range(-0.11, 0.09)))
		coal.rotation = Vector3(rng.randf(), rng.randf(), rng.randf()) * PI
		coal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var blue := [Color("dff4ff"), Color("5aa0ff"), Color("ff6a18")]
	for spec in [[-0.18, 0.22, 2.0], [0.03, 0.3, 5.0], [0.2, 0.19, 9.0]]:
		_sheet(spec[0], 0.08, -0.02, 0.13, spec[1], blue, spec[2], 0.7)
	_sparks(6, Color("ff6a20"), 2.0, 0.05, 0.18, 0.28)


## Logs stood on end in a cone, under a tall roaring fire.
func _campfire() -> void:
	_lamp(Color("ff9034"), 1.0, 4.8, 0.11, 2.4)
	for i in 7:
		var a := i * TAU / 7.0
		_log(Vector3(cos(a) * 0.28, 0.01, sin(a) * 0.12), Vector3(cos(a + PI) * 0.04, 0.34, sin(a + PI) * 0.02), 0.032)
	var colours := [Color("fffbd0"), Color("ffc030"), Color("e04408")]
	for spec in [[-0.2, 0.3, 0.46, 0.02, 2.1], [-0.07, 0.34, 0.62, 0.07, 3.4], [0.04, 0.4, 0.72, -0.02, 6.6],
			[0.15, 0.3, 0.54, 0.06, 9.9], [0.22, 0.24, 0.4, -0.05, 12.5]]:
		_sheet(spec[0], 0.05, spec[3], spec[1], spec[2], colours, spec[4], 1.6)
	_sparks(44, Color("ffd060"), 1.3, 0.3, 0.75, 0.22)


## `t` is seconds since the room opened.
func animate(t: float) -> void:
	for i in _cones.size():
		_cones[i].scale.y = 1.0 + sin(t * 11.0 + i * 1.7) * 0.22 + sin(t * 23.0 + i) * 0.12
		_cones[i].rotation.z = sin(t * 7.0 + i * 2.0) * 0.1
	for i in _coals.size():
		var base: Color = _coals[i].get_meta("base")
		var breath := 0.75 + 0.35 * _noise.get_noise_1d(t * 1.4 + i * 31.0) + 0.15 * sin(t * 2.0 + i * 2.1)
		_coals[i].albedo_color = Color(base.r * breath, base.g * breath, base.b * breath)
	var s := t * _speed
	var surge := _noise.get_noise_1d(s) * 1.8 + _noise.get_noise_1d(s * 4.0 + 50.0) * 0.8
	_light.light_energy = _energy * maxf(0.4, 1.0 + surge * _amount)
	# The light barely moves: a couple of centimetres is enough for the shadows.
	_light.position = _home + Vector3(
		_noise.get_noise_1d(s + 100.0) * 0.045,
		_noise.get_noise_1d(s * 1.3 + 200.0) * 0.035,
		_noise.get_noise_1d(s * 0.8 + 300.0) * 0.02)
