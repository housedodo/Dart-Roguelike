## The pub cat, sitting upright on the bar. Two coats, each after a real cat.
## The origin is the counter under it and it faces +z. Its markings are painted
## onto the vertices from where they are on the body.
extends Node3D

const NAMES := ["Silver", "Tabby"]
const LOOKS := [
	{  # pale silver with faint stripes and blue eyes
		"coat": Color("b9ab9c"), "back": Color("978a7e"), "mark": Color("6a5b52"),
		"chest": Color("e6dccd"), "legs": Color("b3a495"), "eye": Color("7fb4e0"),
		"nose": Color("b9786a"), "ear": Color("8c7a6c"), "spots": 0.22, "stripes": 0.45,
	},
	{  # grey-brown spotted tabby with a tawny front and green eyes
		"coat": Color("8f8171"), "back": Color("756a5e"), "mark": Color("3b302a"),
		"chest": Color("c59a6a"), "legs": Color("b08d66"), "eye": Color("b9c24a"),
		"nose": Color("d98078"), "ear": Color("6e5a4a"), "spots": 0.75, "stripes": 0.9,
	},
]
const MUZZLE := Color("efe8dc")
const PINK := Color("d99a94")
const DARK := Color("140e0c")
const HEAD := Vector3(0.0, 0.288, 0.068)
const NECK := Vector3(0.0, 0.235, 0.045)
const TAIL_PARTS := 10
const TAIL_STEP := 0.032
const TAIL_CURL := 0.3

var design := 0
var _look: Dictionary
var _noise := FastNoiseLite.new()
var _body: Node3D
var _head: Node3D
var _tail: Array[Node3D] = []
var _open: Array[Node3D] = []    # the eyes
var _shut: Array[Node3D] = []    # the lids, when content
var _ears: Array[Node3D] = []
var _pleased := 0.0
var _wag := 0.0
var _breath := 0.0


func build(index: int) -> void:
	design = index
	_look = LOOKS[index]
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_tail.clear()
	_open.clear()
	_shut.clear()
	_ears.clear()
	_noise.seed = 7 + index
	_noise.frequency = 38.0

	_body = _pivot(Vector3.ZERO, self)
	# The trunk, from the seat up to the neck: centre, then half width and depth.
	_loft(_body, Vector3.ZERO, "body", [
		[Vector3(0, 0.004, -0.045), 0.05, 0.06], [Vector3(0, 0.045, -0.05), 0.08, 0.095],
		[Vector3(0, 0.105, -0.028), 0.07, 0.082], [Vector3(0, 0.165, 0.012), 0.055, 0.064],
		[Vector3(0, 0.215, 0.038), 0.04, 0.046], [Vector3(0, 0.258, 0.055), 0.032, 0.033]])
	for s in [-1.0, 1.0]:
		_blob(_body, Vector3.ZERO, "body", Vector3(s * 0.056, 0.058, -0.04), Vector3(0.036, 0.058, 0.07))  # haunch
		_blob(self, Vector3.ZERO, "leg", Vector3(s * 0.07, 0.015, 0.022), Vector3(0.022, 0.015, 0.045))    # hind foot
		_loft(self, Vector3.ZERO, "leg", [
			[Vector3(s * 0.03, 0.17, 0.042), 0.026, 0.03], [Vector3(s * 0.029, 0.09, 0.066), 0.019, 0.021],
			[Vector3(s * 0.028, 0.016, 0.072), 0.016, 0.017]])
		_blob(self, Vector3.ZERO, "paw", Vector3(s * 0.028, 0.013, 0.085), Vector3(0.022, 0.014, 0.028))

	_build_head()
	_build_tail()


