## What makes the room a pub (src/scene/pub.js): the barkeep and regulars, beer
## pumps, glasses, piano, booth, coat hooks, trophies, clock, specials board,
## dog and cat.
extends "res://scene/props.gd"

const Merge := preload("res://scene/merge.gd")

const DARK := Color("3e2214")
const PIANO := Color("2a1418")  # black-cherry lacquer, unlike the walls
const TRIM := Color("45222a")
const MID := Color("6a3d22")
const RED := Color("6a2420")
const BRASS := Color("b08430")
const IRON := Color("2e2824")
const GLASS := Color("a8c0c8")
const ALE := Color("c88a28")
const FOAM := Color("f2ead0")
const EYE := Color("140c0a")
const Cat := preload("res://scene/cat.gd")
const CAT_AT := Vector3(-2.08, 1.115, 4.26)  # on the bar
const CAT_FACING := 0.95

## The barkeep and regulars are left out for now.
const SHOW_PEOPLE := false

## Blocks walking, on the floor as (x, z).
var colliders: Array[Rect2] = []

var _barkeep := {}
var _regulars: Array[Dictionary] = []
var _ribs: Node3D
var cat: Cat
var _hand: Node3D
var _hearts: Array[Node3D] = []
var _now := 0.0
var _petted_until := 0.0
var _hands: Array[Node3D] = []
var _pendulum: Node3D


func _ready() -> void:
	if SHOW_PEOPLE:
		_people()
	_bar_fittings()
	_booth()
	_piano()
	_walls()
	_animals()
	var moving: Array = _hands + [_pendulum, _ribs]
	for person in _regulars + ([_barkeep] if _barkeep else []):
		moving.append(person.root)
	Merge.merge(self, moving)
	# The cat and the hand are made after merging, as they move.
	cat = Cat.new()
	cat.position = CAT_AT
	cat.rotation.y = CAT_FACING
	add_child(cat)
	cat.build(randi() % Cat.NAMES.size())  # one of the two, each time the pub opens
	_petting_hand()


func _solid(x: float, z: float, w: float, d: float) -> void:
	colliders.append(Rect2(x - w / 2.0, z - d / 2.0, w, d))


func _pint(x: float, y: float, z: float, parent: Node3D = null) -> void:
	cyl(0.032, 0.027, 0.085, 8, ALE, x, y + 0.043, z, parent)
	cyl(0.033, 0.033, 0.018, 8, FOAM, x, y + 0.094, z, parent)
	ring(0.022, 0.006, GLASS, x + 0.036, y + 0.045, z, parent).rotation.x = PI / 2.0


## A low-poly person facing +z. Returns the parts that move. `seat` is the
## height of what they sit on, or 0 to stand.
func _person(x: float, z: float, turn: float, coat: Color, hair: Color, seat := 0.0,
		hat := Color.TRANSPARENT) -> Dictionary:
	var skin := Color("c98e66")
	var trousers := Color("2a2220")
	var root := pivot(x, 0.0, z)
	root.rotation.y = turn
	var hip := seat if seat > 0.0 else 0.92
	for s in [-1.0, 1.0]:
		if seat > 0.0:  # thighs forward, shins down
			limb(Vector3(s * 0.09, hip, 0), Vector3(s * 0.11, hip, 0.3), 0.065, 0.055, trousers, root)
			limb(Vector3(s * 0.11, hip, 0.3), Vector3(s * 0.11, 0.06, 0.32), 0.055, 0.04, trousers, root)
		else:
			limb(Vector3(s * 0.09, hip, 0), Vector3(s * 0.1, 0.06, 0), 0.07, 0.045, trousers, root)
		box(0.09, 0.06, 0.16, DARK, s * 0.11, 0.03, 0.36 if seat > 0.0 else 0.04, root)
	var body := pivot(0.0, hip, 0.0, root)
	cyl(0.17, 0.13, 0.42, 7, coat, 0.0, 0.22, 0.0, body)
	cyl(0.07, 0.17, 0.09, 7, coat, 0.0, 0.47, 0.0, body)
	cyl(0.135, 0.135, 0.05, 7, DARK, 0.0, 0.04, 0.0, body)
	var head := pivot(0.0, 0.62, 0.0, body)
	ball(0.115, skin, 0.0, 0.0, 0.0, head)
	ball(0.022, skin, 0.0, -0.01, 0.115, head)
	for s in [-1.0, 1.0]:
		ball(0.012, EYE, s * 0.042, 0.025, 0.108, head)
	ball(0.118, hair, 0.0, 0.04, -0.028, head).scale = Vector3(1.04, 0.9, 1.0)
	if hat.a > 0.0:
		cyl(0.18, 0.18, 0.016, 10, hat, 0.0, 0.09, 0.0, head)
		cyl(0.085, 0.11, 0.09, 8, hat, 0.0, 0.14, 0.0, head)
	# The left arm rests; the right has its own pivot so it can move.
	limb(Vector3(-0.17, 0.4, 0), Vector3(-0.22, 0.2, 0.08), 0.055, 0.045, coat, body)
	limb(Vector3(-0.22, 0.2, 0.08), Vector3(-0.1, 0.17, 0.28), 0.045, 0.035, coat, body)
	ball(0.035, skin, -0.1, 0.17, 0.3, body)
	var arm := pivot(0.17, 0.4, 0.0, body)
	limb(Vector3.ZERO, Vector3(0.05, -0.2, 0.08), 0.055, 0.045, coat, arm)
	limb(Vector3(0.05, -0.2, 0.08), Vector3(-0.05, -0.2, 0.3), 0.045, 0.035, coat, arm)
	ball(0.035, skin, -0.05, -0.2, 0.32, arm)
	return {"root": root, "body": body, "head": head, "arm": arm}


