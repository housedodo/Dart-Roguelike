## Small animations for the big finishes: a banner while a Big Fish, Shanghai or
## nine-darter is on, and a short show when it lands. Drawn in chunky pixels.
extends Control

const Lettering := preload("res://ui/lettering.gd")

const SCREEN := Vector2(1280, 720)
const LENGTH := {"Big Fish": 2.2, "Shanghai": 2.4, "Nine Darter": 3.2}
const GOLD := Color("f2c14e")
const INK := Color("140c0a")
const PIXEL := 6.0

## A fish looking right: b body, l belly, d fins and tail, e eye.
const FISH := [
	"............dd..........",
	"..d.......ddddd.........",
	"..dd....bbbbbbbbbbb.....",
	"..ddd.bbbbbbbbbbbbbbb...",
	"..dddbbbbbbbbbbbbbbebb..",
	"..ddbbbbbbbbbbbbbbbbbbb.",
	"..dddblllllllllllllllb..",
	"..ddd.lllllllllllllll...",
	"..dd....lllllllllll.....",
	"..d.......ddd...........",
]

var _teasing := ""   # the banner's words, "" for none
var _show := ""      # which show is on
var _time := 0.0     # seconds into the show
var _clock := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = SCREEN


## Say what is on and what it needs; "" takes the banner down.
func tease(words: String) -> void:
	_teasing = words
	queue_redraw()


func celebrate(what: String) -> void:
	_show = what
	_time = 0.0
	_teasing = ""


func clear() -> void:
	_show = ""
	_teasing = ""
	queue_redraw()


func _process(delta: float) -> void:
	if not _show and not _teasing:
		return
	_clock += delta
	if _show:
		_time += delta
		if _time >= LENGTH[_show]:
			_show = ""
	queue_redraw()


func _draw() -> void:
	if _teasing:
		_banner()
	match _show:
		"Big Fish": _big_fish()
		"Shanghai": _shanghai()
		"Nine Darter": _nine_darter()


func _banner() -> void:
	var words := _teasing.to_upper()
	var px := 3.0
	var wide := Lettering.width(words, px) + 44.0
	var box := Rect2((SCREEN.x - wide) / 2.0, 50.0, wide, 40.0)
	var beat := 0.5 + 0.5 * sin(_clock * 6.0)
	# A raised plank with a lit top edge.
	draw_rect(Rect2(box.position + Vector2(5, 5), box.size), Color(0, 0, 0, 0.4))
	draw_rect(box, Color("4a2a18"))
	draw_rect(Rect2(box.position, Vector2(wide, 4)), Color("8a5a34"))
	draw_rect(Rect2(box.position + Vector2(0, 36), Vector2(wide, 4)), Color("26140c"))
	draw_rect(box, Color(GOLD, 0.35 + 0.55 * beat), false, 2.0)
	Lettering.write(self, words, box.get_center() - Vector2(1, 1), px, Color("fff3c4"), Color("e0982a"))
	# A little dart at each end, nudging inwards.
	for side in [-1.0, 1.0]:
		var at := Vector2(box.get_center().x + side * (wide / 2.0 + 18.0 - beat * 6.0), box.get_center().y)
		_dart(at, Vector2(-side, 0), 0.5)


## The words in 3D, dropping in letter by letter, then rolling like a wave.
func _title(words: String, top: Color, bottom: Color, y: float) -> void:
	var fade := clampf((LENGTH[_show] - _time) / 0.4, 0.0, 1.0)
	var pose := func(i: int) -> Vector2:
		var t := clampf((_time - i * 0.045) / 0.28, 0.0, 1.0)
		var wave := sin(_clock * 7.0 - i * 0.7) * 5.0 * t
		# Lift above its place, and size.
		return Vector2((1.0 - t) * -90.0 - sin(t * PI) * 14.0 + wave, t * (1.0 + sin(t * PI) * 0.35))
	Lettering.write(self, words, Vector2(SCREEN.x / 2.0, y), 11.0, top, bottom, fade, pose)


func _block(at: Vector2, colour: Color, w := 1.0, h := 1.0) -> void:
	draw_rect(Rect2((at / PIXEL).floor() * PIXEL, Vector2(w, h) * PIXEL), colour)