func _build_head() -> void:
	_head = _pivot(NECK, self)
	var at := HEAD - NECK
	_blob(_head, NECK, "head", HEAD, Vector3(0.056, 0.049, 0.048))
	for s in [-1.0, 1.0]:
		_blob(_head, NECK, "head", HEAD + Vector3(s * 0.028, -0.016, 0.014), Vector3(0.028, 0.022, 0.026))  # cheek
		_blob(_head, NECK, "muzzle", HEAD + Vector3(s * 0.011, -0.022, 0.043), Vector3(0.015, 0.012, 0.012))

		var eye := _pivot(at + Vector3(s * 0.023, 0.005, 0.044), _head)
		eye.rotation.y = s * 0.3
		_dot(eye, Vector3.ZERO, Vector3(0.012, 0.0095, 0.004), DARK)  # rim
		_dot(eye, Vector3(0, 0, 0.002), Vector3(0.0098, 0.0078, 0.0035), _look.eye, true)
		_dot(eye, Vector3(0, 0, 0.0051), Vector3(0.0027, 0.0068, 0.0014), DARK)
		_dot(eye, Vector3(s * -0.003, 0.003, 0.0064), Vector3(0.0018, 0.0018, 0.001), Color.WHITE, true)
		_open.append(eye)
		var lid := _pivot(eye.position, _head)
		lid.rotation = Vector3(0.0, s * 0.3, s * 0.18)
		_dot(lid, Vector3(0, -0.001, 0.003), Vector3(0.012, 0.0017, 0.002), DARK)
		lid.visible = false
		_shut.append(lid)

		var ear := _pivot(at + Vector3(s * 0.034, 0.036, -0.004), _head)
		ear.rotation = Vector3(-0.08, s * 0.25, -s * 0.34)
		_cone(ear, Vector3(0, 0.026, 0), 0.027, 0.064, _look.ear)
		_cone(ear, Vector3(0, 0.022, 0.009), 0.017, 0.048, PINK)
		_ears.append(ear)

		for i in 3:  # whiskers
			_stick(_head, at + Vector3(s * 0.016, -0.02 - i * 0.004, 0.052),
				at + Vector3(s * 0.082, -0.012 - i * 0.015, 0.032), 0.0006, MUZZLE)
	_blob(_head, NECK, "muzzle", HEAD + Vector3(0, -0.035, 0.032), Vector3(0.017, 0.01, 0.014))  # chin
	_dot(_head, at + Vector3(0, -0.012, 0.055), Vector3(0.0075, 0.005, 0.004), _look.nose)


## A chain from the seat, round one side to the front paws.
func _build_tail() -> void:
	var joint := _pivot(Vector3(0.0, 0.018, -0.118), self)
	joint.rotation.y = PI * 0.62
	for i in TAIL_PARTS:
		var thick := lerpf(0.02, 0.0135, i / float(TAIL_PARTS - 1))
		var along := i * TAIL_STEP
		# For painting, the tail is straightened out along +z.
		_loft(joint, Vector3(0, 0, along), "tail", [
			[Vector3.ZERO, thick, thick], [Vector3(0, 0, TAIL_STEP), thick * 0.94, thick * 0.94]], Vector3.BACK)
		_blob(joint, Vector3(0, 0, along), "tail", Vector3(0, 0, along), Vector3.ONE * thick)
		_tail.append(joint)
		if i < TAIL_PARTS - 1:
			joint = _pivot(Vector3(0, 0, TAIL_STEP), joint)
			joint.rotation.y = -TAIL_CURL
	_blob(joint, Vector3(0, 0, (TAIL_PARTS - 1) * TAIL_STEP), "tail",
		Vector3(0, 0, TAIL_PARTS * TAIL_STEP), Vector3.ONE * 0.013)


