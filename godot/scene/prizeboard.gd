## The prize board: balloons (common), corks (uncommon) and beer mats (rare),
## each the size of what you have to hit. Faces +z, middle at the origin.
extends Node3D

const Prizes := preload("res://game/prizes.gd")

const MM := 0.001
const W := 380.0
const H := 280.0
const BALLOONS := ["c23526", "2f6fa8", "1c844c", "8a3f86", "e0a020", "d8508a"]

var _hung: Node3D
var _materials := {}


func _ready() -> void:
	# A striped fairground cloth in a wooden frame.
	for i in 8:
		_box(Vector3(W / 8.0, H, 8.0), Vector3(-W / 2.0 + (i + 0.5) * W / 8.0, 0.0, -6.0),
			"d9c49a" if i % 2 else "8c2a24")
	for side in [-1.0, 1.0]:
		_box(Vector3(W + 40.0, 20.0, 30.0), Vector3(0.0, side * (H / 2.0 + 8.0), -2.0), "6a3d22")
		_box(Vector3(20.0, H + 36.0, 30.0), Vector3(side * (W / 2.0 + 8.0), 0.0, -2.0), "6a3d22")
	_hung = Node3D.new()
	add_child(_hung)


## How far forward the surface is at a point, so darts stick where they land.
func surface_z(board: Array, x: float, y: float) -> float:
	return (22.0 if Prizes.peg_at(board, x, y) >= 0 else 0.0) * MM


func set_prizes(board: Array) -> void:
	for child in _hung.get_children():
		_hung.remove_child(child)
		child.queue_free()
	for i in board.size():
		var prize: Dictionary = board[i]
		var at := Vector3(prize.x, prize.y, 0.0)
		_box(Vector3(5.0, 5.0, 8.0), at, "c79a3b", _hung)  # the peg
		if not prize.id:
			continue
		var r: float = Prizes.RADIUS[prize.rarity]
		if prize.mystery:
			_balloon(r, "17131c", at)
			var mark := Label3D.new()
			mark.text = "?"
			mark.font_size = 48
			mark.pixel_size = 0.0003
			mark.modulate = Color("f2c14e")
			mark.position = (at + Vector3(0, 0, 17)) * MM
			_hung.add_child(mark)
			continue
		match prize.rarity:
			"common":
				_balloon(r, BALLOONS[i % BALLOONS.size()], at)
			"uncommon":
				_disc(r, 24.0, at + Vector3(0, 0, 10), "b98a52")
				_disc(r * 0.62, 2.0, at + Vector3(0, 0, 23), "7c5530")
			"rare":
				_disc(r, 10.0, at + Vector3(0, 0, 8), "f2c14e")
				_disc(r * 0.6, 2.0, at + Vector3(0, 0, 14), "a8261b")


func _balloon(r: float, colour: String, at: Vector3) -> void:
	var ball := SphereMesh.new()
	ball.radius = r * MM
	ball.height = r * 2.0 * MM
	ball.radial_segments = 10
	ball.rings = 5
	_add(ball, colour, at + Vector3(0, 0, 10), _hung).scale.z = 0.75
	_box(Vector3(r * 0.25, r * 0.28, r * 0.25), at + Vector3(0, -r * 1.07, 10), colour, _hung)
	_box(Vector3(r * 0.25, r * 0.4, 2.0), at + Vector3(-r * 0.4, r * 0.35, 10 + r * 0.7), "f5e6c8", _hung)


func _disc(radius: float, depth: float, at: Vector3, colour: String) -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = radius * MM
	disc.bottom_radius = radius * MM
	disc.height = depth * MM
	disc.radial_segments = 14
	disc.rings = 0
	_add(disc, colour, at, _hung).rotation.x = PI / 2.0


func _box(size: Vector3, at: Vector3, colour: String, parent: Node3D = null) -> void:
	var box := BoxMesh.new()
	box.size = size * MM
	_add(box, colour, at, parent)


func _add(mesh: Mesh, colour: String, at: Vector3, parent: Node3D = null) -> MeshInstance3D:
	if not _materials.has(colour):
		var made := StandardMaterial3D.new()
		made.albedo_color = Color(colour)
		made.roughness = 0.8
		# A little self-light, so prizes read in the shadows.
		made.emission_enabled = true
		made.emission = Color(colour) * 0.18
		_materials[colour] = made
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _materials[colour]
	instance.position = at * MM
	(parent if parent else self).add_child(instance)
	return instance
