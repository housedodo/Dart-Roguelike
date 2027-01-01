## The prize booth: a hatch in the right wall with a slatted door that rolls up,
## and behind it a short fairground hallway with the prize board at its end.
## The hallway runs towards +x from the wall.
extends Node3D

const Surfaces := preload("res://scene/surfaces.gd")
const Merge := preload("res://scene/merge.gd")

const Z := 3.7
const WALL := 3.0
const END := 5.36      # the back of the hallway
const WIDTH := 1.5     # of the hallway
const HATCH := 1.2     # of the opening
const SILL := 1.31
const LINTEL := 2.17
const ROLL := 0.6      # seconds to open

var open := 0.0        # 0 shut, 1 rolled up
var _wanted := 0.0
var _slats: Array[Node3D] = []


func _ready() -> void:
	var length := END - WALL
	var middle := WALL + length / 2.0
	# Floor, ceiling and back.
	_box(length, 0.06, WIDTH, "3e2414", Vector3(middle, -0.03, Z))
	_box(length, 0.06, WIDTH, "2b1a10", Vector3(middle, 2.63, Z))
	_box(0.06, 2.6, WIDTH, "2a1830", Vector3(END + 0.03, 1.3, Z))
	# Striped tent canvas down both sides, with a timber frame every so often.
	for side in [-1.0, 1.0]:
		var at: float = Z + side * (WIDTH / 2.0 + 0.03)
		for i in 12:
			_box(length / 12.0, 2.6, 0.06, "d9c49a" if i % 2 else "8c2a24",
				Vector3(WALL + (i + 0.5) * length / 12.0, 1.3, at))
		for x in [WALL + 0.75, WALL + 1.55]:
			_box(0.07, 2.6, 0.05, "4a2a18", Vector3(x, 1.3, Z + side * (WIDTH / 2.0 - 0.02)))
			_box(0.07, 0.09, 0.07, "ffc45a", Vector3(x - 0.05, 2.02, Z + side * (WIDTH / 2.0 - 0.09)), true)
	# Bunting across the hallway.
	var flags := ["c23526", "e0a020", "2f6fa8", "1c844c"]
	for x in [WALL + 0.75, WALL + 1.55]:
		for i in 9:
			var z := Z - WIDTH / 2.0 + (i + 0.5) * WIDTH / 9.0
			_box(0.01, 0.06, 0.05, flags[i % 4], Vector3(x, 2.4 - sin((i + 0.5) / 9.0 * PI) * 0.07, z))
	for spot in [[WALL + 0.5, 0.7], [WALL + 1.7, 0.9]]:
		var light := OmniLight3D.new()
		light.position = Vector3(spot[0], 2.35, Z)
		light.light_color = Color("ffc070")
		light.light_energy = spot[1]
		light.omni_range = 2.2
		add_child(light)
	# The hatch's frame on the room side, a counter ledge and the roller.
	for side in [-1.0, 1.0]:
		_box(0.08, LINTEL - SILL + 0.1, 0.07, "6a3d22", Vector3(WALL - 0.04, (SILL + LINTEL) / 2.0, Z + side * (HATCH / 2.0 + 0.035)))
	_box(0.16, 0.05, HATCH + 0.22, "7c4d2b", Vector3(WALL - 0.08, SILL - 0.025, Z))
	_box(0.11, 0.12, HATCH + 0.16, "4a2a18", Vector3(WALL - 0.055, LINTEL + 0.06, Z))
	var sign_back := _box(0.02, 0.2, 0.72, "3b2312", Vector3(WALL - 0.02, 2.42, Z))
	var label := Label3D.new()
	label.text = "PRIZES"
	label.font_size = 64
	label.pixel_size = 0.0017
	label.outline_size = 7
	label.outline_modulate = Color("f2c14e")
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.modulate = Color("f2c14e")
	label.position = sign_back.position + Vector3(-0.012, 0.0, 0.0)
	label.rotation.y = -PI / 2.0
	add_child(label)
	Merge.merge(self)

	# The door is added after merging, as it moves.
	var count := 7
	var each := (LINTEL - SILL) / count
	for i in count:
		var slat := Node3D.new()
		slat.position = Vector3(WALL - 0.035, SILL + (i + 0.5) * each, Z)
		add_child(slat)
		_box(0.025, each - 0.008, HATCH, "1c5a3a" if i % 2 else "236b46", Vector3.ZERO, false, slat)
		if i == 0:
			_box(0.03, 0.025, 0.16, "c79a3b", Vector3(-0.025, 0.0, 0.0), false, slat)
		_slats.append(slat)


## Roll the door up or let it down.
func set_open(up: bool) -> void:
	_wanted = 1.0 if up else 0.0


func animate(delta: float) -> void:
	open = move_toward(open, _wanted, delta / ROLL)
	var rise := smoothstep(0.0, 1.0, open) * (LINTEL - SILL)
	var each := (LINTEL - SILL) / _slats.size()
	for i in _slats.size():
		var y: float = SILL + (i + 0.5) * each + rise
		_slats[i].position.y = y
		_slats[i].visible = y < LINTEL  # the rest is round the roller


func _box(w: float, h: float, d: float, colour: String, at: Vector3, glows := false,
		parent: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(w, h, d)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = Surfaces.material(Color(colour), glows)
	instance.position = at
	(parent if parent else self).add_child(instance)
	return instance