## `pleased` is whether someone is stroking it.
func animate(t: float, delta: float, stroked: bool) -> void:
	_pleased = move_toward(_pleased, 1.0 if stroked else 0.0, delta * 1.4)
	var pleased := smoothstep(0.0, 1.0, _pleased)
	_head.position = NECK + Vector3(0, pleased * 0.006, 0)
	_head.rotation.x = -pleased * 0.22  # chin up
	_head.rotation.y = sin(t * 0.31) * 0.22 * (1.0 - pleased)
	_head.rotation.z = pleased * sin(t * 2.2) * 0.1
	# Eyes close when stroked, and blink now and then.
	var shut := pleased > 0.4 or fmod(t, 5.3) < 0.14
	for eye in _open:
		eye.visible = not shut
	for lid in _shut:
		lid.visible = shut
	_ears[0].rotation.x = -0.08 - (0.25 * sin(fmod(t, 7.0) / 0.25 * PI) if fmod(t, 7.0) < 0.25 else 0.0)
	_wag = fmod(_wag + delta * (1.0 + pleased * 1.4), TAU)
	for i in range(1, _tail.size()):
		var reach := i / float(_tail.size() - 1)
		_tail[i].rotation.y = -TAIL_CURL + sin(_wag - i * 0.55) * (0.02 + pleased * 0.07) * reach * reach
		_tail[i].rotation.x = -pleased * 0.06 * reach * reach  # the tip lifts
	_breath = fmod(_breath + delta * (1.8 + pleased * 0.8), TAU)
	var swell := 1.0 + sin(_breath) * 0.018 + pleased * sin(t * 24.0) * 0.004  # purring
	_body.scale = Vector3(swell, 1.0, swell)


## The colour of the fur at `p`, in the cat's own space.
func _paint(p: Vector3, region: String) -> Color:
	var jitter := _noise.get_noise_3dv(p)
	var colour: Color = _look.coat
	var stripe := 0.0
	match region:
		"body":
			colour = colour.lerp(_look.back, smoothstep(0.0, -0.09, p.z))
			# Bands round the flanks, broken into spots.
			var band := smoothstep(0.35, 0.8, sin(p.z * 150.0 + p.y * 75.0 + jitter * 3.0))
			var spot := smoothstep(0.05, 0.3, _noise.get_noise_3dv(p * 1.9))
			stripe = lerpf(band * 0.6, maxf(spot, band * 0.35), _look.spots)
			# The pale or tawny bib down the front.
			var front := smoothstep(0.0, 0.035, p.z - (p.y * 0.34 - 0.012) + jitter * 0.012)
			front *= 1.0 - smoothstep(0.035, 0.07, absf(p.x))
			colour = colour.lerp(_look.chest, front)
			stripe *= 1.0 - front * 0.85
		"leg", "paw":
			colour = _look.legs
			stripe = smoothstep(0.4, 0.85, sin(p.y * 240.0 + jitter * 3.0)) * (1.0 if region == "leg" else 0.25)
			if region == "paw":
				colour = colour.lerp(MUZZLE, 0.4)
		"head":
			var q := p - HEAD
			# Lines up the forehead and back from the eyes; pale round them.
			var brow := smoothstep(0.012, 0.028, q.y) * smoothstep(0.3, 0.8, sin(q.x * 330.0 + jitter * 2.0))
			var side := smoothstep(0.026, 0.045, absf(q.x)) * smoothstep(0.35, 0.85, sin(q.y * 300.0))
			stripe = maxf(brow, side * 0.8)
			var ring := 1.0 - smoothstep(0.012, 0.022, Vector2(absf(q.x) - 0.023, (q.y - 0.005) * 1.25).length())
			colour = colour.lerp(MUZZLE, ring * 0.55 * smoothstep(0.02, 0.04, q.z))
			colour = colour.lerp(_look.chest, smoothstep(-0.008, -0.035, q.y))
		"muzzle":
			return MUZZLE
		"tail":
			colour = _look.back
			stripe = smoothstep(0.1, 0.6, sin(p.z * 175.0))
			if p.z > TAIL_STEP * (TAIL_PARTS - 1.6):
				stripe = 1.0  # dark tip
	colour = colour.lerp(_look.mark, clampf(stripe * _look.stripes, 0.0, 1.0))
	return colour * (1.0 + jitter * 0.07)


