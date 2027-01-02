## The pub around the board: shell, bar, dart wall, upgrade table, fire, door
## and tables, with what blocks walking and where E does something. A plainer
## take on src/scene/tavern.js. The board face is at z = 0, the floor at y = 0.
extends Node3D

const Dart := preload("res://scene/dart.gd")
const Dartboard := preload("res://scene/dartboard.gd")
const Upgrades := preload("res://game/upgrades.gd")
const Surfaces := preload("res://scene/surfaces.gd")
const Merge := preload("res://scene/merge.gd")
const Fireplace := preload("res://scene/fireplace.gd")
const Booth := preload("res://scene/booth.gd")

## Upper walls, the panelling below them, and the wall behind the board, as
## [texture, colour].
const WALLS := [
	{"name": "Timber and plaster", "upper": ["plaster", "8a6a4a"], "lower": ["wood", "4a2a18"], "board": ["wood", "472816"]},
	{"name": "Red brick", "upper": ["brick", "93442f"], "lower": ["wood", "35190c"], "board": ["brick", "7c3626"]},
	{"name": "Old fieldstone", "upper": ["ashlar", "7a7468"], "lower": ["wood", "4c3620"], "board": ["ashlar", "5e584f"]},
	{"name": "Burgundy parlour", "upper": ["paper", "6e2a34"], "lower": ["wood", "5a2416"], "board": ["paper", "54202c"]},
]

const HALF := 3.0
const BACK := 6.0
const FRONT := -0.09
const TALL := 3.0
const OCHE := 2.37
const OPENING := Vector2(0.96, 0.84)  # window width and height
const OPENING_Y := 1.68
const BACK_WINDOW := -2.2             # x on the back wall
const SIDE_WINDOW := 5.1              # z on the right wall

const DARK := Color("4a2a18")
const MID := Color("6a3d22")
const TABLE := Color("7c4d2b")
const IRON := Color("2e2824")
const BRASS := Color("b08430")
const PLASTER := Color("8a6a4a")
const WAINSCOT := [Color("4a2a18"), Color("432514"), Color("512f1b")]

## Walking limits on the floor, as (x, z).
const BOUNDS := Rect2(-HALF, 0.35, HALF * 2.0, BACK - 0.35)
## Where pressing E does something: centre (x, z) and reach.
const STATIONS := {
	"cat": [Vector2(-2.08, 4.28), 1.15],  # all round her; before the bar, which it overlaps
	"line": [Vector2(0.0, OCHE + 0.2), 0.6],
	"prizes": [Vector2(2.05, 3.7), 0.85],
	"bar": [Vector2(-1.4, 2.9), 1.3],
	"darts": [Vector2(2.4, 1.55), 0.85],
}

var colliders: Array[Rect2] = []
var wall_design := 0
var _upper_wall := StandardMaterial3D.new()
var _lower_wall: Array[StandardMaterial3D] = []
var _board_wall: Array[StandardMaterial3D] = []
var _fire: Node3D
var _flames: Array[MeshInstance3D] = []
var _flickers: Array[Dictionary] = []  # lights that waver


func _ready() -> void:
	_wall_materials()
	_shell()
	_board_corner()
	_bar()
	_dart_wall()
	_upgrade_table()
	_back_wall()
	_furniture()
	_fire = Fireplace.new()
	_fire.position = Vector3(1.85, 0.0, BACK - 0.22)
	add_child(_fire)
	var moving: Array = [_fire]
	moving.append_array(_flames)
	Merge.merge(self, moving)


## `t` is seconds since the room opened.
func animate(t: float) -> void:
	for i in _flames.size():
		_flames[i].scale.y = 1.0 + sin(t * 11.0 + i * 1.7) * 0.18 + sin(t * 23.0 + i) * 0.1
	for entry in _flickers:
		var wave: float = sin(t * entry.speed) + sin(t * entry.speed * 2.3) * 0.75
		entry.light.light_energy = entry.energy * (1.0 + wave * entry.amount)
		# A little sway, so the shadows are never quite still.
		entry.light.position = entry.home + Vector3(sin(t * 1.7), 0.0, cos(t * 2.3)) * entry.sway
	_fire.animate(t)


## Both return the new design's name.
func next_fire() -> String:
	_fire.build(_fire.design + 1)
	return _fire.NAMES[_fire.design]


func next_walls() -> String:
	set_walls(wall_design + 1)
	return WALLS[wall_design].name


