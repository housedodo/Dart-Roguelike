## The first-person throwing hand (src/scene/hand.js). It lives in its own world
## with its own camera, so it keeps the same size however the board camera is
## framed, and is rendered small so it comes out in chunky pixels.
extends SubViewportContainer

const Dart := preload("res://scene/dart.gd")

const SKIN := Color("e3a374")
const FLUSH := Color("df8a66")   # knuckles and fingertips
const SHADE := Color("d6976b")
const LEATHER := Color("5b3826")
const NAMES := ["Faceted", "Chunky", "Blocky", "Fingerless glove"]
const CHUNKY := 1
const BLOCKY := 2
const GLOVE := 3
const NAIL := Color("edb7a2")
const GRIP := Vector3(-0.008, 0.012, -0.062)  # barrel sits between the fingertips
## Where the barrel of the held dart crosses the fingertips.
const PINCH := Vector3(-0.005, 0.0095, 0.0)
const DRAW_STIFF := 13.0
# Poses as lean, reach and lift.
const DRAWN := Vector3(0.24, 0.06, 0.0)
const FOLLOW := Vector3(-0.55, -0.1, 0.03)
const FOV := 45.0

var _rig := Node3D.new()
var _held: Node3D
var _release := -1.0  # seconds since the throw, or -1
var _draw := 0.0
var _draw_speed := 0.0
var _from := 0.0  # how far back the arm was when it let go
var _towards := Vector2.ZERO
var design := 0
var _model: Node3D
var _thumb: Node3D
var _index: Node3D
var _clock := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true
	stretch_shrink = 2
	size = Vector2(1280, 720)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	material = ShaderMaterial.new()
	material.shader = preload("res://scene/hand.gdshader")

	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.gui_disable_input = true
	add_child(viewport)

	var camera := Camera3D.new()
	camera.fov = FOV
	camera.near = 0.05
	camera.far = 5.0
	viewport.add_child(camera)

	# Warm key from the lamp (upper left), dim fill, amber rim.
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("ffd2a0")
	environment.ambient_light_energy = 0.3
	var world := WorldEnvironment.new()
	world.environment = environment
	viewport.add_child(world)
	for lamp in [[Vector3(-0.7, 1.0, 0.35), Color("ffd7a0"), 0.9], [Vector3(1.0, 0.2, -0.6), Color("ff8a30"), 0.45]]:
		var light := DirectionalLight3D.new()
		light.light_color = lamp[1]
		light.light_energy = lamp[2]
		viewport.add_child(light)
		light.look_at_from_position(lamp[0], Vector3.ZERO)

	_build_hand()
	set_dart({})
	viewport.add_child(_rig)


func set_dart(build: Dictionary, owned: Dictionary = {}) -> void:
	if _held:
		_rig.remove_child(_held)
		_held.queue_free()
	_held = Dart.create(build, owned)
	_held.scale = Vector3.ONE * 1.08
	_held.position = GRIP
	_held.rotation = Vector3(0.04, 0.05, 0.0)
	_rig.add_child(_held)


func flick() -> void:
	_release = 0.0
	_from = _draw
	_draw = 0.0
	_draw_speed = 0.0


