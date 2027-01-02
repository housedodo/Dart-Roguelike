## Our own chunky sign-painter's letters, drawn as solid blocks: an outline, a
## side that gives them depth, and a face lit from above. Capitals and figures.
extends RefCounted

const INK := Color("140c0a")
const TALL := 7
## Five columns by seven rows, read left to right, top to bottom.
const GLYPHS := {
	"A": ".###. #...# #...# ##### #...# #...# #...#",
	"B": "####. #...# #...# ####. #...# #...# ####.",
	"C": ".#### #.... #.... #.... #.... #.... .####",
	"D": "####. #...# #...# #...# #...# #...# ####.",
	"E": "##### #.... #.... ####. #.... #.... #####",
	"F": "##### #.... #.... ####. #.... #.... #....",
	"G": ".#### #.... #.... #.### #...# #...# .####",
	"H": "#...# #...# #...# ##### #...# #...# #...#",
	"I": "##### ..#.. ..#.. ..#.. ..#.. ..#.. #####",
	"J": "..### ...#. ...#. ...#. ...#. #..#. .##..",
	"K": "#...# #..#. #.#.. ##... #.#.. #..#. #...#",
	"L": "#.... #.... #.... #.... #.... #.... #####",
	"M": "#...# ##.## #.#.# #.#.# #...# #...# #...#",
	"N": "#...# ##..# ##..# #.#.# #..## #..## #...#",
	"O": ".###. #...# #...# #...# #...# #...# .###.",
	"P": "####. #...# #...# ####. #.... #.... #....",
	"Q": ".###. #...# #...# #...# #.#.# #..#. .##.#",
	"R": "####. #...# #...# ####. #.#.. #..#. #...#",
	"S": ".#### #.... #.... .###. ....# ....# ####.",
	"T": "##### ..#.. ..#.. ..#.. ..#.. ..#.. ..#..",
	"U": "#...# #...# #...# #...# #...# #...# .###.",
	"V": "#...# #...# #...# #...# #...# .#.#. ..#..",
	"W": "#...# #...# #...# #.#.# #.#.# ##.## #...#",
	"X": "#...# #...# .#.#. ..#.. .#.#. #...# #...#",
	"Y": "#...# #...# .#.#. ..#.. ..#.. ..#.. ..#..",
	"Z": "##### ....# ...#. ..#.. .#... #.... #####",
	"0": ".###. #...# #..## #.#.# ##..# #...# .###.",
	"1": "..#.. .##.. ..#.. ..#.. ..#.. ..#.. .###.",
	"2": ".###. #...# ....# ...#. ..#.. .#... #####",
	"3": "####. ....# ....# .###. ....# ....# ####.",
	"4": "...#. ..##. .#.#. #..#. ##### ...#. ...#.",
	"5": "##### #.... ####. ....# ....# #...# .###.",
	"6": ".###. #.... #.... ####. #...# #...# .###.",
	"7": "##### ....# ...#. ..#.. .#... .#... .#...",
	"8": ".###. #...# #...# .###. #...# #...# .###.",
	"9": ".###. #...# #...# .#### ....# ....# .###.",
	"!": "..#.. ..#.. ..#.. ..#.. ..#.. ..... ..#..",
	":": "..... ..#.. ..... ..... ..... ..#.. .....",
	",": "..... ..... ..... ..... ..... ..#.. .#...",
	"-": "..... ..... ..... .###. ..... ..... .....",
	"+": "..... ..#.. ..#.. ##### ..#.. ..#.. .....",
	".": "..... ..... ..... ..... ..... ..... ..#..",
	"’": "..#.. .#... ..... ..... ..... ..... .....",
	"?": ".###. #...# ....# ..##. ..#.. ..... ..#..",
	"%": "##..# ##.#. ...#. ..#.. .#... .#.## #..##",
	"/": "....# ....# ...#. ..#.. .#... #.... #....",
}


## How wide `text` comes out with blocks of `px` pixels.
static func width(text: String, px: float) -> float:
	var out := 0.0
	for letter in text:
		out += _advance(letter, px)
	return out - px * 1.5


static func _advance(letter: String, px: float) -> float:
	if letter == " ":
		return px * 4.0
	return px * (4.5 if letter in "!:,I1-.’" else 7.0)


## Can every character of `text` be drawn?
static func can_write(text: String) -> bool:
	for letter in text:
		if letter != " " and not GLYPHS.has(letter):
			return false
	return true


## Draw `text` centred on `at`. The face shades from `top` to `bottom`. Each
## letter can be lifted and squashed by `bounce`, called with its index.
static func write(canvas: CanvasItem, text: String, at: Vector2, px: float, top: Color, bottom: Color,
		alpha := 1.0, bounce := Callable()) -> void:
	var x := at.x - width(text, px) / 2.0
	var depth := maxi(2, roundi(px * 0.55))
	var rim := maxf(2.0, px * 0.35)
	var index := 0
	for letter in text:
		var step := _advance(letter, px)
		if GLYPHS.has(letter):
			var pose: Vector2 = bounce.call(index) if bounce.is_valid() else Vector2(0, 1)  # lift, size
			if pose.y > 0.02:
				var rows: PackedStringArray = GLYPHS[letter].split(" ")
				var narrow := 1.25 * px if letter in "!:,I1-.’" else 0.0
				var middle := Vector2(x - narrow + px * 2.75, at.y + pose.x)
				_letter(canvas, rows, middle, px * pose.y, depth, rim, top, bottom, alpha)
		x += step
		index += 1


static func _letter(canvas: CanvasItem, rows: PackedStringArray, middle: Vector2, px: float, depth: int,
		rim: float, top: Color, bottom: Color, alpha: float) -> void:
	var cells: Array[Vector2i] = []
	for y in TALL:
		for x in 5:
			if rows[y][x] == "#":
				cells.append(Vector2i(x, y))
	var corner := (middle - Vector2(2.75, 3.5) * px).round()
	# Half a block wider than tall, which makes the strokes heavy.
	var block := func(cell: Vector2i) -> Rect2:
		return Rect2(corner + Vector2(cell) * px, Vector2(px * 1.5, px))
	var deep := Vector2(depth, depth)
	for cell in cells:  # shadow on whatever is behind
		var r: Rect2 = block.call(cell)
		canvas.draw_rect(Rect2(r.position + deep * 2.0, r.size), Color(0, 0, 0, 0.35 * alpha))
	for cell in cells:  # outline round face and side
		var r: Rect2 = block.call(cell)
		canvas.draw_rect(Rect2(r.position - Vector2(rim, rim), r.size + deep + Vector2(rim, rim) * 2.0),
			Color(INK, alpha))
	var side := bottom.darkened(0.55)
	for layer in range(depth, 0, -1):
		var shade := side.darkened(0.3 * layer / depth)
		for cell in cells:
			var r: Rect2 = block.call(cell)
			canvas.draw_rect(Rect2(r.position + Vector2(layer, layer), r.size), Color(shade, alpha))
	for cell in cells:
		var r: Rect2 = block.call(cell)
		var face := top.lerp(bottom, cell.y / float(TALL - 1))
		canvas.draw_rect(r, Color(face, alpha))
		var bevel := maxf(1.0, px * 0.25)
		if cell.y == 0 or rows[cell.y - 1][cell.x] != "#":  # lit edge
			canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, bevel)), Color(face.lightened(0.6), alpha))
		if cell.y == TALL - 1 or rows[cell.y + 1][cell.x] != "#":  # shaded edge
			canvas.draw_rect(Rect2(r.position + Vector2(0, px - bevel), Vector2(r.size.x, bevel)),
				Color(face.darkened(0.3), alpha))