func _people() -> void:
	# The barkeep polishes a glass behind the bar and watches you.
	_barkeep = _person(-2.4, 3.3, PI / 2.0, Color("8a8478"), Color("5a4634"))
	box(0.22, 0.32, 0.02, Color("d8cfb8"), 0.0, 0.14, 0.155, _barkeep.body)
	for s in [-1.0, 1.0]:
		ball(0.03, Color("5a4634"), s * 0.03, -0.045, 0.1, _barkeep.head).scale = Vector3(1.4, 0.6, 0.6)
	cyl(0.035, 0.03, 0.09, 8, GLASS, -0.07, -0.17, 0.35, _barkeep.arm)
	box(0.08, 0.05, 0.06, Color("e8e0d0"), -0.05, -0.2, 0.34, _barkeep.arm)
	_solid(-2.4, 3.3, 0.35, 0.35)

	# Three regulars: at a table, in the booth and at the bar.
	_regulars = [
		_person(1.72, 4.12, -1.15, Color("2f4a6a"), Color("2a1a12"), 0.53, Color("241a16")),
		_person(2.72, 5.0, -PI / 2.0, Color("5a2f3a"), Color("8a8680"), 0.53),
		_person(-1.6, 3.8, -PI / 2.0, Color("3f5a34"), Color("9a5a28"), 0.69, Color("5a4028")),
	]
	for regular in _regulars:
		_pint(-0.05, -0.2, 0.34, regular.arm)


