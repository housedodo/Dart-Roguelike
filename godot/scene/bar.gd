## Where drinks are made: the chalk menu behind the counter, a tap for each
## beer and cider, bottles for the rum and port, and the coffee machine. The
## customer's side of the counter is towards +x.
extends "res://scene/props.gd"

const Drinks := preload("res://game/drinks.gd")

signal poured

const TOP := 1.115     # the counter
const GLASS_X := -1.97  # where a glass stands to be filled
const BOARD := Vector3(-2.72, 1.93, 2.9)
const BOARD_SIZE := Vector2(1.6, 0.86)  # along the wall, and up
## Which drinks come from where, and how far along the counter.
const TAPS := {"ale": 2.42, "stout": 2.66, "scrumpy": 2.9}
const BOTTLES := {"port": 2.0, "rum": 2.18}
const COFFEE_Z := 3.42
## Five by five pictures for the tap handles.
const LOGOS := {
	"ale": ["..#..", ".###.", "..#..", "#.#.#", ".###."],      # an anchor
	"stout": ["#.#.#", ".###.", "##.##", ".###.", "#.#.#"],    # a ship's wheel
	"scrumpy": ["...#.", ".#.#.", "#####", "#####", ".###."],  # an apple
}
const BADGES := {"ale": "8a2a20", "stout": "22304f", "scrumpy": "1f6b3e"}

var _levers := {}
var _bottles := {}
var _lamp: MeshInstance3D
var _made: Node3D       # the glass and stream of the drink being made
var _tween: Tween
var _station := ""       # the drink being made, for where the eye is


func _ready() -> void:
	_board()
	for id in TAPS:
		_tap(id, TAPS[id])
	for id in BOTTLES:
		_bottles[id] = _bottle(id, BOTTLES[id])
	_machine()
	box(0.2, 0.012, 0.72, Color("2e2824"), GLASS_X - 0.01, TOP + 0.006, TAPS.stout)  # drip tray


## Where to look from: the menu, or the station that makes `id`. [eye, target].
func view_of(id: String) -> Array:
	if id == "":
		return [Vector3(-1.1, BOARD.y, BOARD.z), BOARD]
	var z: float = TAPS.get(id, BOTTLES.get(id, COFFEE_Z))
	return [Vector3(-1.08, 1.6, z + 0.18), Vector3(-2.02, 1.27, z)]


## The corners of the menu board, top left and bottom right as the customer sees.
func board_corners() -> Array:
	return [BOARD + Vector3(0.02, BOARD_SIZE.y / 2.0, BOARD_SIZE.x / 2.0),
		BOARD + Vector3(0.02, -BOARD_SIZE.y / 2.0, -BOARD_SIZE.x / 2.0)]


