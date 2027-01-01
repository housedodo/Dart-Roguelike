## The live score in chalk: points to go, turn, and one tally mark for every
## dart left. Painted pixel by pixel into a small image (src/scene/chalkboard.js).
extends Node3D

const W := 82
const H := 120
const CHALK := Color8(240, 236, 220)
const FADED := Color8(208, 204, 188)
const RED := Color8(255, 138, 108)
const WOOD := Color("6a4127")

## 3x5 letters, row by row. Only what the board writes.
const GLYPHS := {
	"0": "111101101101111", "1": "010110010010111", "2": "111001111100111", "3": "111001111001111",
	"4": "101101111001001", "5": "111100111001111", "6": "111100111101111", "7": "111001001001001",
	"8": "111101111101111", "9": "111101111001111", "-": "000000111000000", "/": "001001010100100",
	"B": "110101110101110", "C": "111100100100111", "I": "111010010010111", "K": "101101110101101",
	"D": "110101101101110", "E": "111100110100111", "F": "111100110100100",
	"L": "100100100100111", "N": "110101101101101", "O": "111101101101111", "R": "110101110101101",
	"T": "111010010010010", "U": "101101101101111", " ": "000000000000000",
}

var _image := Image.create(W, H, false, Image.FORMAT_RGBA8)
var _texture: ImageTexture


func _ready() -> void:
	_image.fill(Color("1b211f"))
	_texture = ImageTexture.create_from_image(_image)
	var face := QuadMesh.new()
	face.size = Vector2(0.222, 0.324)
	var material := StandardMaterial3D.new()
	material.albedo_texture = _texture
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	# A little self-light keeps the chalk readable in the shadows.
	material.emission_enabled = true
	material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	material.emission = Color.WHITE
	material.emission_texture = _texture
	material.emission_energy_multiplier = 0.35
	_add(face, material, Vector3(0.0, 0.0, 0.011))

	var wood := StandardMaterial3D.new()
	wood.albedo_color = WOOD
	for edge in [[0.25, 0.016, 0.0, 0.17], [0.25, 0.016, 0.0, -0.17],
			[0.016, 0.34, -0.117, 0.0], [0.016, 0.34, 0.117, 0.0]]:
		var bar := BoxMesh.new()
		bar.size = Vector3(edge[0], edge[1], 0.022)
		_add(bar, wood, Vector3(edge[2], edge[3], 0.01))


func _add(mesh: Mesh, material: Material, at: Vector3) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	add_child(instance)


## `cricket` holds the marks still needed by number, or is empty.
func draw(title: String, score: int, turn: int, darts: int, double_out: bool, cricket: Dictionary = {}) -> void:
	_image.fill(Color("1b211f"))
	var dust := RandomNumberGenerator.new()
	dust.seed = 501
	for i in 500:
		var at := Rect2i(dust.randi_range(0, W - 2), dust.randi_range(0, H - 1), 2, 1)
		_image.fill_rect(at, Color("1b211f").lerp(FADED, dust.randf_range(0.03, 0.1)))
	# A long title drops to the small letters to stay on the slate.
	_write(title, 3, 2 if (title.length() * 4 - 1) * 2 <= W else 1, FADED)
	if cricket:
		_draw_marks(cricket)
	else:
		_write(str(score), 16, 4, CHALK)
	# Cricket's numbers need more of the slate, so the tallies move down.
	var rule := 46 if cricket else 38
	_image.fill_rect(Rect2i(6, rule, W - 12, 1), FADED)

	# Tallies: groups of five, the fifth stroke crossing the other four.
	for i in mini(darts, 45):  # room for nine bundles
		var group := i / 5
		var x := 6 + (group % 3) * 25
		var y := rule + 4 + (group / 3) * (14 if cricket else 16)
		if i % 5 < 4:
			_image.fill_rect(Rect2i(x + (i % 5) * 5, y, 2, 12), CHALK)
		else:
			for n in 20:
				_image.fill_rect(Rect2i(x - 1 + n, y + 10 - roundi(n * 0.4), 1, 2), CHALK)
	_image.fill_rect(Rect2i(6, 92, W - 12, 1), FADED)
	_write("TURN %d" % turn, 95, 2, CHALK)
	_write("DOUBLE OUT" if double_out else "%d LEFT" % darts, 108, 2, RED if double_out else FADED)
	_texture.update(_image)


## Two rows of big numbers, each with the marks still needed under it. A closed
## number is greyed and struck through.
func _draw_marks(cricket: Dictionary) -> void:
	var numbers := [20, 19, 18, 17, 16, 15, 25]
	for i in numbers.size():
		var n: int = numbers[i]
		var x := 3 + (i % 4) * 20
		var y := 12 + (i / 4) * 17
		var left: int = cricket[n]
		var colour := CHALK if left else Color8(118, 115, 106)
		if n == 25:
			_letters("B", x + 4, y, 2, colour)
		else:
			_letters(str(n), x, y, 2, colour)
		for m in left:
			_image.fill_rect(Rect2i(x + m * 5, y + 11, 3, 4), colour)
		if not left:
			_image.fill_rect(Rect2i(x - 1, y + 4, 16, 2), CHALK)


## One centred line, each glyph pixel drawn `scale` image pixels wide.
func _write(text: String, y: int, scale: int, colour: Color) -> void:
	_letters(text, (W - (text.length() * 4 - 1) * scale) / 2, y, scale, colour)


func _letters(text: String, x: int, y: int, scale: int, colour: Color) -> void:
	for letter in text:
		var glyph: String = GLYPHS[letter]
		for cell in 15:
			if glyph[cell] == "1":
				_image.fill_rect(Rect2i(x + (cell % 3) * scale, y + (cell / 3) * scale, scale, scale), colour)
		x += 4 * scale