## A fish leaps across the room and lands with a splash at each end.
func _big_fish() -> void:
	var t := _time / LENGTH["Big Fish"]
	var leap := clampf(t / 0.85, 0.0, 1.0)
	var at := Vector2(lerpf(120.0, 1160.0, leap), 640.0 - sin(leap * PI) * 400.0)
	var tilt := -cos(leap * PI) * 0.7
	var colours := {"b": Color("3f8fc4"), "l": Color("bfe4ee"), "d": Color("22557e"), "e": INK}
	if leap < 1.0:
		draw_set_transform(at, tilt)
		for row in FISH.size():
			for column in FISH[row].length():
				var cell: String = FISH[row][column]
				if cell != ".":
					var wag := sin(_clock * 18.0) * PIXEL if column < 5 else 0.0
					draw_rect(Rect2(Vector2(column - 12, row - 5) * PIXEL * 1.6 + Vector2(0, wag),
						Vector2.ONE * PIXEL * 1.6), colours[cell])
		draw_set_transform(Vector2.ZERO)
	for splash in [[0.0, 120.0], [0.85, 1160.0]]:
		var age: float = _time - splash[0] * LENGTH["Big Fish"]
		if age > 0.0 and age < 0.7:
			for i in 18:
				var speed := Vector2((i - 8.5) * 26.0, -260.0 - (i * 53) % 170)
				_block(Vector2(splash[1], 660.0) + speed * age + Vector2(0, 520.0) * age * age,
					Color("9fd4f0", 1.0 - age / 0.7), 1.5, 1.5)
	_title("BIG FISH!", Color("dff6ff"), Color("2a7fc0"), 320.0)


## Red lanterns drift up and firecrackers go off.
func _shanghai() -> void:
	var fade := clampf((LENGTH["Shanghai"] - _time) / 0.5, 0.0, 1.0)
	for i in 9:
		var x := 90.0 + i * 138.0 + sin(_clock * 2.0 + i) * 14.0
		var y := 780.0 - _time * (230.0 + (i * 37) % 120) + (i % 3) * 60.0
		var red := Color("c8261c", fade)
		var gold := Color(GOLD, fade)
		_block(Vector2(x - 12, y - 36), gold, 5, 1)
		for row in 9:
			var half: int = [3, 5, 6, 7, 7, 7, 6, 5, 3][row]
			_block(Vector2(x - half * PIXEL, y - 30 + row * PIXEL), red, half * 2, 1)
		_block(Vector2(x - 3, y - 30), Color("ff6a3a", fade), 1, 9)
		_block(Vector2(x - 12, y + 24), gold, 5, 1)
		_block(Vector2(x - 3, y + 30), gold, 1, 3)
	for burst in 5:
		var age := _time - 0.25 - burst * 0.33
		if age > 0.0 and age < 0.6:
			var middle := Vector2(220.0 + (burst * 347) % 860, 150.0 + (burst * 131) % 210)
			for i in 16:
				var way := Vector2.from_angle(i * TAU / 16.0 + burst)
				for tail in 2:
					_block(middle + way * (age - tail * 0.04) * (300.0 if i % 2 else 210.0) + Vector2(0, 160.0) * age * age,
						Color(GOLD if (i + burst) % 3 else Color("ff5a30"), 1.0 - age / 0.6))
	_title("SHANGHAI!", Color("ffd27a"), Color("d0281c"), 270.0)


## Nine darts thud in one after another, then gold rains down.
func _nine_darter() -> void:
	var fade := clampf((LENGTH["Nine Darter"] - _time) / 0.5, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(INK, 0.35 * minf(1.0, _time * 3.0) * fade))
	for i in 9:
		var age := _time - i * 0.12
		if age <= 0.0:
			continue
		var home := Vector2(280.0 + i * 90.0, 430.0 + absf(i - 4) * 14.0)
		var lean := Vector2.from_angle(-PI / 2.0 + (i - 4) * 0.09)
		var flying := clampf(1.0 - age / 0.14, 0.0, 1.0)
		_dart(home - lean * flying * 500.0, lean, 1.5 * fade)
		if flying == 0.0 and age < 0.4:
			for n in 6:
				_block(home + lean * 70.0 + Vector2.from_angle(n * TAU / 6.0) * (age - 0.14) * 220.0, GOLD)
	var rain := _time - 1.2
	if rain > 0.0:
		for i in 90:
			var x := float((i * 149) % 1280) + sin(_clock * 3.0 + i) * 10.0
			var y := -40.0 - (i * 71) % 300 + rain * (260.0 + (i * 31) % 240)
			var colour: Color = [GOLD, Color("ff6a4a"), Color("7fd0a0"), Color("f2ead0")][i % 4]
			_block(Vector2(x, y), Color(colour, fade), 1.0 + i % 2, 2.0 - i % 2)
	_title("NINE DARTER!", Color("fff6c0"), Color("d98a14"), 230.0)


## A dart whose point is towards \`way\`; \`big\` 1 is about 90 pixels long.
func _dart(at: Vector2, way: Vector2, big: float) -> void:
	if big <= 0.05:
		return
	var side := way.orthogonal()
	var along := func(d: float, off := 0.0) -> Vector2: return at - way * d * big + side * off * big
	draw_line(at, along.call(22.0), Color("d9d6cc"), 3.0 * big)
	draw_line(along.call(22.0), along.call(52.0), Color("c79a3b"), 9.0 * big)
	draw_line(along.call(52.0), along.call(82.0), Color("2e2824"), 4.0 * big)
	for s in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([along.call(66.0), along.call(82.0, s * 17.0),
			along.call(94.0, s * 15.0), along.call(86.0)]), Color("c93a2c"))