func set_walls(index: int) -> void:
	wall_design = posmod(index, WALLS.size())
	var design: Dictionary = WALLS[wall_design]
	_dress(_upper_wall, design.upper, 1.0)
	for i in _lower_wall.size():
		_dress(_lower_wall[i], design.lower, [1.0, 0.9, 1.08][i])
	for i in _board_wall.size():
		_dress(_board_wall[i], design.board, [1.0, 0.9, 1.08, 0.84][i] if design.board[0] == "wood" else 1.0)


func _dress(material: StandardMaterial3D, look: Array, shade: float) -> void:
	var colour := Color(look[1])
	material.albedo_texture = Surfaces.texture(Color(colour.r * shade, colour.g * shade, colour.b * shade), look[0])
	material.uv1_scale = Vector3.ONE / Surfaces.TILE[look[0]]


## The walls have materials of their own, so a design can repaint them.
func _wall_materials() -> void:
	var made: Array[StandardMaterial3D] = []
	for i in 8:
		var material := StandardMaterial3D.new()
		material.roughness = 0.95
		material.uv1_triplanar = true
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		made.append(material)
	_upper_wall = made[0]
	_lower_wall.assign(made.slice(1, 4))
	_board_wall.assign(made.slice(4, 8))
	set_walls(0)


func _add(mesh: Mesh, colour: Color, at: Vector3, glows := false) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = Surfaces.material(colour, glows)
	if glows:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position = at
	add_child(instance)
	return instance


