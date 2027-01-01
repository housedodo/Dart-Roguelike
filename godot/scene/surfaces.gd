## Materials for the room. Colours listed in KINDS get chunky painted pixel
## textures, like woodMaterial and grainMaterial in src/scene/lowpoly.js.
## Textures are projected from three sides, so no mesh needs its own UVs.
extends RefCounted

const KINDS := {
	"4a2a18": "wood", "432514": "wood", "512f1b": "wood", "3e2213": "wood", "6a3d22": "wood",
	"7c4d2b": "wood", "3e2414": "wood", "45291a": "wood", "38200f": "wood", "4b2e1a": "wood",
	"2b1a10": "wood", "3b2312": "wood", "3e2214": "wood", "6e4025": "wood", "5a331d": "wood",
	"8a6a4a": "plaster",
	"6a625a": "stone", "58514a": "stone", "746a60": "stone",
	"1c5a3a": "cloth", "1d3c78": "cloth", "5a2620": "cloth", "6a2420": "cloth", "f0ddae": "cloth",
	"d8c394": "cloth", "a89064": "cloth", "8a6a34": "cloth",
	"2a1418": "lacquer", "45222a": "lacquer",
}
const SIZE := 64
## Metres covered by one texture.
const TILE := {"wood": 0.64, "plaster": 1.28, "stone": 0.5, "cloth": 0.64,
	"brick": 0.64, "ashlar": 1.0, "paper": 0.4, "lacquer": 0.5}

static var _cache := {}


## `across` turns the wood grain on its side, for rails and beams.
static func material(colour: Color, glows := false, across := false) -> StandardMaterial3D:
	var kind: String = "" if glows else KINDS.get(colour.to_html(false), "")
	across = across and kind == "wood"
	var key := [colour, glows, across]
	if not _cache.has(key):
		var made := StandardMaterial3D.new()
		made.roughness = 0.95
		if colour.a < 1.0:
			made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if glows:
			made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if kind:
			made.albedo_texture = _paint(colour, kind, across)
			made.uv1_triplanar = true
			made.uv1_scale = Vector3.ONE / TILE[kind]
			made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		else:
			made.albedo_color = colour
		_cache[key] = made
	return _cache[key]


## The painted texture on its own, for materials that change design.
static func texture(colour: Color, kind: String) -> ImageTexture:
	var key := [colour, kind]
	if not _cache.has(key):
		_cache[key] = _paint(colour, kind, false)
	return _cache[key]


## Whether a box of this size should have its grain running sideways.
static func runs_across(w: float, h: float, d: float) -> bool:
	return (w > h * 1.5 and w >= d) or (d > h * 1.5 and d > w and h >= w)


static func _shade(colour: Color, f: float) -> Color:
	return Color(minf(1.0, colour.r * f), minf(1.0, colour.g * f), minf(1.0, colour.b * f))


static func _paint(colour: Color, kind: String, across: bool) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(colour.to_html(false))
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	image.fill(colour)
	if kind in ["brick", "ashlar", "paper", "lacquer"]:
		_pattern(image, colour, kind, rng)
		image.generate_mipmaps()
		return ImageTexture.create_from_image(image)
	if kind == "wood":
		# Streaks of grain.
		for i in 340:
			var tone := _shade(colour, rng.randf_range(0.75, 1.25))
			var x := rng.randi_range(0, SIZE - 1)
			var y := rng.randi_range(0, SIZE - 1)
			for n in rng.randi_range(2, 10):
				image.set_pixel(x, (y + n) % SIZE, tone)
	else:
		var spread: float = {"plaster": 0.16, "stone": 0.34, "cloth": 0.24}[kind]
		for y in SIZE:
			for x in SIZE:
				image.set_pixel(x, y, _shade(colour, 1.0 + rng.randf_range(-spread, spread) / 2.0))
	# Light wear: scratches, dents and a stain. Softer off the wood.
	var wooden := kind == "wood"
	for i in 14 if wooden else 5:
		var tone := _shade(colour, (1.35 if wooden else 1.15) if rng.randf() < 0.6 else (0.65 if wooden else 0.85))
		var x := rng.randi_range(0, SIZE - 1)
		var y := rng.randi_range(0, SIZE - 1)
		var step := 1 if rng.randf() < 0.5 else -1
		for n in rng.randi_range(3, 8):
			image.set_pixel(posmod(x, SIZE), posmod(y, SIZE), tone)
			x += step
			if rng.randf() < 0.5:
				y += 1
	for i in 7 if wooden else 2:
		var x := rng.randi_range(0, SIZE - 2)
		var y := rng.randi_range(0, SIZE - 2)
		for dx in 2:
			image.set_pixel(x + dx, y, _shade(colour, 0.5))
			image.set_pixel(x + dx, y + 1, _shade(colour, 1.3))
	var stain := Vector2(rng.randf(), rng.randf()) * SIZE
	for i in 110:
		var x := posmod(int(stain.x + rng.randf_range(-16.0, 16.0)), SIZE)
		var y := posmod(int(stain.y + rng.randf_range(-8.0, 8.0)), SIZE)
		image.set_pixel(x, y, _shade(image.get_pixel(x, y), 0.85))
	if across:
		image.rotate_90(CLOCKWISE)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## Walls with courses or stripes, and the piano's polished wood.
static func _pattern(image: Image, colour: Color, kind: String, rng: RandomNumberGenerator) -> void:
	match kind:
		"brick":
			image.fill(Color("b7a58a").darkened(0.25))  # mortar
			for row in 8:
				for i in 5:
					var left := i * 16 - (8 if row % 2 else 0)
					var tone := _shade(colour, rng.randf_range(0.72, 1.22))
					for y in range(row * 8, row * 8 + 7):
						for x in range(left, left + 15):
							image.set_pixel(posmod(x, SIZE), y, _shade(tone, rng.randf_range(0.9, 1.1)))
		"ashlar":
			image.fill(_shade(colour, 0.42))  # the gaps
			var top := 0
			for height in [14, 11, 16, 12, 11]:
				var left := rng.randi_range(0, 20)
				var laid := 0
				while laid < SIZE:
					var width := mini(rng.randi_range(12, 26), SIZE - laid)
					if SIZE - laid - width < 8:
						width = SIZE - laid
					var tone := _shade(colour, rng.randf_range(0.75, 1.2))
					for y in range(top, top + height - 1):
						for x in width - 1:
							var lit := 1.18 if y == top else 1.0
							image.set_pixel(posmod(left + laid + x, SIZE), y,
								_shade(tone, lit * rng.randf_range(0.86, 1.14)))
					laid += width
				top += height
		"paper":
			for y in SIZE:
				for x in SIZE:
					var f := 1.0
					if x % 32 < 3:
						f = 1.4  # gilt stripe
					elif absi(x % 32 - 17) + absi(y % 16 - 8) in [4, 5]:
						f = 1.55  # diamond between the stripes
					image.set_pixel(x, y, _shade(colour, f * rng.randf_range(0.93, 1.07)))
		"lacquer":
			# Fine figured grain with the odd long highlight.
			for x in SIZE:
				var f := 1.0 + 0.16 * sin(x * 0.7) + rng.randf_range(-0.08, 0.08)
				for y in SIZE:
					image.set_pixel(x, posmod(y + int(3.0 * sin(x * 0.2)), SIZE), _shade(colour, f))
			for i in 9:
				var x := rng.randi_range(0, SIZE - 1)
				var y := rng.randi_range(0, SIZE - 1)
				for n in rng.randi_range(8, 22):
					image.set_pixel(x, (y + n) % SIZE, _shade(colour, 2.1))