## A smooth skin over rings round a path. `offset` takes a point in `parent`'s
## space to the cat's; `across` is the axis the rings lie flat to.
func _loft(parent: Node3D, offset: Vector3, region: String, rings: Array, across := Vector3.UP) -> void:
	const PER := 12
	var grid := []
	var spans := rings.size() - 1
	for i in spans * PER + 1:
		var span := mini(i / PER, spans - 1)
		var t := (i - span * PER) / float(PER)
		var c: Array[Vector3] = []
		for k in [span - 1, span, span + 1, span + 2]:
			c.append(rings[clampi(k, 0, spans)][0])
		var centre := c[1].cubic_interpolate(c[2], c[0], c[3], t)
		var wide := lerpf(rings[span][1], rings[span + 1][1], t)
		var deep := lerpf(rings[span][2], rings[span + 1][2], t)
		var ring: Array[Vector3] = []
		for s in 33:
			var a := s * TAU / 32.0
			var second := Vector3.BACK if across == Vector3.UP else Vector3.UP
			ring.append(centre + Vector3.RIGHT * cos(a) * wide + second * sin(a) * deep)
		grid.append(ring)
	_skin(parent, offset, region, grid, across == Vector3.UP)


## A smooth ellipsoid, centred at `centre` in the cat's space.
func _blob(parent: Node3D, offset: Vector3, region: String, centre: Vector3, radii: Vector3) -> void:
	var grid := []
	for i in 21:
		var up := -PI / 2.0 + i * PI / 20.0
		var ring: Array[Vector3] = []
		for s in 33:
			var a := s * TAU / 32.0
			ring.append(centre - offset + Vector3(cos(a) * cos(up), sin(up), sin(a) * cos(up)) * radii)
		grid.append(ring)
	_skin(parent, offset, region, grid, true)


func _skin(parent: Node3D, offset: Vector3, region: String, grid: Array, upward: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in grid:
		for point in ring:
			st.set_color(_paint(point + offset, region))
			st.add_vertex(point)
	var count: int = grid[0].size()
	for i in grid.size() - 1:
		for s in count - 1:
			var a := i * count + s
			var quad := [a, a + 1, a + count + 1, a, a + count + 1, a + count]
			if not upward:
				quad.reverse()
			for index in quad:
				st.add_index(index)
	st.generate_normals()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.95
	# Both sides, so a ring wound the other way never leaves a hole.
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh(parent, st.commit(), material, Vector3.ZERO)


func _pivot(at: Vector3, parent: Node3D) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node


func _mesh(parent: Node3D, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
	return instance


func _flat(colour: Color, glows := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.9
	if glows:  # eyes catch the light
		material.emission_enabled = true
		material.emission = colour
		material.emission_energy_multiplier = 0.25
	return material


## A small flat-coloured ellipsoid with half sizes `radii`.
func _dot(parent: Node3D, at: Vector3, radii: Vector3, colour: Color, glows := false) -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 12
	ball.rings = 6
	_mesh(parent, ball, _flat(colour, glows), at).scale = radii


func _cone(parent: Node3D, at: Vector3, radius: float, height: float, colour: Color) -> void:
	var cone := CylinderMesh.new()
	cone.bottom_radius = radius
	cone.top_radius = 0.002
	cone.height = height
	cone.radial_segments = 10
	_mesh(parent, cone, _flat(colour), at).scale.z = 0.5


func _stick(parent: Node3D, from: Vector3, to: Vector3, radius: float, colour: Color) -> void:
	var rod := CylinderMesh.new()
	rod.top_radius = radius * 0.5
	rod.bottom_radius = radius
	rod.height = from.distance_to(to)
	rod.radial_segments = 4
	var made := _mesh(parent, rod, _flat(colour), (from + to) / 2.0)
	made.quaternion = Quaternion(Vector3.UP, (to - from).normalized())
