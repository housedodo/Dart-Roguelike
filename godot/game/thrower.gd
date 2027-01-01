## Aiming and throwing, in board millimetres. Hold to focus: the wobble
## tightens, stays steady, then the arm tires. Mirrors src/input/throw.js;
## the scene feeds it input, so it has no node dependencies.
extends RefCounted

const Config := preload("res://game/config.gd")

var aim := Vector2.ZERO
var wobble := Vector2.ZERO
var holding := false
var held := 0.0
var mods := {"sway": 1.0, "scatter": 1.0, "hold_time": 0.0}
var _clock := 0.0


static func wobble_size(time_held: float, hand: Dictionary) -> float:
	var t: Dictionary = Config.THROW
	var steady_until: float = t.focus_time + t.hold_time + hand.hold_time
	var size: float = t.sway_focused
	if time_held < t.focus_time:
		size = lerpf(t.sway_start, t.sway_focused, smoothstep(0.0, 1.0, time_held / t.focus_time))
	elif time_held >= steady_until:
		size = lerpf(t.sway_focused, t.sway_tired, minf(1.0, (time_held - steady_until) / t.tire_time))
	return size * maxf(0.5, hand.sway)


func point_at(target: Vector2) -> void:
	aim = target.limit_length(230.0)


func press() -> void:
	holding = true
	held = 0.0


func cancel() -> void:
	holding = false
	held = 0.0


## Returns where the dart lands.
func release() -> Vector2:
	# Box-Muller: a small random error on top of the visible wobble.
	var r: float = sqrt(-2.0 * log(1.0 - randf())) * Config.THROW.scatter * maxf(0.4, mods.scatter)
	var impact := aim + wobble + Vector2.from_angle(randf() * TAU) * r
	cancel()
	return impact


func update(delta: float) -> void:
	_clock += delta
	if holding:
		held += delta
	var size := wobble_size(held if holding else 0.0, mods)
	# Two mismatched waves per axis: readable, but never quite repeating.
	wobble.x = size * (sin(_clock * 2.3) * 0.65 + sin(_clock * 5.1 + 1.0) * 0.35)
	wobble.y = size * (cos(_clock * 1.9) * 0.65 + sin(_clock * 4.3 + 2.0) * 0.35)


func focused() -> bool:
	return holding and held >= Config.THROW.focus_time and not tired()


func tired() -> bool:
	return holding and held > Config.THROW.focus_time + Config.THROW.hold_time + mods.hold_time
