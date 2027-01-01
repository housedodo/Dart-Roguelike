## Small things that make the room feel lived in (src/scene/clutter.js): nails,
## cobwebs, rope, posters, drying herbs, sacks and straw.
extends "res://scene/props.gd"

const Merge := preload("res://scene/merge.gd")

const IRON := Color("4a423c")


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 501
	_nails()
	_cobwebs(rng)

	# A coil of rope and a horseshoe beside the board.
	for i in 3:
		ring(0.11 - i * 0.012, 0.012, Color("b09060"), -0.88, 1.5 - i * 0.012, -0.02 + i * 0.014).rotation.x = PI / 2.0
	box(0.025, 0.08, 0.04, IRON, -0.88, 1.62, -0.02)
	ring(0.07, 0.014, IRON, 0.9, 1.45, -0.02).rotation.x = PI / 2.0

	for poster in [["WANTED", -0.92, 1.9, -0.025, 0.0], ["DARTS", 0.93, 1.93, -0.025, 0.0],
			["ALE", -2.94, 1.75, 1.0, PI / 2.0], ["REWARD", -0.95, 1.7, 5.94, PI]]:
		_poster(poster[0], Vector3(poster[1], poster[2], poster[3]), poster[4], rng)

	# Herbs and onions drying from the beams.
	var greens := [Color("5a6a34"), Color("6a6030"), Color("7a5a3a")]
	for at in [Vector2(-1.5, 2.0), Vector2(-1.5, 2.25), Vector2(1.5, 4.2), Vector2(1.5, 4.4), Vector2(0.8, 4.7)]:
		box(0.004, 0.28, 0.004, Color("6a5a40"), at.x, 2.74, at.y)
		for i in 7:
			var leaf := cyl(0.0, 0.035, 0.14, 4, greens[i % 3], at.x + rng.randf_range(-0.035, 0.035),
				2.54 + rng.randf() * 0.06, at.y + rng.randf_range(-0.035, 0.035))
			leaf.rotation = Vector3(PI + rng.randf_range(-0.3, 0.3), 0.0, rng.randf_range(-0.3, 0.3))

	var sack := Color("a89064")
	for spec in [Vector3(2.6, 0.9, 1.0), Vector3(2.75, 1.0, 0.75), Vector3(-2.65, 5.0, 0.9)]:
		var s: float = spec.z
		ball(0.19 * s, sack, spec.x, 0.16 * s, spec.y).scale = Vector3(1.0, 0.95, 0.9)
		cyl(0.05 * s, 0.08 * s, 0.09 * s, 6, sack, spec.x, 0.36 * s, spec.y)

	# Straw on the floor.
	var straw := [Color("a8883c"), Color("8a6a30")]
	for i in 140:
		var piece := box(0.06 + rng.randf() * 0.06, 0.003, 0.006, straw[i % 2],
			rng.randf_range(-2.8, 2.8), 0.008, 0.3 + rng.randf() * 5.5)
		piece.rotation.y = rng.randf() * PI
	# Small things on the tables.
	for at in [Vector2(1.15, 4.35)]:
		cyl(0.09, 0.09, 0.012, 10, Color("b8b0a0"), at.x - 0.18, 0.776, at.y + 0.14)
		ball(0.04, Color("b8783c"), at.x - 0.18, 0.8, at.y + 0.14)
		box(0.14, 0.006, 0.012, Color("c8c4b8"), at.x + 0.08, 0.773, at.y - 0.24)
	Merge.merge(self)


func _nails() -> void:
	var nail := Color("8a7a66")
	for i in 25:
		for y in [2.16, 1.3]:
			box(0.014, 0.014, 0.01, nail, -2.9 + i * 0.24, y, -0.012)
	for x in [-1.6, -0.71, 0.71, 1.6]:
		for i in 13:
			box(0.014, 0.014, 0.01, nail, x, 0.2 + i * 0.22, -0.028)


## Thin lines strung across the ceiling corners.
func _cobwebs(rng: RandomNumberGenerator) -> void:
	var lines := ImmediateMesh.new()
	lines.surface_begin(Mesh.PRIMITIVE_LINES)
	for corner in [[-2.9, 0.0, 1.0, 1.0], [2.9, 0.0, -1.0, 1.0], [-2.9, 5.9, 1.0, -1.0], [2.9, 5.9, -1.0, -1.0]]:
		var at := Vector3(corner[0], 2.95, corner[1])
		var sx: float = corner[2]
		var sz: float = corner[3]
		var spokes := [Vector3(0.55 * sx, 0, 0), Vector3(0, -0.5, 0), Vector3(0, 0, 0.55 * sz),
			Vector3(0.34 * sx, -0.3, 0.1 * sz), Vector3(0.1 * sx, -0.3, 0.34 * sz)]
		for spoke in spokes:
			lines.surface_add_vertex(at)
			lines.surface_add_vertex(at + spoke)
		for k in [0.35, 0.65, 0.9]:
			for i in spokes.size():
				lines.surface_add_vertex(at + spokes[i] * k)
				lines.surface_add_vertex(at + spokes[(i + 1) % spokes.size()] * k * (0.9 + rng.randf() * 0.15))
	lines.surface_end()
	part(lines, Color(0.6, 0.58, 0.53, 0.22), Vector3.ZERO, null, true)


func _poster(title: String, at: Vector3, turn: float, rng: RandomNumberGenerator) -> void:
	var paper := pivot(at.x, at.y, at.z)
	paper.rotation = Vector3(0.0, turn, rng.randf_range(-0.07, 0.07))
	box(0.2, 0.26, 0.006, Color("d8c394"), 0.0, 0.0, 0.0, paper)
	lettering(title, 0.042, Color("3a2416"), 0.0, 0.095, 0.005, 0.0, paper)
	box(0.07, 0.07, 0.008, Color("3a2416"), 0.0, 0.025, 0.0, paper)
	for i in 5:
		box(0.1 + rng.randf() * 0.045, 0.006, 0.008, Color("6a4a30"), -0.005, -0.04 - i * 0.016, 0.0, paper)