## Make the drink, drink it, then emit `poured`.
func pour(id: String) -> void:
	clear()
	_station = id
	_made = pivot(0.0, 0.0, 0.0)
	var z: float = TAPS.get(id, BOTTLES.get(id, COFFEE_Z))
	var colour := Color(Drinks.DRINKS[id].colour)
	var coffee := id == "coffee"
	var short: bool = BOTTLES.has(id)
	var height := 0.065 if coffee else 0.075 if short else 0.125
	var radius := 0.034 if coffee else 0.03 if short else 0.036
	var base := TOP + 0.014
	var glass := pivot(GLASS_X, base, z, _made)  # everything in it is measured from its foot
	if coffee:  # a white cup, and the saucer it leaves behind
		cyl(0.06, 0.05, 0.008, 10, Color("e8e0d0"), GLASS_X, TOP + 0.01, z, _made)
		cyl(radius + 0.008, radius, height, 10, Color("e8e0d0"), 0.0, height / 2.0, 0.0, glass)
		ring(0.018, 0.006, Color("e8e0d0"), 0.0, height / 2.0, radius + 0.016, glass).rotation.z = PI / 2.0
	else:
		cyl(radius + 0.002, radius, 0.012, 10, Color("a8c0c8"), 0.0, 0.004, 0.0, glass)
		ring(radius + 0.004, 0.003, Color("d9e8ee"), 0.0, height + 0.012, 0.0, glass)
		for a in [0.9, -0.9, 2.3, -2.3]:
			box(0.003, height, 0.003, Color("d9e8ee"), cos(a) * (radius + 0.004),
				0.008 + height / 2.0, sin(a) * (radius + 0.004), glass)
	# The drink rises from the bottom.
	var level := pivot(0.0, height if coffee else 0.008, 0.0, glass)
	var liquid := cyl(radius, radius, 0.006 if coffee else height, 10, colour, 0.0,
		0.0 if coffee else height / 2.0, 0.0, level)
	liquid.visible = false
	if not coffee:
		level.scale.y = 0.03
	var spout := TOP + (0.17 if coffee else 0.125 if short else 0.185)
	var stream := cyl(0.004 if coffee else 0.007, 0.004 if coffee else 0.007, spout - base, 6,
		colour.lightened(0.15), GLASS_X, (spout + base) / 2.0, z, _made)
	stream.visible = false

	_tween = create_tween()
	_tween.tween_interval(0.45)  # while the eye gets there
	if _levers.has(id):
		_tween.tween_property(_levers[id], "rotation:z", -0.6, 0.18)
	elif short:
		# Lift the bottle and tip it until the neck is over the glass.
		var bottle: Node3D = _bottles[id]
		_tween.tween_property(bottle, "position", Vector3(GLASS_X, TOP + 0.225, z + 0.25), 0.35)
		_tween.tween_property(bottle, "rotation:x", -1.95, 0.3)
	else:
		_tween.tween_callback(func(): _lamp.visible = true)
		_tween.tween_interval(0.25)
	_tween.tween_callback(func():
		stream.visible = true
		liquid.visible = true)
	if coffee:
		_tween.tween_interval(1.1)
	else:
		_tween.tween_property(level, "scale:y", 1.0, 1.1)
	_tween.tween_callback(func(): stream.visible = false)
	var head: Node3D = null
	if _levers.has(id):
		head = pivot(0.0, height + 0.012, 0.0, glass)
		head.visible = false
		_tween.tween_property(_levers[id], "rotation:z", 0.0, 0.18)
		cyl(radius, radius, 0.022, 10, Color("f2ead0"), 0.0, 0.0, 0.0, head)
		_tween.tween_callback(func(): head.visible = true)
	elif short:
		var bottle: Node3D = _bottles[id]
		_tween.tween_property(bottle, "rotation:x", 0.0, 0.3)
		_tween.tween_property(bottle, "position", Vector3(-2.06, TOP, z), 0.35)
	else:
		_tween.tween_callback(func(): _lamp.visible = false)
		for i in 3:  # steam
			_tween.tween_callback(func():
				var puff := ball(0.013, Color("e8e4dc"), GLASS_X, base + height + 0.02, z + (i - 1) * 0.015, _made)
				var rise := puff.create_tween()
				rise.tween_property(puff, "position:y", puff.position.y + 0.09, 0.7)
				rise.parallel().tween_property(puff, "scale", Vector3.ONE * 0.2, 0.7))
			_tween.tween_interval(0.18)
	_tween.tween_interval(0.35)
	_drink(glass, level, head, radius, height, coffee, z)
	_tween.tween_callback(func(): poured.emit())


