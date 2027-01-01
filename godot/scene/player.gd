## Walking around the tavern: WASD or arrows (Shift is faster), mouse to look.
## Mirrors src/player.js.
extends RefCounted

const EYE := 1.68
const RADIUS := 0.22
const START := Vector3(0.0, EYE, 4.3)

var position := START
var yaw := 0.0
var pitch := -0.02
var colliders: Array[Rect2] = []  # on the floor, as (x, z)
var bounds := Rect2()
var _walked := 0.0


func reset() -> void:
	position = START
	yaw = 0.0
	pitch = -0.02


func turn(relative: Vector2) -> void:
	yaw -= relative.x * 0.0023
	pitch = clampf(pitch - relative.y * 0.0023, -1.2, 1.2)


func blocked(at: Vector2) -> bool:
	if not bounds.grow(-RADIUS).has_point(at):
		return true
	for box in colliders:
		if box.grow(RADIUS).has_point(at):
			return true
	return false


func update(delta: float) -> void:
	var forward := _held(KEY_W, KEY_UP) - _held(KEY_S, KEY_DOWN)
	var side := _held(KEY_D, KEY_RIGHT) - _held(KEY_A, KEY_LEFT)
	if forward != 0 or side != 0:
		var speed := 2.6 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.6
		var step := Vector2(side, -forward).normalized().rotated(-yaw) * speed * delta
		walk(step)


## One axis at a time, so walls and tables let you slide along them.
func walk(step: Vector2) -> void:
	if not blocked(Vector2(position.x + step.x, position.z)):
		position.x += step.x
	if not blocked(Vector2(position.x, position.z + step.y)):
		position.z += step.y
	_walked += step.length()
	position.y = EYE + sin(_walked * 9.0) * 0.012


func _held(first: Key, second: Key) -> int:
	return int(Input.is_physical_key_pressed(first) or Input.is_physical_key_pressed(second))