func _bar_fittings() -> void:
	# Beer pumps with painted badges.
	box(0.1, 0.03, 0.5, BRASS, -2.02, 1.13, 2.55)
	var badges := [Color("8a2a20"), Color("1f6b3e"), Color("2f4a8a")]
	for i in 3:
		var z := 2.38 + i * 0.17
		cyl(0.022, 0.028, 0.07, 8, BRASS, -2.02, 1.18, z)
		cyl(0.016, 0.011, 0.17, 8, DARK, -2.02, 1.3, z)
		box(0.025, 0.07, 0.055, badges[i], -2.0, 1.34, z)
		ball(0.018, BRASS, -2.02, 1.4, z)
	# Drip tray, pints, clean glasses and a bar towel.
	box(0.2, 0.012, 0.6, IRON, -2.02, 1.122, 2.55)
	for z in [1.6, 3.55, 3.85]:
		_pint(-1.98, 1.115, z)
	for i in 6:
		cyl(0.025, 0.02, 0.07, 7, GLASS, -2.24, 1.15, 1.45 + i * 0.07)
	box(0.3, 0.008, 0.2, RED, -2.03, 1.12, 3.15)
	# A rack of hanging glasses over the counter.
	for x in [-2.18, -1.98]:
		box(0.03, 0.03, 2.3, DARK, x, 2.8, 2.9)
	for z in [1.8, 2.9, 4.0]:
		box(0.015, 0.18, 0.015, IRON, -2.08, 2.9, z)
	for i in 13:
		for x in [-2.14, -2.02]:
			cyl(0.004, 0.004, 0.05, 5, GLASS, x, 2.76, 1.9 + i * 0.16)
			cyl(0.012, 0.032, 0.07, 7, GLASS, x, 2.7, 1.9 + i * 0.16)
	# A cask stack at the back end of the bar.
	for at in [Vector2(0.2, 4.72), Vector2(0.2, 5.08), Vector2(0.54, 4.9)]:
		var cask := pivot(-2.72, at.x, at.y)
		cask.rotation.z = PI / 2.0
		cyl(0.17, 0.14, 0.24, 10, MID, 0.0, 0.12, 0.0, cask)
		cyl(0.14, 0.17, 0.24, 10, MID, 0.0, -0.12, 0.0, cask)
		for h in [-0.17, 0.0, 0.17]:
			cyl(0.175, 0.175, 0.03, 10, IRON, 0.0, h, 0.0, cask)
	_solid(-2.72, 4.9, 0.55, 0.75)

	# Specials board on the left wall.
	box(0.02, 0.54, 0.62, Color("1b211f"), -2.94, 1.72, 4.95)
	var items := ["TONIGHT", "ALE  3", "RUM  5", "STEW 4", "PIE  2"]
	for i in items.size():
		lettering(items[i], 0.085, Color("e8e4d4"), -2.925, 1.91 - i * 0.095, 4.95, PI / 2.0)


func _booth() -> void:
	box(0.4, 0.07, 0.95, RED, 2.76, 0.48, 5.0)
	box(0.4, 0.42, 0.95, DARK, 2.76, 0.23, 5.0)
	box(0.09, 0.66, 0.95, RED, 2.93, 0.86, 5.0)
	for z in [4.5, 5.5]:
		box(0.5, 1.2, 0.07, MID, 2.72, 0.6, z)
		ball(0.05, BRASS, 2.5, 1.22, z)
	box(0.4, 0.05, 0.6, MID, 2.18, 0.72, 5.0)
	cyl(0.04, 0.06, 0.7, 6, DARK, 2.18, 0.36, 5.0)
	_pint(2.1, 0.745, 4.82)
	cyl(0.09, 0.07, 0.02, 10, Color("b8b0a0"), 2.16, 0.755, 5.18)
	ball(0.05, Color("a87438"), 2.16, 0.785, 5.18)
	_solid(2.55, 5.0, 0.95, 1.07)


func _piano() -> void:
	var x := -2.2
	box(1.2, 0.09, 0.4, TRIM, x, 0.045, 5.75)  # plinth on the floor
	box(1.15, 0.87, 0.34, PIANO, x, 0.525, 5.75)
	box(1.22, 0.05, 0.4, TRIM, x, 0.985, 5.75)  # lid
	box(0.98, 0.4, 0.012, TRIM, x, 0.38, 5.575)  # lower panel
	box(0.92, 0.34, 0.014, PIANO, x, 0.38, 5.572)
	box(1.15, 0.07, 0.2, TRIM, x, 0.74, 5.52)  # key bed
	box(1.02, 0.02, 0.13, Color("e8e0cc"), x, 0.79, 5.5)
	for i in 26:
		if i % 7 != 2 and i % 7 != 6:
			box(0.018, 0.022, 0.07, IRON, x - 0.49 + i * 0.039, 0.805, 5.525)
	for dx in [-0.54, 0.54]:
		box(0.07, 0.72, 0.07, PIANO, x + dx, 0.36, 5.47)
		box(0.1, 0.05, 0.1, TRIM, x + dx, 0.025, 5.47)
	for dx in [-0.07, 0.07]:
		box(0.045, 0.018, 0.09, BRASS, x + dx, 0.095, 5.54)  # pedals
	box(0.24, 0.17, 0.008, Color("d8cfa8"), x, 0.9, 5.565)  # sheet music
	cyl(0.17, 0.17, 0.05, 8, RED, x, 0.5, 5.22)
	cyl(0.03, 0.09, 0.47, 6, PIANO, x, 0.24, 5.22)
	_pint(x + 0.42, 1.015, 5.72)
	_solid(x, 5.66, 1.25, 0.62)
	_solid(x, 5.22, 0.36, 0.36)


