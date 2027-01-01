## All tuning numbers live here. Mirrors src/game/config.js.
extends RefCounted

const START_SCORE := 501

const STAGES := [
	{"name": "Warm-up", "darts": 30, "double_out": false},
	{"name": "House Rules", "darts": 27, "double_out": false},
	{"name": "Regulars’ Night", "darts": 24, "double_out": false},
	{"name": "Pub League", "darts": 21, "double_out": true},
	{"name": "The Captain’s Table", "darts": 18, "double_out": true},
]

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
	"double": 2, "treble": 3, "outer_bull": 2, "bull": 6,
	"ton": 4, "ton_forty": 8, "maximum": 15,
	"stage_clear": 14, "per_spare_dart": 1,
}

## Hard ceiling on the combined percentage bonus of a single dart.
const BONUS_CAP := 1.5
