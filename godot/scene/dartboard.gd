## Carved Tiles board (design E in src/scene/board-designs.js), built from the
## same geometry the rules use, so what you see is what scores. Faces +z, with
## the bull at the node's origin.
extends Node3D

const Board := preload("res://game/board.gd")
const Chalkboard := preload("res://scene/chalkboard.gd")

const MM := 0.001
const STEP := TAU / 20.0
# Heights above the board body, and bed shaping, in millimetres.
const SINGLE := 9.0
const SPECIAL := 13.0
const BULL := 15.0
const BEVEL := 2.0
const GAP := 1.3
const SIDES := 3          # straight edges per sector
const BACKBOARD_Z := -0.044

var _geometry := {}
var _spot: Node3D
var _target: Node3D
var _barred: Node3D
var _barred_numbers := []
var _mark := StandardMaterial3D.new()
var _glow := StandardMaterial3D.new()
var _clock := 0.0


func _init() -> void:
	# Blue: nothing else on the board is, so it shows on every colour of bed.
	_glow.albedo_color = Color("3fd8ff")
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	# White: the next dart of the finish.
	_mark.albedo_color = Color("ffffff")
	_mark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mark.cull_mode = BaseMaterial3D.CULL_DISABLED


func _process(delta: float) -> void:
	_clock += delta
	_glow.albedo_color.a = 0.65 + 0.35 * absf(sin(_clock * 6.0))
	_mark.albedo_color.a = 0.25 + 0.4 * absf(sin(_clock * 3.0))


## Light up one bed, or none.
func set_flash(bed: Dictionary) -> void:
	_light(_spot, _glow, bed, 0.0)


## Mark the bed to throw at next, or none.
func set_target(bed: Dictionary) -> void:
	_light(_target, _mark, bed, 0.6)


func _light(node: Node3D, material: Material, bed: Dictionary, lift: float) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
	if bed.is_empty():
		return
	var g := _geometry
	if bed.ring == "bull":
		_glow_slice(0.0, g.bull, 0.0, TAU, BULL + 3.0 + lift, node, material)
		return
	if bed.ring == "outer_bull":
		_glow_slice(g.bull, g.outer_bull, 0.0, TAU, BULL + lift, node, material)
		return
	var start: float = PI / 2.0 - Board.SECTORS.find(bed.number) * STEP - STEP / 2.0
	match bed.ring:
		"treble":
			_glow_slice(g.treble_in, g.treble_out, start, STEP, SPECIAL + lift, node, material)
		"double":
			_glow_slice(g.double_in, g.double_out, start, STEP, SPECIAL + lift, node, material)
		_:
			_glow_slice(g.outer_bull, g.treble_in, start, STEP, SINGLE + lift, node, material)
			_glow_slice(g.treble_out, g.double_in, start, STEP, SINGLE + lift, node, material)