## `aim` and `wobble` are in millimetres on the board.
func update(delta: float, aim: Vector2, wobble: Vector2, drawing: bool, has_dart: bool) -> void:
	var step := minf(delta, 0.05)
	_clock += delta
	# A damped spring: the draw starts gently and settles without a bounce.
	var target := 1.0 if drawing and _release < 0.0 else 0.0
	_draw_speed += ((target - _draw) * DRAW_STIFF * DRAW_STIFF - 2.0 * DRAW_STIFF * _draw_speed) * step
	_draw += _draw_speed * step
	_towards = _towards.lerp(aim / 200.0, 1.0 - exp(-delta * 18.0))

	# Each pose is lean, reach and lift.
	var pose := DRAWN * _draw
	var open := 0.0   # how far finger and thumb have parted
	var fresh := 1.0  # how far the next dart has come up into the fingers
	if _release >= 0.0:
		_release += minf(delta, 1.0 / 30.0)  # a stalled frame must not skip the swing
		if _release < 0.2:  # the arm gathers speed, then slows as it straightens
			pose = (DRAWN * _from).lerp(FOLLOW, smoothstep(0.0, 1.0, _release / 0.2))
		elif _release < 0.3:  # follow through
			pose = FOLLOW * (1.0 + sin((_release - 0.2) / 0.1 * PI) * 0.05)
		else:
			pose = FOLLOW.lerp(Vector3.ZERO, smoothstep(0.3, 0.76, _release))
		open = smoothstep(0.05, 0.16, _release) * (1.0 - smoothstep(0.4, 0.64, _release))
		fresh = smoothstep(0.48, 0.76, _release)
		if _release >= 0.76:
			_release = -1.0
	_held.visible = has_dart and (_release < 0.0 or fresh > 0.0)
	_held.position = GRIP + Vector3(0.02, -0.07, 0.0) * (1.0 - fresh)
	_thumb.rotation.z = open * 0.16
	_index.rotation.z = -open * 0.22

	var half_h := tan(deg_to_rad(FOV) / 2.0) * 0.5
	var half_w := half_h * 16.0 / 9.0
	_rig.position = Vector3(
		minf(half_w * 0.45, 0.14) + _towards.x * 0.025 + wobble.x * 0.00035,
		-half_h * 0.38 + _towards.y * 0.02 + wobble.y * 0.00035 + sin(_clock * 1.7) * 0.0015 + pose.z,
		-0.6 + pose.y)
	_rig.rotation = Vector3(pose.x, _towards.x * -0.06, 0.0)


## Swap to hand `index` of NAMES.
func set_hand(index: int) -> void:
	design = index
	if _model:
		_rig.remove_child(_model)
		_model.queue_free()
	_build_hand()


## Swap to the next hand. Returns its name.
func next_hand() -> String:
	set_hand((design + 1) % NAMES.size())
	return NAMES[design]


