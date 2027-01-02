## Four looks for the prize board's balloons. Sizes are in millimetres and the
## body stays as wide as the circle a dart has to hit.
extends RefCounted

const SHADER := preload("res://scene/balloon.gdshader")
const STYLES := ["Glossy", "Teardrop", "Foil", "Circus"]
const MM := 0.001
## How far off the cloth the middle of a balloon hangs, beyond its radius.
const LIFT := 6.0


static func create(style: int, r: float, colour: Color) -> Node3D:
	var balloon := Node3D.new()
	var at := Vector3(0, 0, r * 0.8 + LIFT)
	var low := -r  # the bottom of the body, where the knot goes
	var body: MeshInstance3D
	match STYLES[style]:
		"Glossy":
			body = _add(balloon, _ball(r, 20, 12), _skin(colour), at)
		"Teardrop":
			body = _add(balloon, _teardrop(r), _skin(colour), at)
			low = -r * 1.15
		"Foil":
			body = _add(balloon, _ball(r * 1.04, 8, 4), _skin(colour.lightened(0.15), true), at)
			body.rotation = Vector3(0.22, 0.2, 0.12)
		"Circus" when colour.v < 0.2:  # the mystery balloon stays plain black
			body = _add(balloon, _ball(r, 20, 12), _skin(colour), at)
		"Circus":
			var skin := _skin(colour)
			skin.set_shader_parameter("stripe", Color("f5e6c8"))
			skin.set_shader_parameter("gores", 8)
			skin.set_shader_parameter("twist", 1.4 / (r * MM))
			body = _add(balloon, _ball(r, 20, 12), skin, at)
			body.rotation.z = -0.25
	# The knot, and a string that curls away below it.
	var knot := CylinderMesh.new()
	knot.top_radius = 0.0
	knot.bottom_radius = r * 0.2 * MM
	knot.height = r * 0.3 * MM
	knot.radial_segments = 6
	knot.rings = 0
	_add(balloon, knot, _skin(colour), at + Vector3(0, low - r * 0.08, 0))
	for i in 3:
		var bit := BoxMesh.new()
		bit.size = Vector3(1.6, r * 0.36, 1.6) * MM
		var piece := _add(balloon, bit, _flat(Color("efe2c4")),
			Vector3((1.0 if i % 2 else -1.0) * r * 0.09, low - r * (0.35 + i * 0.3), at.z - i * r * 0.2))
		piece.rotation.z = 0.5 if i % 2 else -0.5
	# Its shadow on the cloth, down and to the right: what sets it apart in depth.
	var shadow := _add(balloon, _ball(r, 16, 8), _flat(Color(0.05, 0.02, 0.02, 0.45)),
		Vector3(r * 0.45, -r * 0.5, -1.0))
	shadow.scale = Vector3(1.0, 1.1, 0.03)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return balloon


static func _ball(r: float, segments: int, rings: int) -> SphereMesh:
	var ball := SphereMesh.new()
	ball.radius = r * MM
	ball.height = r * 2.0 * MM
	ball.radial_segments = segments
	ball.rings = rings
	return ball


## Fat at the top and drawn in towards the knot.
static func _teardrop(r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 20
	var down := 12
	var point := func(i: int, j: int) -> Vector3:
		var phi := PI * j / down
		var wide := r * sin(phi) * (0.9 + 0.16 * cos(phi))
		var turn := TAU * i / around
		return Vector3(wide * sin(turn), r * 1.15 * cos(phi), wide * cos(turn)) * MM
	for i in around:
		for j in down:
			for corner in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				var v: Vector3 = point.call(corner[0], corner[1])
				var along: Vector3 = point.call(corner[0] + 1, corner[1]) - point.call(corner[0] - 1, corner[1])
				var over: Vector3 = point.call(corner[0], mini(corner[1] + 1, down)) - point.call(corner[0], maxi(corner[1] - 1, 0))
				var normal := over.cross(along)
				if normal.length_squared() < 1e-14:
					normal = Vector3(0, signf(v.y), 0)  # the two poles
				elif normal.dot(v) < 0.0:
					normal = -normal
				st.set_normal(normal.normalized())
				st.add_vertex(v)
	return st.commit()


static func _skin(colour: Color, faceted := false) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("tint", colour)
	material.set_shader_parameter("faceted", faceted)
	return material


static func _flat(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if colour.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


static func _add(parent: Node3D, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at * MM
	parent.add_child(instance)
	return instance