## A flat piece of ring just in front of the tiles. Angles run anticlockwise
## from 3 o'clock.
func _glow_slice(inner: float, outer: float, start: float, arc: float, height: float,
		node: Node3D, material: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := maxi(6, ceili(arc / TAU * 24.0))
	var z := height + 1.0
	for k in steps:
		var a := Vector3(cos(start + arc * k / steps), sin(start + arc * k / steps), 0.0)
		var b := Vector3(cos(start + arc * (k + 1) / steps), sin(start + arc * (k + 1) / steps), 0.0)
		for point in [a * inner, a * outer, b * outer, a * inner, b * outer, b * inner]:
			st.add_vertex((point + Vector3(0.0, 0.0, z)) * MM)
	var instance := MeshInstance3D.new()
	instance.mesh = st.commit()
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(instance)


## Shade the wedges that do not count.
func set_barred(numbers: Array) -> void:
	_barred_numbers = numbers
	_shade_barred()


func _shade_barred() -> void:
	for child in _barred.get_children():
		_barred.remove_child(child)
		child.queue_free()
	var g := _geometry
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.cull_mode = BaseMaterial3D.CULL_DISABLED
	shade.albedo_color = Color(0.22, 0.24, 0.3, 0.8)
	for number in _barred_numbers:
		var start: float = PI / 2.0 - Board.SECTORS.find(number) * STEP - STEP / 2.0
		_glow_slice(g.outer_bull, g.double_out, start, STEP, SPECIAL + 0.3, _barred, shade)


func set_geometry(g: Dictionary) -> void:
	_geometry = g
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_spot = Node3D.new()
	add_child(_spot)
	_target = Node3D.new()
	add_child(_target)
	_barred = Node3D.new()
	add_child(_barred)
	_shade_barred()
	var s: float = g.double_out / 170.0
	var cream := _material(Color("e4cf9c"))
	var black := _material(Color("1d1714"))
	var red := _material(Color("c23526"))
	var green := _material(Color("1c844c"))

	for i in 20:
		var single := black if i % 2 == 0 else cream
		var special := red if i % 2 == 0 else green
		_bed(g.outer_bull, g.treble_in, i, SINGLE, single)
		_bed(g.treble_in, g.treble_out, i, SPECIAL, special)
		_bed(g.treble_out, g.double_in, i, SINGLE, single)
		_bed(g.double_in, g.double_out, i, SPECIAL, special)
	_disc(g.outer_bull, 0.0, BULL, green, 24)
	_disc(g.bull, 0.0, BULL + 3.0, red, 24)
	_disc(225.0 * s, -44.0, 0.0, _material(Color("15100d")), 30)

	var rim := TorusMesh.new()
	rim.inner_radius = 215.0 * s * MM
	rim.outer_radius = 227.0 * s * MM
	rim.rings = 30
	rim.ring_segments = 6
	_add(rim, _material(Color("3a2c20"))).rotation.x = PI / 2.0

	var ink := _material(Color("f5e6c8"))
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 20:
		_number(str(Board.SECTORS[i]), i * STEP, 190.0 * s, 4.4 * s, ink)


## 3x5 digits, one raised block per pixel: they stay legible at game size,
## where a font turns to mush.
func _number(text: String, angle: float, radius: float, pixel: float, ink: Material) -> void:
	var block := BoxMesh.new()
	block.size = Vector3(pixel, pixel, 3.0) * MM
	var columns := text.length() * 4 - 1
	var centre := Vector3(sin(angle) * radius, cos(angle) * radius, 1.5)
	for i in text.length():
		var glyph: String = Chalkboard.GLYPHS[text[i]]
		for cell in 15:
			if glyph[cell] == "1":
				var x := (i * 4 + cell % 3 - (columns - 1) / 2.0) * pixel
				var y := (2 - cell / 3) * pixel
				_add(block, ink).position = (centre + Vector3(x, y, 0.0)) * MM


## How far forward the surface is at a point (millimetres from the bull), so
## darts stick into the tiles, the number band or the backboard behind.
func surface_z(x: float, y: float) -> float:
	var r := sqrt(x * x + y * y)
	var g := _geometry
	if r > 225.0 * g.double_out / 170.0:
		return BACKBOARD_Z
	if r > g.double_out:
		return 0.0
	if r <= g.bull:
		return (BULL + 3.0) * MM
	if r <= g.outer_bull:
		return BULL * MM
	var special: bool = (r >= g.treble_in and r <= g.treble_out) or r >= g.double_in
	return (SPECIAL if special else SINGLE) * MM


func _material(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.9
	return material


func _add(mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	add_child(instance)
	return instance


func _disc(radius: float, back: float, front: float, material: Material, sides: int) -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = radius * MM
	disc.bottom_radius = radius * MM
	disc.height = (front - back) * MM
	disc.radial_segments = sides
	disc.rings = 0
	var instance := _add(disc, material)
	instance.rotation.x = PI / 2.0
	instance.position.z = (front + back) / 2.0 * MM


## The outline of one bed at depth z, pulled in from its edges by `margin`.
func _outline(inner: float, outer: float, index: int, margin: float, z: float) -> PackedVector3Array:
	var centre := PI / 2.0 - index * STEP  # 12 o'clock, clockwise
	var points := PackedVector3Array()
	for edge in [[outer - margin, false], [inner + margin, true]]:
		var r: float = edge[0]
		var inset := minf(STEP * 0.4, margin / r)
		for step in SIDES + 1:
			var k: int = SIDES - step if edge[1] else step
			var angle := centre - STEP / 2.0 + STEP * k / SIDES
			if k == 0:
				angle += inset
			elif k == SIDES:
				angle -= inset
			points.append(Vector3(cos(angle) * r, sin(angle) * r, z) * MM)
	return points


## One bevelled tile: a flat top, a sloped edge and straight sides.
func _bed(inner: float, outer: float, index: int, height: float, material: Material) -> void:
	var top := _outline(inner, outer, index, GAP / 2.0 + BEVEL, height)
	var shoulder := _outline(inner, outer, index, GAP / 2.0, height - BEVEL)
	var foot := _outline(inner, outer, index, GAP / 2.0, 0.0)
	var middle := Vector3.ZERO
	for point in top:
		middle += point / top.size()

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := top.size()
	# The top is a strip between the outer and inner arcs.
	for k in SIDES:
		var a := k
		var b := k + 1
		var c := count - 2 - k
		var d := count - 1 - k
		_triangle(st, top[a], top[b], top[c], Vector3.BACK)
		_triangle(st, top[a], top[c], top[d], Vector3.BACK)
	for i in count:
		var j := (i + 1) % count
		var out := (shoulder[i] + shoulder[j]) / 2.0 - middle
		out.z = 0.0
		var slope := out.normalized() + Vector3.BACK
		_triangle(st, top[i], top[j], shoulder[j], slope)
		_triangle(st, top[i], shoulder[j], shoulder[i], slope)
		_triangle(st, shoulder[i], shoulder[j], foot[j], out)
		_triangle(st, shoulder[i], foot[j], foot[i], out)
	_add(st.commit(), material)


## Flat-shaded triangle facing `outward`. Godot's front faces wind clockwise.
func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
	var normal := (b - a).cross(c - a).normalized()
	if normal.dot(outward) > 0.0:
		var swap := b
		b = c
		c = swap
	else:
		normal = -normal
	for point in [a, b, c]:
		st.set_normal(normal)
		st.add_vertex(point)