# The grip point, where the fingers pinch the dart, is the origin. Each entry of
# a chain is a joint: x, y, z, radius.
func _build_hand() -> void:
	_model = Node3D.new()
	_rig.add_child(_model)
	# Thumb and index pinch the barrel from both sides, each on its own knuckle.
	_thumb = Node3D.new()
	_thumb.position = Vector3(0.056, -0.09, 0.052)
	_model.add_child(_thumb)
	var thumb_pad := _pad(Vector3(-0.55, -0.8, 0.25))
	var index_pad := _pad(Vector3(0.45, 0.85, -0.2))
	_finger(_thumb, [Vector4(0.056, -0.09, 0.052, 0.027), Vector4(0.015, -0.062, 0.029, 0.0188),
		Vector4(-0.007, -0.033, 0.013, 0.0158), thumb_pad], Vector3(-1.0, 0.15, 0.6))
	_index = Node3D.new()
	_index.position = Vector3(0.07, -0.032, 0.036)
	_model.add_child(_index)
	_finger(_index, [Vector4(0.07, -0.032, 0.036, 0.021), Vector4(0.047, 0.019, 0.01, 0.0165),
		Vector4(0.028, 0.022, 0.001, 0.0145), index_pad], Vector3(0.1, 0.8, 0.6))
	# The other three fan out, relaxed.
	_finger(_model, [Vector4(0.087, -0.047, 0.042, 0.021), Vector4(0.072, 0.017, 0.01, 0.0163),
		Vector4(0.051, 0.045, -0.013, 0.014), Vector4(0.029, 0.052, -0.028, 0.0108)], Vector3(0.0, 0.7, 0.7))
	_finger(_model, [Vector4(0.101, -0.066, 0.049, 0.02), Vector4(0.102, -0.006, 0.019, 0.0155),
		Vector4(0.089, 0.027, -0.003, 0.0132), Vector4(0.07, 0.039, -0.019, 0.0101)], Vector3(0.2, 0.5, 0.8))
	_finger(_model, [Vector4(0.111, -0.087, 0.058, 0.0185), Vector4(0.125, -0.039, 0.035, 0.0141),
		Vector4(0.122, -0.01, 0.016, 0.012), Vector4(0.11, 0.008, 0.001, 0.0094)], Vector3(0.6, 0.3, 0.8))

	# Palm, heel of the thumb, wrist and forearm.
	var wrist := Vector3(0.093, -0.13, 0.078)
	var forearm := Vector3(0.118, -0.18, 0.099)
	var elbow := Vector3(0.3, -0.52, 0.25)
	if design == BLOCKY:  # flat slabs from the wrist out to each knuckle
		for knuckle in [Vector3(0.07, -0.032, 0.036), Vector3(0.087, -0.047, 0.042),
				Vector3(0.101, -0.066, 0.049), Vector3(0.111, -0.087, 0.058)]:
			_prism(_model, [wrist, knuckle], [0.031, 0.024], [SKIN, SKIN], 4)
		_prism(_model, [wrist, Vector3(0.056, -0.09, 0.052)], [0.034, 0.033], [SHADE, SHADE], 4)
		_prism(_model, [wrist, forearm], [0.046, 0.048], [SKIN, SKIN], 4)
		var shirt := Color("3f5f86")
		_prism(_model, [wrist.lerp(forearm, -0.12), wrist.lerp(forearm, 0.3)], [0.056, 0.058], [shirt.darkened(0.3), shirt.darkened(0.3)], 4)
		_prism(_model, [wrist.lerp(forearm, 0.3), elbow], [0.056, 0.086], [shirt, shirt], 4)
		return
	var glove := design == GLOVE
	var palm := LEATHER if glove else SKIN
	var plump := 1.22 if design == CHUNKY else 1.0
	_bone([Vector4(0.07, -0.032, 0.036, 0.02 * plump), Vector4(0.111, -0.087, 0.058, 0.019 * plump),
		Vector4(0.087, -0.047, 0.042, 0.022 * plump), Vector4(0.101, -0.066, 0.049, 0.021 * plump),
		Vector4(0.093, -0.13, 0.078, 0.031 * plump)], palm)
	_bone([Vector4(0.056, -0.09, 0.052, 0.028 * plump), Vector4(0.07, -0.032, 0.036, 0.018 * plump),
		Vector4(0.09, -0.126, 0.074, 0.03 * plump)], palm)
	_prism(_model, [wrist, forearm], [0.034 * plump, 0.038 * plump], [SKIN, SKIN], 6)
	if design == CHUNKY or glove:
		# A turned-back shirt sleeve, or the long cuff of the glove and a jacket.
		var cloth := Color("4d6152") if glove else Color("e4d8b8")
		var cuff := LEATHER.darkened(0.3) if glove else cloth.darkened(0.2)
		var top := wrist.lerp(forearm, 0.35 if glove else -0.2)
		_prism(_model, [top, forearm], [0.046 * plump, 0.049 * plump], [cuff, cuff], 7)
		_prism(_model, [forearm, elbow], [0.052, 0.082], [cloth, cloth], 7)
	else:
		_prism(_model, [forearm, elbow], [0.038, 0.068], [SKIN, SKIN], 6)


## The last joint of a pinching finger, lying against the barrel on the `side`
## it presses from. Fatter designs sit further out, so each just squeezes it.
func _pad(side: Vector3) -> Vector4:
	const RADIUS := 0.0108
	var drawn: float = RADIUS * (1.38 if design == CHUNKY else 1.06)  # as _finger builds it
	var at := PINCH + side.normalized() * (drawn - (0.001 if design == CHUNKY else 0.0035))
	return Vector4(at.x, at.y, at.z, RADIUS)