func _walls() -> void:
	# Coat hooks by the door.
	box(0.44, 0.07, 0.04, MID, 0.82, 1.72, 5.9)
	for coat in [[0.7, Color("2c3a2a"), 0.75], [0.94, Color("4a2a22"), 0.62]]:
		ball(0.022, BRASS, coat[0], 1.71, 5.86)
		cyl(0.045, 0.13, coat[2], 6, coat[1], coat[0], 1.68 - coat[2] / 2.0, 5.86)
		for side in [-0.08, 0.08]:
			box(0.05, 0.3, 0.05, coat[1], coat[0] + side, 1.46, 5.85)
	cyl(0.13, 0.13, 0.015, 10, Color("1c1410"), 0.82, 1.84, 5.86)
	cyl(0.065, 0.08, 0.08, 8, Color("1c1410"), 0.82, 1.88, 5.86)

	# A clock over the door, showing the real time, with a swinging pendulum.
	box(0.36, 0.36, 0.08, MID, 0.0, 2.52, 5.9)
	cyl(0.15, 0.15, 0.02, 14, Color("e8dcc0"), 0.0, 2.52, 5.85).rotation.x = PI / 2.0
	for size in [Vector2(0.018, 0.08), Vector2(0.01, 0.125)]:
		var hand := pivot(0.0, 2.52, 5.835)
		box(size.x, size.y, 0.005, IRON, 0.0, size.y / 2.0 - 0.01, 0.0, hand)
		_hands.append(hand)
	_pendulum = pivot(0.0, 2.34, 5.86)
	box(0.008, 0.11, 0.008, BRASS, 0.0, -0.055, 0.0, _pendulum)
	ball(0.032, BRASS, 0.0, -0.12, 0.0, _pendulum)

	# Trophy shelf between the dart wall and the upgrade table.
	for y in [1.45, 1.82]:
		box(0.16, 0.03, 0.62, MID, 2.9, y, 2.68)
	for cup in [[1.47, 2.5, 1.0], [1.47, 2.82, 0.75], [1.84, 2.66, 1.2], [1.84, 2.45, 0.7], [1.84, 2.88, 0.8]]:
		var y: float = cup[0]
		var z: float = cup[1]
		var s: float = cup[2]
		cyl(0.03 * s, 0.045 * s, 0.025 * s, 8, DARK, 2.88, y + 0.012 * s, z)
		cyl(0.008 * s, 0.008 * s, 0.05 * s, 6, BRASS, 2.88, y + 0.05 * s, z)
		cyl(0.05 * s, 0.02 * s, 0.08 * s, 8, BRASS, 2.88, y + 0.115 * s, z)

	# Antlers on the chimney.
	box(0.18, 0.22, 0.05, MID, 1.85, 2.05, 5.77)
	ball(0.07, Color("8a6a48"), 1.85, 2.02, 5.72)
	var tines := [[Vector2(0.03, 2.08), Vector2(0.2, 2.2)], [Vector2(0.2, 2.2), Vector2(0.34, 2.38)],
		[Vector2(0.2, 2.2), Vector2(0.35, 2.2)], [Vector2(0.13, 2.15), Vector2(0.14, 2.34)]]
	for s in [-1.0, 1.0]:
		for tine in tines:
			limb(Vector3(1.85 + s * tine[0].x, tine[0].y, 5.72), Vector3(1.85 + s * tine[1].x, tine[1].y, 5.7),
				0.018, 0.01, Color("d8c9a8"))

	# Framed portraits: x, y, z, turn, width, height.
	var pictures := [[-2.93, 1.75, 0.55, PI / 2.0, 0.22, 0.28], [-2.93, 2.1, 0.9, PI / 2.0, 0.18, 0.18],
		[-2.93, 1.65, 5.55, PI / 2.0, 0.24, 0.2], [2.93, 2.05, 0.4, -PI / 2.0, 0.2, 0.26],
		[2.93, 1.55, 0.45, -PI / 2.0, 0.24, 0.18], [-1.25, 1.75, 5.93, PI, 0.22, 0.26],
		[-0.88, 2.1, 5.93, PI, 0.2, 0.2]]
	for i in pictures.size():
		_picture(pictures[i], i)

	# The pub's name, over the dartboard wall.
	box(1.5, 0.28, 0.02, BRASS, 0.0, 2.55, -0.035)
	box(1.46, 0.24, 0.022, Color("23361f"), 0.0, 2.55, -0.032)
	lettering("THE SOGGY BARREL", 0.15, Color("f2c14e"), 0.0, 2.55, -0.018)

	# Rug by the fire and a wood pile.
	box(1.25, 0.008, 0.75, RED, 1.7, 0.005, 5.15)
	box(1.1, 0.009, 0.6, Color("8a6a34"), 1.7, 0.006, 5.15)
	for at in [Vector2(2.72, 0.07), Vector2(2.84, 0.07), Vector2(2.78, 0.17)]:
		cyl(0.055, 0.055, 0.34, 7, DARK, at.x, at.y, 5.75).rotation.x = PI / 2.0


