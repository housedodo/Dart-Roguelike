## All tuning numbers live here. Mirrors src/game/config.js.
extends RefCounted

## The five games of a run. The dart budget depends on which game gets chalked
## up; cricket counts marks instead of points.
const STAGES := [
	{"name": "Warm-up", "double_out": false},
	{"name": "House Rules", "double_out": false},
	{"name": "Regulars’ Night", "double_out": false},
	{"name": "Pub League", "double_out": true},
	{"name": "The Captain’s Table", "double_out": true},
]

const MODES := {
	"301": {"title": "301", "start": 301, "darts": [21, 15, 12, 12, 9]},
	"501": {"title": "501", "start": 501, "darts": [30, 24, 21, 18, 15]},
	"701": {"title": "701", "start": 701, "darts": [36, 30, 27, 24, 21]},
	"cricket": {"title": "Cricket", "numbers": [20, 19, 18, 17, 16, 15, 25], "marks": 3,
		"darts": [39, 33, 27, 24, 21]},
}

## Hand behaviour, in millimetres on the board and seconds of holding.
const THROW := {
	"sway_start": 42.0,
	"sway_focused": 11.0,
	"sway_tired": 48.0,
	"focus_time": 0.9,
	"hold_time": 1.6,
	"tire_time": 2.0,
	"scatter": 5.5,
}

## Gold is paid for what the dart physically hit, never for boosted points.
const GOLD := {
	"double": 1, "treble": 2, "outer_bull": 1, "bull": 4,
	"ton": 3, "ton_forty": 6, "maximum": 12,
	"stage_clear": 6, "per_spare_dart": 0.5,
}

## Hard ceiling on the combined percentage bonus of a single dart.
const BONUS_CAP := 1.5


## A short game to open, then anything, with no cricket twice running.
## `random` returns 0 up to 1, so tests and the simulator can seed it.
static func roll_modes(random := Callable()) -> Array:
	var pick := func(pool: Array) -> String:
		var roll: float = random.call() if random.is_valid() else randf()
		return pool[mini(int(roll * pool.size()), pool.size() - 1)]
	var modes := [pick.call(["301", "501"])]
	while modes.size() < STAGES.size():
		var next: String = pick.call(["501", "501", "301", "701", "cricket"])
		if next != "cricket" or modes.back() != "cricket":
			modes.append(next)
	return modes