func _finger(parent: Node3D, joints: Array, nail: Vector3) -> void:
	var points: Array[Vector3] = []
	var radii: Array[float] = []
	for joint in joints:
		points.append(Vector3(joint.x, joint.y, joint.z))
		radii.append(joint.w)
	match design:
		CHUNKY:  # a few fat lumps
			for i in joints.size() - 1:
				var fat := []
				for k in [i, i + 1]:
					fat.append(Vector4(points[k].x, points[k].y, points[k].z, radii[k] * 1.38))
				_bone(fat, SKIN if i < 2 else SKIN.lerp(FLUSH, 0.35), parent)
			return
		BLOCKY:  # square bars, each joint its own block
			for i in joints.size() - 1:
				var along := (points[i + 1] - points[i]).normalized()
				var wide: float = radii[i] * 1.34
				var thin: float = maxf(radii[i + 1] * 1.1, wide * 0.68)
				_prism(parent, [points[i] - along * wide * 0.25, points[i + 1] + along * thin * 0.2],
					[wide, thin], [SKIN if i % 2 == 0 else SHADE.darkened(0.16), SKIN if i % 2 == 0 else SHADE.darkened(0.16)], 4)
			return

	# Faceted and gloved: a six-sided tube, one soft band at each knuckle.
	var path: Array[Vector3] = [points[0]]
	var sizes: Array[float] = [radii[0]]
	var colours: Array[Color] = [SKIN]
	for i in range(1, points.size()):
		path.append(points[i - 1].lerp(points[i], 0.5))
		sizes.append(lerpf(radii[i - 1], radii[i], 0.5) * 0.92)
		colours.append(SKIN)
		path.append(points[i])
		sizes.append(radii[i] * 1.06)
		colours.append(SKIN.lerp(FLUSH, 0.6))
	if design == GLOVE:  # leather as far as the first knuckle, with a hard edge
		_prism(parent, path.slice(2), sizes.slice(2), colours.slice(2), 6)
		var hide: Array[float] = [sizes[0] * 1.18, sizes[1] * 1.22, sizes[2] * 1.16]
		_prism(parent, path.slice(0, 3), hide, [LEATHER, LEATHER, LEATHER], 6)
	else:
		_prism(parent, path, sizes, colours, 6)

	var tip := points[-1]
	var axis := (tip - points[-2]).normalized()
	var out := (nail - axis * nail.dot(axis)).normalized()
	var radius: float = radii[-1]
	var plate := BoxMesh.new()
	plate.size = Vector3(radius * 1.15, radius * 1.5, radius * 0.4)
	var material := StandardMaterial3D.new()
	material.albedo_color = NAIL
	material.roughness = 0.6
	var made := MeshInstance3D.new()
	made.mesh = plate
	made.material_override = material
	made.transform = Transform3D(Basis(axis.cross(out).normalized(), axis, out),
		tip - axis * radius * 0.35 + out * radius * 0.92 - parent.position)
	parent.add_child(made)


## A flat-faceted tube of `sides` faces through `path`, closed at both ends.
func _prism(parent: Node3D, path: Array, sizes: Array, colours: Array, sides: int) -> void:
	var rings := []
	var side := Vector3.ZERO
	for i in path.size():
		var axis: Vector3 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = axis.cross(Vector3.BACK).normalized()
		side = (side - axis * side.dot(axis)).normalized()
		var ring: Array[Vector3] = []
		for s in sides:
			ring.append(path[i] + side.rotated(axis, (s + 0.5) * TAU / sides) * sizes[i] - parent.position)
		rings.append(ring)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var face := func(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, inside: Vector3) -> void:
		var normal := (b - a).cross(c - a).normalized()
		# Godot wants clockwise from outside, with the normal pointing out.
		if normal.dot((a + b + c) / 3.0 - inside) > 0.0:
			var swap := b
			b = c
			c = swap
			var tint := cb
			cb = cc
			cc = tint
		else:
			normal = -normal
		for corner in [[a, ca], [b, cb], [c, cc]]:
			st.set_normal(normal)
			st.set_color(corner[1])
			st.add_vertex(corner[0])
	for i in path.size() - 1:
		var inside: Vector3 = (path[i] + path[i + 1]) / 2.0 - parent.position
		for s in sides:
			var t := (s + 1) % sides
			face.call(rings[i][s], rings[i][t], rings[i + 1][t], colours[i], colours[i], colours[i + 1], inside)
			face.call(rings[i][s], rings[i + 1][t], rings[i + 1][s], colours[i], colours[i + 1], colours[i + 1], inside)
	for end in [0, path.size() - 1]:
		var other := 1 if end == 0 else path.size() - 2
		var centre: Vector3 = path[end] - parent.position
		# A low point rather than a flat cut.
		var apex: Vector3 = centre + (path[end] - path[other]).normalized() * sizes[end] * (0.25 if sides == 4 else 0.6)
		for s in sides:
			face.call(rings[end][s], rings[end][(s + 1) % sides], apex, colours[end], colours[end], colours[end],
				path[other] - parent.position)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.9
	var instance := MeshInstance3D.new()
	instance.mesh = st.commit()
	instance.material_override = material
	parent.add_child(instance)