func _box(w: float, h: float, d: float, colour: Color, x: float, y: float, z: float,
		glows := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(w, h, d)
	var piece := _add(mesh, colour, Vector3(x, y, z), glows)
	if not glows and Surfaces.runs_across(w, h, d):
		piece.material_override = Surfaces.material(colour, false, true)
	return piece


func _cyl(top: float, bottom: float, height: float, sides: int, colour: Color,
		x: float, y: float, z: float, glows := false) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 0
	return _add(mesh, colour, Vector3(x, y, z), glows)


func _light(x: float, y: float, z: float, energy: float, reach: float,
		colour := Color("ffa040")) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = Vector3(x, y, z)
	light.light_energy = energy * 0.75
	light.omni_range = reach
	light.light_color = colour
	add_child(light)
	return light


## Makes a light waver: `amount` is how far, `speed` how fast.
func _waver(light: OmniLight3D, amount: float, speed: float, sway := 0.0) -> void:
	_flickers.append({"light": light, "energy": light.light_energy, "amount": amount, "speed": speed,
		"home": light.position, "sway": sway})


func _flame(top: float, radius: float, height: float, colour: Color, x: float, y: float, z: float) -> void:
	_flames.append(_cyl(top, radius, height, 5, colour, x, y, z, true))


func _solid(x: float, z: float, w: float, d: float) -> void:
	colliders.append(Rect2(x - w / 2.0, z - d / 2.0, w, d))


func _sign(text: String, x: float, y: float, z: float, turn: float) -> void:
	var back := _box(0.72, 0.2, 0.02, Color("3b2312"), x, y, z)
	back.rotation.y = turn
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = 0.0017
	label.outline_size = 7  # thicker strokes survive the pixel pass
	label.outline_modulate = Color("f2c14e")
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.modulate = Color("f2c14e")
	label.position = back.position + Vector3(sin(turn), 0.0, cos(turn)) * 0.012
	label.rotation.y = turn
	add_child(label)


func _candle(x: float, y: float, z: float) -> void:
	_cyl(0.018, 0.022, 0.08, 6, Color("e8d6ab"), x, y + 0.04, z)
	_flame(0.0, 0.014, 0.046, Color("ffd36b"), x, y + 0.103, z)


func _barrel(x: float, y: float, z: float, r := 0.26, h := 0.62) -> void:
	_cyl(r, r * 0.84, h / 2.0, 10, MID, x, y + h / 4.0, z)
	_cyl(r * 0.84, r, h / 2.0, 10, MID, x, y - h / 4.0, z)
	for hoop in [[0.95, h * 0.34], [0.95, -h * 0.34], [1.02, 0.0]]:
		_cyl(r * hoop[0], r * hoop[0], 0.035, 10, IRON, x, y + hoop[1], z)


func _stool(x: float, z: float, height := 0.5) -> void:
	_cyl(0.15, 0.15, 0.05, 8, TABLE, x, height, z)
	for i in 3:
		var a := i * 2.09 + x
		_box(0.035, height, 0.035, DARK, x + cos(a) * 0.09, height / 2.0, z + sin(a) * 0.09)
	_solid(x, z, 0.26, 0.26)


func _shell() -> void:
	var length := BACK - FRONT
	var middle := (BACK + FRONT) / 2.0
	var planks := [Color("3e2414"), Color("45291a"), Color("38200f"), Color("4b2e1a")]
	for i in 30:
		_box(0.198, 0.06, length, planks[(i * 7) % 4], -HALF + 0.1 + i * 0.2, -0.03, middle)
	_box(HALF * 2.0, 0.06, length, Color("2b1a10"), 0.0, TALL + 0.03, middle)
	for z in [1.1, 2.9, 4.7]:
		_box(HALF * 2.0, 0.14, 0.16, DARK, 0.0, TALL - 0.07, z)

	# Side and back walls: wooden wainscot below, old plaster above.
	for side in [-1.0, 1.0]:
		# The right wall has a window, and the hatch to the prize booth.
		if side > 0.0:
			var slab := func(at: float, y: float, w: float, h: float):
				_box(0.08, h, w, PLASTER, HALF + 0.04, y, at).material_override = _upper_wall
			var left := Booth.Z - Booth.HATCH / 2.0
			var right := Booth.Z + Booth.HATCH / 2.0
			slab.call((FRONT + left) / 2.0, TALL / 2.0, left - FRONT, TALL)
			slab.call(Booth.Z, Booth.SILL / 2.0, Booth.HATCH, Booth.SILL)
			slab.call(Booth.Z, (Booth.LINTEL + TALL) / 2.0, Booth.HATCH, TALL - Booth.LINTEL)
			_holed_wall(right, BACK, SIDE_WINDOW, slab)
		else:
			_box(0.08, TALL, length, PLASTER, -HALF - 0.04, TALL / 2.0, middle).material_override = _upper_wall
		_box(0.07, 0.07, length, MID, side * (HALF - 0.03), 1.12, middle)
		for i in roundi(length / 0.15):
			_box(0.03, 1.1, 0.148, DARK, side * (HALF - 0.015), 0.55, FRONT + 0.075 + i * 0.15) \
				.material_override = _lower_wall[(i * 5) % 3]
		for i in 5:
			_box(0.07, TALL, 0.11, DARK, side * (HALF - 0.025), TALL / 2.0, FRONT + 0.06 + i * (length - 0.12) / 4.0)
	_holed_wall(-HALF, HALF, BACK_WINDOW, func(at: float, y: float, w: float, h: float):
		_box(w, h, 0.08, PLASTER, at, y, BACK + 0.04).material_override = _upper_wall)
	_window(BACK_WINDOW, BACK, PI)
	_window(HALF, SIDE_WINDOW, -PI / 2.0)
	_box(HALF * 2.0, 0.07, 0.07, MID, 0.0, 1.12, BACK - 0.03)
	for i in 40:
		_box(0.148, 1.1, 0.03, DARK, -HALF + 0.075 + i * 0.15, 0.55, BACK - 0.015) \
			.material_override = _lower_wall[(i * 5) % 3]


## Plaster from `from` to `to` along a wall, leaving a window centred on `hole`.
## `piece` is called with each slab's centre along the wall, height, width and
## thickness upwards.
func _holed_wall(from: float, to: float, hole: float, piece: Callable) -> void:
	var left := hole - OPENING.x / 2.0
	var right := hole + OPENING.x / 2.0
	var sill := OPENING_Y - OPENING.y / 2.0
	var lintel := OPENING_Y + OPENING.y / 2.0
	piece.call((from + left) / 2.0, TALL / 2.0, left - from, TALL)
	piece.call((right + to) / 2.0, TALL / 2.0, to - right, TALL)
	piece.call(hole, sill / 2.0, OPENING.x, sill)
	piece.call(hole, (lintel + TALL) / 2.0, OPENING.x, TALL - lintel)


## A wooden window frame with a cross of glazing bars.
func _window(x: float, z: float, turn: float) -> void:
	var frame := Node3D.new()
	frame.position = Vector3(x, OPENING_Y, z)
	frame.rotation.y = turn
	add_child(frame)
	var w := OPENING.x
	var h := OPENING.y
	# width, height, x, y, depth: lintel, sill, sides and glazing bars
	for bar in [[w + 0.14, 0.07, 0.0, h / 2.0, 0.14], [w + 0.22, 0.07, 0.0, -h / 2.0, 0.22],
			[0.07, h, -w / 2.0, 0.0, 0.14], [0.07, h, w / 2.0, 0.0, 0.14],
			[0.035, h, 0.0, 0.0, 0.04], [w, 0.035, 0.0, 0.04, 0.04]]:
		var piece := _box(bar[0], bar[1], bar[4], MID, bar[2], bar[3], 0.0)
		piece.reparent(frame, false)


## The wall the board hangs on, and the throwing lane in front of it.
func _board_corner() -> void:
	for i in 50:
		_box(0.12, TALL, 0.04, DARK, -2.94 + i * 0.12, TALL / 2.0, FRONT - 0.002) \
			.material_override = _board_wall[(i * 7) % 4]
	for x in [-0.71, 0.71, -1.6, 1.6, -2.94, 2.94]:
		_box(0.075, TALL, 0.06, MID, x, TALL / 2.0, -0.06)
	_box(6.0, 0.07, 0.07, MID, 0.0, 2.16, -0.05)
	_box(6.0, 0.045, 0.05, MID, 0.0, 1.3, -0.06)
	# Green felt backboard in a wooden frame.
	_box(0.6, 0.6, 0.026, Color("1c5a3a"), 0.0, 1.745, Dartboard.BACKBOARD_Z - 0.013)
	for y in [2.057, 1.433]:
		_box(0.65, 0.028, 0.048, MID, 0.0, y, -0.046)
	for x in [-0.312, 0.312]:
		_box(0.028, 0.65, 0.05, MID, x, 1.745, -0.045)

	_box(1.1, 0.008, 2.3, Color("5a2620"), 0.0, 0.004, 1.35)
	for x in [-0.5, 0.5]:
		_box(0.04, 0.01, 2.3, Color("9a7a3a"), x, 0.005, 1.35)
	_box(1.0, 0.03, 0.06, BRASS, 0.0, 0.015, OCHE + 0.14)  # the oche

	for x in [-2.25, 2.25]:
		_box(0.07, 0.09, 0.07, Color("ffb845"), x, 1.93, FRONT + 0.21, true)
		_waver(_light(x, 1.9, FRONT + 0.4, 0.5, 2.6), 0.05, 7.0 + x)
		_box(0.8, 0.06, 0.26, TABLE, x, 0.46, 0.14)  # bench underneath
		for dx in [-0.33, 0.33]:
			_box(0.07, 0.44, 0.22, DARK, x + dx, 0.22, 0.14)
		_solid(x, 0.14, 0.8, 0.26)
	for x in [-0.68, 0.74]:
		_barrel(x, 0.31, 0.16, 0.2, 0.62)


func _bar() -> void:
	var bar_z := 2.9
	for i in 20:
		_box(0.09, 1.04, 0.156, WAINSCOT[(i * 2) % 3], -1.98, 0.52, bar_z - 1.422 + i * 0.156)
	_box(0.44, 0.07, 3.24, TABLE, -2.08, 1.08, bar_z)
	_box(0.06, 0.06, 3.2, BRASS, -1.89, 0.16, bar_z)
	_solid(-2.5, bar_z, 1.2, 3.25)
	var glass := [Color("7a1f28"), Color("1f6b3e"), Color("8a5a1c"), Color("2f4a6a"), Color("5a2f60")]
	for y in [1.35, 1.75, 2.15]:
		_box(0.22, 0.04, 2.6, TABLE, -2.86, y, bar_z)
		for i in 15:
			var colour: Color = glass[(i * 3 + int(y * 10.0)) % glass.size()]
			var z := bar_z - 1.2 + i * 0.17
			_cyl(0.035, 0.037, 0.13, 7, colour, -2.86, y + 0.085, z)
			_cyl(0.012, 0.012, 0.08, 6, colour, -2.86, y + 0.19, z)
	_candle(-2.05, 1.115, bar_z - 1.5)
	for z in [bar_z - 0.9, bar_z, bar_z + 0.9]:
		_stool(-1.6, z, 0.66)
	_sign("THE BAR", -2.86, 2.55, bar_z, PI / 2.0)
	_light(-2.25, 2.35, bar_z, 0.9, 3.2)


## Six of the parts for sale, two of each kind, each shown on a dart on two pegs.
func _dart_wall() -> void:
	var dart_z := 1.55
	_box(0.06, 1.0, 1.3, MID, 2.92, 1.55, dart_z)
	_box(0.04, 0.9, 1.2, Color("1c5a3a"), 2.885, 1.55, dart_z)
	for i in 6:
		var y := 1.84 - (i / 2) * 0.28
		var z := dart_z - 0.3 + (i % 2) * 0.6
		for dz in [-0.17, 0.14]:
			_box(0.06, 0.018, 0.018, BRASS, 2.85, y - 0.03, z + dz)
		var row: Array = Upgrades.PARTS.keys().filter(func(p):
			return Upgrades.PARTS[p].slot == Upgrades.PART_SLOTS[i / 2] and Upgrades.PARTS[p].price > 0)
		var id: String = row[i % 2]
		var dart := Dart.create({Upgrades.PARTS[id].slot: id})
		dart.scale = Vector3.ONE * 2.7
		dart.position = Vector3(2.8, y, z - 0.24)
		add_child(dart)
	_sign("PARTS", 2.9, 2.25, dart_z, -PI / 2.0)
	_light(2.35, 2.2, dart_z, 0.65, 2.6, Color("ffc070"))
	_solid(2.9, dart_z, 0.2, 1.3)


func _upgrade_table() -> void:
	var z := 3.7
	_box(0.6, 0.06, 1.3, TABLE, 2.62, 0.84, z)
	for leg in [Vector2(-0.24, -0.58), Vector2(0.24, -0.58), Vector2(-0.24, 0.58), Vector2(0.24, 0.58)]:
		_box(0.07, 0.82, 0.07, DARK, 2.62 + leg.x, 0.41, z + leg.y)
	_box(0.5, 0.012, 1.0, Color("1d3c78"), 2.6, 0.876, z)
	for i in 5:
		_cyl(0.035, 0.035, 0.012, 8, Color("f2c14e"), 2.52, 0.888 + i * 0.013, z - 0.44)
	_box(0.32, 0.2, 0.36, MID, 2.72, 0.98, z + 0.38)  # iron-bound chest
	_box(0.34, 0.06, 0.38, DARK, 2.72, 1.11, z + 0.38)
	_candle(2.75, 0.87, z - 0.42)
	_light(2.3, 1.9, z, 0.6, 2.6)
	_solid(2.65, z, 0.65, 1.35)


func _back_wall() -> void:
	# The door.
	for i in 5:
		_box(0.19, 2.1, 0.05, WAINSCOT[i % 3], -0.38 + i * 0.19, 1.05, BACK - 0.05)
	for y in [0.35, 1.7]:
		_box(0.9, 0.08, 0.03, IRON, 0.0, y, BACK - 0.09)
	_box(1.08, 0.12, 0.1, DARK, 0.0, 2.16, BACK - 0.05)
	for x in [-0.5, 0.5]:
		_box(0.09, 2.12, 0.1, DARK, x, 1.06, BACK - 0.05)

	# The fireplace.
	var stone := [Color("6a625a"), Color("58514a"), Color("746a60")]
	var fx := 1.85
	for row in 8:
		for i in 5:
			if row < 5 and i > 0 and i < 4:
				continue  # the opening
			_box(0.265, 0.155, 0.35, stone[(row + i * 2) % 3], fx - 0.54 + i * 0.27, 0.08 + row * 0.16, BACK - 0.17)
	_box(1.5, 0.08, 0.46, TABLE, fx, 1.32, BACK - 0.2)
	_box(0.8, 1.4, 0.2, stone[1], fx, 2.3, BACK - 0.1)
	_box(0.82, 0.8, 0.02, Color("100a08"), fx, 0.4, BACK - 0.02)
	_solid(fx, BACK - 0.2, 1.5, 0.45)


func _furniture() -> void:
	for at in [Vector2(1.15, 4.35)]:  # none by the cat, to leave room around her
		_cyl(0.42, 0.42, 0.06, 10, TABLE, at.x, 0.74, at.y)
		_cyl(0.07, 0.09, 0.72, 6, DARK, at.x, 0.36, at.y)
		_solid(at.x, at.y, 0.7, 0.7)
		_candle(at.x, 0.77, at.y)
		_stool(at.x - 0.6, at.y + 0.1)
		_stool(at.x + 0.55, at.y - 0.25)
		_stool(at.x + 0.1, at.y + 0.62)
	_barrel(2.65, 0.31, 0.35)
	_barrel(-2.62, 0.31, 0.4)
	_barrel(-2.2, 0.31, 0.3, 0.22)
	_solid(-2.45, 0.4, 0.95, 0.65)
	_solid(2.68, 0.35, 0.6, 0.6)

	# Chandelier.
	var wheel := TorusMesh.new()
	wheel.inner_radius = 0.43
	wheel.outer_radius = 0.49
	wheel.rings = 12
	wheel.ring_segments = 4
	_add(wheel, MID, Vector3(0.0, 2.45, 3.6))
	for i in 6:
		var a := i * TAU / 6.0
		_candle(cos(a) * 0.46, 2.48, 3.6 + sin(a) * 0.46)
	_box(0.02, 0.55, 0.02, IRON, 0.0, 2.73, 3.6)
	var chandelier := _light(0.0, 2.35, 3.6, 0.75, 6.0, Color("ffb060"))
	chandelier.shadow_enabled = true
	_waver(chandelier, 0.015, 3.0, 0.005)