## A hand takes the glass, tips it back at the customer until it is empty, and
## sets it down again.
func _drink(glass: Node3D, level: Node3D, head: Node3D, radius: float, height: float,
		coffee: bool, z: float) -> void:
	var hand := _hand(radius, height * 0.5, glass)
	var away := Vector3(0.22, -0.08, -0.3)  # off to the customer's right
	hand.position = away
	hand.visible = false
	var down := glass.position
	# Both places are worked out from the eye, so the glass stays in view.
	var view: Array = view_of(_station)
	var ahead: Vector3 = (view[1] - view[0]).normalized()
	var right := ahead.cross(Vector3.UP).normalized()
	var above := right.cross(ahead)
	var lifted: Vector3 = view[0] + ahead * 0.5 - above * 0.05 - Vector3(0, height / 2.0, 0)
	var lips: Vector3 = view[0] + ahead * 0.44 - above * 0.04 - Vector3(0, height / 2.0, 0)
	# About the eye's sideways axis, which tips the rim towards the drinker.
	var tipped := Quaternion(right, 1.2)
	_tween.tween_callback(func(): hand.visible = true)
	_tween.tween_property(hand, "position", Vector3.ZERO, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(glass, "position", lifted, 0.45).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	# Tipping its rim towards the drinker, and the drink going down as it does.
	_tween.tween_property(glass, "quaternion", tipped, 0.9).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(glass, "position", lips, 0.9).set_trans(Tween.TRANS_SINE)
	if coffee:
		_tween.parallel().tween_property(level, "position:y", 0.005, 0.9)
		_tween.tween_callback(func(): level.visible = false)
	else:
		_tween.parallel().tween_property(level, "scale:y", 0.02, 0.9)
		if head:
			_tween.parallel().tween_property(head, "position:y", 0.02, 0.9)
			_tween.tween_callback(func(): head.scale = Vector3(1.0, 0.3, 1.0))
		_tween.tween_callback(func(): level.visible = false)
	_tween.tween_property(glass, "quaternion", Quaternion.IDENTITY, 0.3)
	_tween.tween_property(glass, "position", down, 0.4).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(hand, "position", away, 0.3)
	_tween.tween_callback(func(): hand.visible = false)
	_tween.tween_interval(0.25)


## A right hand closed round a glass of `radius` at height `grip`, coming from -z.
func _hand(radius: float, grip: float, glass: Node3D) -> Node3D:
	var hand := pivot(0.0, grip, 0.0, glass)
	var skin := Color("c98a5e")
	var around := func(degrees: float, out: float, y: float) -> Vector3:
		var a := deg_to_rad(degrees)
		return Vector3(cos(a) * (radius + out), y, sin(a) * (radius + out))
	# Four fingers round the far side, each in three joints.
	for finger in 4:
		var y := 0.027 - finger * 0.018
		var reach := 150.0 - (12.0 if finger == 3 else 0.0)
		for joint in 3:
			_bone(around.call(-95.0 - reach * joint / 3.0, 0.012, y),
				around.call(-95.0 - reach * (joint + 1) / 3.0, 0.01, y), 0.0085 - joint * 0.001, skin, hand)
		_bone(Vector3(0.012, y * 0.6, -radius - 0.045), around.call(-95.0, 0.012, y), 0.01, skin, hand)
	# The thumb comes round the near side.
	_bone(Vector3(0.022, -0.035, -radius - 0.04), around.call(-55.0, 0.018, -0.008), 0.013, skin, hand)
	_bone(around.call(-55.0, 0.018, -0.008), around.call(5.0, 0.01, 0.012), 0.01, skin, hand)
	# Palm, wrist and a sleeve running down out of sight.
	var wrist := Vector3(0.035, -0.04, -radius - 0.075)
	_bone(Vector3(0.012, -0.006, -radius - 0.04), wrist, 0.03, skin, hand)
	_bone(wrist, wrist + Vector3(0.09, -0.09, -0.09), 0.028, skin, hand)
	_bone(wrist + Vector3(0.07, -0.07, -0.07), wrist + Vector3(0.28, -0.28, -0.28), 0.045, Color("5a3a28"), hand)
	return hand


## A rounded rod from one point to another.
func _bone(from: Vector3, to: Vector3, thick: float, colour: Color, parent: Node3D) -> void:
	var along := to - from
	var middle := (from + to) / 2.0
	var rod := cyl(thick, thick, along.length(), 7, colour, middle.x, middle.y, middle.z, parent)
	rod.quaternion = Quaternion(Vector3.UP, along.normalized())
	ball(thick, colour, to.x, to.y, to.z, parent)


## Take the glass away and put everything back.
func clear() -> void:
	if _tween:
		_tween.kill()
		_tween = null
	if _made:
		remove_child(_made)
		_made.queue_free()
		_made = null
	for lever in _levers.values():
		lever.rotation.z = 0.0
	for id in _bottles:
		_bottles[id].rotation.x = 0.0
		_bottles[id].position = Vector3(-2.06, TOP, BOTTLES[id])
	if _lamp:
		_lamp.visible = false


func _board() -> void:
	var w := BOARD_SIZE.x
	var h := BOARD_SIZE.y
	box(0.03, h, w, Color("1b211f"), BOARD.x - 0.015, BOARD.y, BOARD.z)
	for side in [-1.0, 1.0]:
		box(0.05, 0.05, w + 0.1, Color("6a3d22"), BOARD.x, BOARD.y + side * (h / 2.0 + 0.02), BOARD.z)
		box(0.05, h, 0.05, Color("6a3d22"), BOARD.x, BOARD.y, BOARD.z + side * (w / 2.0 + 0.02))


func _tap(id: String, z: float) -> void:
	var brass := Color("b08430")
	var x := -2.08
	cyl(0.026, 0.034, 0.22, 8, brass, x, TOP + 0.11, z)
	cyl(0.012, 0.012, 0.12, 6, brass, x + 0.06, TOP + 0.2, z).rotation.z = PI / 2.0  # the arm
	cyl(0.01, 0.014, 0.04, 6, brass, GLASS_X, TOP + 0.185, z)  # the nozzle
	var lever := pivot(x, TOP + 0.22, z)
	cyl(0.012, 0.008, 0.1, 8, Color("3e2214"), 0.0, 0.05, 0.0, lever)
	box(0.018, 0.08, 0.08, Color(BADGES[id]), 0.0, 0.135, 0.0, lever)
	box(0.012, 0.09, 0.09, brass, -0.005, 0.135, 0.0, lever)
	var rows: Array = LOGOS[id]
	for row in 5:
		for column in 5:
			if rows[row][column] == "#":  # +z is the customer's left
				box(0.004, 0.012, 0.012, Color("f2e6c8"), 0.011, 0.159 - row * 0.012, (2 - column) * 0.012, lever)
	_levers[id] = lever


func _bottle(id: String, z: float) -> Node3D:
	var glass := Color("6a2a14") if id == "rum" else Color("2a1030")
	var bottle := pivot(-2.06, TOP, z)
	cyl(0.038, 0.04, 0.15, 8, glass, 0.0, 0.075, 0.0, bottle)
	cyl(0.014, 0.038, 0.04, 8, glass, 0.0, 0.17, 0.0, bottle)
	cyl(0.013, 0.013, 0.07, 6, glass, 0.0, 0.22, 0.0, bottle)
	cyl(0.015, 0.015, 0.018, 6, Color("c79a3b"), 0.0, 0.26, 0.0, bottle)
	box(0.005, 0.07, 0.05, Color("e8d6ab"), 0.04, 0.08, 0.0, bottle)
	lettering("RUM" if id == "rum" else "PORT", 0.022, Color("5a2018"), 0.044, 0.08, 0.0, PI / 2.0, bottle)
	return bottle


func _machine() -> void:
	var steel := Color("8a8e94")
	var red := Color("8a2a20")
	var x := -2.14
	box(0.16, 0.26, 0.26, red, x, TOP + 0.13, COFFEE_Z)
	box(0.18, 0.03, 0.28, steel, x, TOP + 0.275, COFFEE_Z)
	box(0.13, 0.045, 0.14, steel, -2.01, TOP + 0.2, COFFEE_Z)  # the group head
	cyl(0.012, 0.012, 0.03, 6, Color("2e2824"), GLASS_X, TOP + 0.168, COFFEE_Z)
	cyl(0.009, 0.009, 0.09, 6, Color("2e2824"), -1.95, TOP + 0.185, COFFEE_Z + 0.08).rotation.x = PI / 2.0
	box(0.2, 0.01, 0.2, Color("2e2824"), GLASS_X - 0.01, TOP + 0.002, COFFEE_Z)
	for i in 2:
		cyl(0.018, 0.018, 0.012, 8, Color("e8dcc0"), x + 0.085, TOP + 0.22, COFFEE_Z - 0.06 + i * 0.05).rotation.z = PI / 2.0
	for i in 3:  # cups warming on top
		cyl(0.022, 0.018, 0.03, 8, Color("e8e0d0"), x, TOP + 0.305, COFFEE_Z - 0.08 + i * 0.07)
	_lamp = cyl(0.011, 0.011, 0.012, 6, Color("ff5a30"), x + 0.085, TOP + 0.22, COFFEE_Z + 0.08, null, true)
	_lamp.rotation.z = PI / 2.0
	_lamp.visible = false