## A convex hull around a ball at each joint: solid, faceted, with no gaps.
func _bone(joints: Array, colour: Color, parent: Node3D = null) -> void:
	if parent == null:
		parent = _model
	var points: Array[Vector3] = []
	var golden := (1.0 + sqrt(5.0)) / 2.0
	for joint in joints:
		for a in [-1.0, 1.0]:
			for b in [-golden, golden]:
				for corner in [Vector3(0, a, b), Vector3(a, b, 0), Vector3(b, 0, a)]:
					points.append(Vector3(joint.x, joint.y, joint.z) - parent.position + corner.normalized() * joint.w)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in _hull(points):
		var a := points[face.x]
		var b := points[face.y]
		var c := points[face.z]
		var normal := (b - a).cross(c - a).normalized()
		# Faces are anticlockwise from outside; Godot wants clockwise.
		for point in [a, c, b]:
			st.set_normal(normal)
			st.add_vertex(point)
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.9
	var instance := MeshInstance3D.new()
	instance.mesh = st.commit()
	instance.material_override = material
	parent.add_child(instance)


## Incremental convex hull: faces as point indices, anticlockwise from outside.
static func _hull(points: Array[Vector3]) -> Array[Vector3i]:
	const EPS := 1e-6
	var above := func(face: Vector3i, point: Vector3) -> float:
		var a := points[face.x]
		return (points[face.y] - a).cross(points[face.z] - a).normalized().dot(point - a)

	# Start from a tetrahedron with some volume.
	var second := 1
	for i in points.size():
		if points[i].distance_to(points[0]) > points[second].distance_to(points[0]):
			second = i
	var line := (points[second] - points[0]).normalized()
	var third := 1
	for i in points.size():
		if (points[i] - points[0]).cross(line).length() > (points[third] - points[0]).cross(line).length():
			third = i
	var base := Vector3i(0, second, third)
	var fourth := 1
	for i in points.size():
		if absf(above.call(base, points[i])) > absf(above.call(base, points[fourth])):
			fourth = i
	if above.call(base, points[fourth]) > 0.0:
		base = Vector3i(0, third, second)
	var faces: Array[Vector3i] = [base, Vector3i(base.x, fourth, base.y),
		Vector3i(base.y, fourth, base.z), Vector3i(base.z, fourth, base.x)]

	for i in points.size():
		var seen: Array[Vector3i] = []
		var kept: Array[Vector3i] = []
		for face in faces:
			(seen if above.call(face, points[i]) > EPS else kept).append(face)
		if seen.is_empty():
			continue
		var edges := {}
		for face in seen:
			for edge in [Vector2i(face.x, face.y), Vector2i(face.y, face.z), Vector2i(face.z, face.x)]:
				edges[edge] = true
		# Edges seen from only one side form the horizon.
		for edge in edges:
			if not edges.has(Vector2i(edge.y, edge.x)):
				kept.append(Vector3i(edge.x, edge.y, i))
		faces = kept
	return faces