func _picture(spec: Array, kind: int) -> void:
	var holder := pivot(spec[0], spec[1], spec[2])
	holder.rotation = Vector3(0.0, spec[3], sin(kind * 2.6) * 0.045)  # a little crooked
	var w: float = spec[4]
	var h: float = spec[5]
	var sky: Color = [Color("7a8a8a"), Color("8a7a5a"), Color("5a6a7a")][kind % 3]
	var coat: Color = [Color("3a2416"), Color("5a2420"), Color("222a44")][kind % 3]
	box(w, h, 0.008, sky, 0.0, 0.0, 0.01, holder)
	box(w, h * 0.35, 0.01, Color("3a4a30"), 0.0, -h * 0.32, 0.011, holder)
	box(w * 0.4, h * 0.5, 0.012, coat, 0.0, -h * 0.22, 0.012, holder)
	box(w * 0.25, h * 0.25, 0.014, Color("c89a72"), 0.0, h * 0.15, 0.013, holder)
	for edge in [[w + 0.05, 0.028, 0.0, h / 2.0], [w + 0.05, 0.028, 0.0, -h / 2.0],
			[0.028, h, -w / 2.0, 0.0], [0.028, h, w / 2.0, 0.0]]:
		box(edge[0], edge[1], 0.035, BRASS, edge[2], edge[3], 0.012, holder)


func _animals() -> void:
	# A dog by the fire.
	var fur := Color("8a5a32")
	var dog := pivot(1.45, 0.08, 5.2)
	_ribs = pivot(0.0, 0.0, 0.0, dog)
	ball(0.13, fur, 0.0, 0.02, 0.0, _ribs).scale = Vector3(1.55, 0.72, 1.0)
	ball(0.085, fur, 0.24, 0.0, -0.06, dog)
	box(0.09, 0.05, 0.065, fur, 0.32, -0.025, -0.08, dog)
	ball(0.018, IRON, 0.37, -0.02, -0.085, dog)
	for dz in [-0.06, 0.06]:
		box(0.04, 0.09, 0.025, Color("5a3820"), 0.22, 0.02, -0.06 + dz, dog)
	limb(Vector3(-0.18, -0.02, 0.04), Vector3(-0.3, -0.04, -0.12), 0.03, 0.015, fur, dog)
	_solid(1.5, 5.18, 0.5, 0.3)

## Swap to the other cat. Returns its name.
func next_cat() -> String:
	cat.build((cat.design + 1) % Cat.NAMES.size())
	return Cat.NAMES[cat.design]


