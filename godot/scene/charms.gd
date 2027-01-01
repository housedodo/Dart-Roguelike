## Lucky charms on the shelf under the board, three at most. Each hops when it
## does its work.
extends Node3D

const Parts := preload("res://scene/parts.gd")

const TOP := 1.73 - 0.325  # the shelf
const AT := [0.015, 0.068, 0.121]

var _shown := {}  # id -> Node3D
var _materials := {}


func set_charms(ids: Array) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_shown = {}
	for i in mini(ids.size(), AT.size()):
		var charm := Node3D.new()
		charm.position = Vector3(AT[i], TOP, 0.045)
		add_child(charm)
		_shown[ids[i]] = charm
		_build(charm, ids[i])


func jump(id: String) -> void:
	var charm: Node3D = _shown.get(id)
	if not charm:
		return
	var tween := charm.create_tween()
	for height in [0.055, 0.025]:
		tween.tween_property(charm, "position:y", TOP + height, 0.13).set_ease(Tween.EASE_OUT)
		tween.tween_property(charm, "position:y", TOP, 0.13).set_ease(Tween.EASE_IN)


func _build(charm: Node3D, id: String) -> void:
	var c: String = Parts.COLOURS[id]
	match id:
		"spareDarts":  # a little bundle of flights
			for i in 3:
				var x := (i - 1) * 0.011
				_box(charm, Vector3(0.004, 0.044, 0.004), Vector3(x, 0.022, 0), "c79a3b")
				_box(charm, Vector3(0.013, 0.017, 0.003), Vector3(x, 0.045, 0), c)
		"softLanding":  # a folded bar towel
			_box(charm, Vector3(0.042, 0.018, 0.032), Vector3(0, 0.009, 0), c)
			_box(charm, Vector3(0.036, 0.014, 0.028), Vector3(0.002, 0.025, 0), "c23526")
		"masterKey":
			_disc(charm, 0.015, 0.006, Vector3(0, 0.048, 0), c, true)
			_disc(charm, 0.006, 0.008, Vector3(0, 0.048, 0), "3a2414", true)
			_box(charm, Vector3(0.007, 0.036, 0.006), Vector3(0, 0.018, 0), c)
			_box(charm, Vector3(0.012, 0.007, 0.006), Vector3(0.008, 0.007, 0), c)
		"coinPurse", "heavyPurse":
			_ball(charm, 0.02, Vector3(0, 0.018, 0), c)
			_disc(charm, 0.007, 0.012, Vector3(0, 0.04, 0), c)
			_disc(charm, 0.012, 0.004, Vector3(0, 0.048, 0), "c79a3b")
		"headStart":  # two sticks of chalk
			_disc(charm, 0.008, 0.052, Vector3(-0.008, 0.026, 0), c)
			_disc(charm, 0.008, 0.032, Vector3(0.012, 0.016, 0), "c0d8ff")


func _box(charm: Node3D, size: Vector3, at: Vector3, colour: String) -> void:
	var box := BoxMesh.new()
	box.size = size
	_add(charm, box, at, colour)


func _ball(charm: Node3D, radius: float, at: Vector3, colour: String) -> void:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 1.8
	ball.radial_segments = 8
	ball.rings = 4
	_add(charm, ball, at, colour)


func _disc(charm: Node3D, radius: float, height: float, at: Vector3, colour: String, facing := false) -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = height
	disc.radial_segments = 10
	disc.rings = 0
	var made := _add(charm, disc, at, colour)
	if facing:
		made.rotation.x = PI / 2.0


func _add(charm: Node3D, mesh: Mesh, at: Vector3, colour: String) -> MeshInstance3D:
	if not _materials.has(colour):
		var made := StandardMaterial3D.new()
		made.albedo_color = Color(colour)
		made.emission_enabled = true
		made.emission = Color(colour) * 0.15
		_materials[colour] = made
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _materials[colour]
	instance.position = at
	charm.add_child(instance)
	return instance