## A hand to stroke the cat with, and hearts to show it likes it.
func _petting_hand() -> void:
	var skin := Color("c98e66")
	_hand = pivot(-2.07, 1.27, 4.24)
	box(0.075, 0.022, 0.07, skin, 0.01, 0.0, 0.0, _hand)
	for i in 4:
		limb(Vector3(-0.025, 0.0, -0.027 + i * 0.018), Vector3(-0.075, -0.018, -0.027 + i * 0.018),
			0.01, 0.008, skin, _hand)
	limb(Vector3(0.0, -0.005, 0.035), Vector3(-0.035, -0.035, 0.055), 0.012, 0.009, skin, _hand)
	limb(Vector3(0.04, 0.005, -0.012), Vector3(0.085, 0.06, -0.11), 0.022, 0.026, skin, _hand)
	limb(Vector3(0.085, 0.06, -0.11), Vector3(0.17, 0.12, -0.27), 0.031, 0.037, Color("8a8478"), _hand)
	_hand.visible = false
	var pink := Color("ff5a7a")
	for i in 3:
		var heart := pivot(-2.05, 1.35, 4.25)
		var rows := [".#.#.", "#####", ".###.", "..#.."]
		for row in rows.size():
			for column in 5:
				if rows[row][column] == "#":
					box(0.012, 0.012, 0.012, pink, 0.0, -row * 0.012, (column - 2) * 0.012, heart, true)
		heart.visible = false
		_hearts.append(heart)


## Stroke the cat. False if that is already happening.
func pet(from: Vector3) -> bool:
	if _now < _petted_until:
		return false
	var towards := atan2(from.x - _hand.position.x, from.z - _hand.position.z)
	_hand.rotation.y = towards + 1.0 - atan2(0.17, -0.27)  # the way the arm is built
	_petted_until = _now + 2.6
	return true


func _animate_petting(delta: float) -> void:
	var left := maxf(0.0, _petted_until - _now)
	var since := 2.6 - left
	var petting := left > 0.0
	_hand.visible = petting
	if petting:
		# Three strokes from head to tail, lifting on the way back.
		var stroke := fmod(since * 1.15, 1.0)
		var down := stroke < 0.65
		var along := stroke / 0.65 if down else 1.0 - (stroke - 0.65) / 0.35
		# Over the top of the head, down the nape and along the back.
		var over := Vector3(0.0, 0.352, 0.08).bezier_interpolate(Vector3(0.0, 0.36, 0.02),
			Vector3(0.0, 0.27, -0.008), Vector3(0.0, 0.18, -0.065), along)
		if not down:
			over += Vector3(0.0, sin((stroke - 0.65) / 0.35 * PI) * 0.05, 0.0)
		_hand.position = cat.transform * over
	cat.animate(_now, delta, left > 0.6)
	for i in _hearts.size():
		var rise := since - 0.4 - i * 0.55
		var heart := _hearts[i]
		heart.visible = petting and rise > 0.0 and rise < 1.1
		heart.position = CAT_AT + Vector3(0.04 + sin(rise * 5.0 + i) * 0.03, 0.4 + rise * 0.2, i * 0.05 - 0.03)


## `t` is seconds since the room opened; `player` is where to look.
func animate(t: float, player: Vector3) -> void:
	var delta := clampf(t - _now, 0.0, 0.1)
	_now = t
	# The barkeep's head follows you while the glass gets polished.
	if _barkeep:
		var root: Node3D = _barkeep.root
		var towards := atan2(player.x - root.position.x, player.z - root.position.z)
		_barkeep.head.rotation.y = clampf(wrapf(towards - root.rotation.y, -PI, PI), -1.0, 1.0)
		_barkeep.arm.rotation.y = sin(t * 5.0) * 0.09
		_barkeep.body.position.y = 0.92 + sin(t * 1.6) * 0.004
	for i in _regulars.size():
		var regular := _regulars[i]
		# Now and then each one lifts their pint.
		var cycle := fmod(t + i * 3.7, 9.0 + i * 2.0)
		var drink := sin(cycle / 2.0 * PI) if cycle < 2.0 else 0.0
		regular.arm.rotation.x = -drink * 1.25
		regular.head.rotation.x = -drink * 0.3
		regular.head.rotation.y = sin(t * 0.3 + i * 2.0) * 0.4 * (1.0 - drink)
		regular.body.scale.y = 1.0 + sin(t * 1.7 + i) * 0.008
	_ribs.scale.y = 1.0 + sin(t * 1.8) * 0.06
	_animate_petting(delta)
	var now := Time.get_time_dict_from_system()
	var minutes: float = now.minute + now.second / 60.0
	# Clockwise, seen from the room (the clock faces -z).
	_hands[0].rotation.z = (now.hour % 12 + minutes / 60.0) / 12.0 * TAU
	_hands[1].rotation.z = minutes / 60.0 * TAU
	_pendulum.rotation.z = sin(t * PI) * 0.25
