## Suggests how to finish from the current score. Mirrors src/game/checkout.js.
extends RefCounted

const Board := preload("res://game/board.gd")
const Rules := preload("res://game/rules.gd")
const Heat := preload("res://game/heat.gd")

## Singles are far easier than doubles, which are easier than trebles.
const HARDNESS := {"single": 1, "double": 3, "treble": 4, "outer_bull": 4, "bull": 8}

static var _all_beds := []


## Build the shared list of beds before any worker thread asks for it.
static func warm_up() -> void:
	_beds()


static func _beds() -> Array:
	if _all_beds.is_empty():
		for n in range(20, 0, -1):
			_all_beds.append(Board.make_hit(n, 1, "single"))
		for n in range(20, 0, -1):
			_all_beds.append(Board.make_hit(n, 2, "double"))
		for n in range(20, 0, -1):
			_all_beds.append(Board.make_hit(n, 3, "treble"))
		_all_beds.append(Board.make_hit(25, 1, "outer_bull"))
		_all_beds.append(Board.make_hit(25, 2, "bull"))
	return _all_beds


## The easiest list of beds that finishes with the darts in hand, or []. Heat
## and streaks are carried through the search; a spot that is not lit yet
## cannot be known.
static func suggest(state: Dictionary, max_darts: int = 3) -> Array:
	var in_hand := mini(mini(max_darts, 3 - state.visit.size()), state.darts_left)
	if state.cricket or in_hand <= 0 or state.score > 170:
		return []
	var m: Dictionary = state.mods
	var run: int = (state.streak.count + 3) / Heat.STREAK_EVERY * (Heat.STREAK_BONUS + m.underdog)
	var search := {
		"state": state, "in_hand": in_hand,
		"lowest": 1 if state.double_out else 0,  # a score that can never be left
		# The most that can be added to a bed before it is multiplied.
		"flats": m.treble_bonus + 5 + m.scenic + 5 * m.bait + 15 * m.silk + state.house + run,
		"path": [], "before": state.visit.map(func(d): return d.hit),
		"best": [], "best_cost": 1000000,
	}
	_search(search, {
		"dart": state.visit.size(), "last": state.last_number, "hot": state.hot, "heat": state.heat,
		"streak": state.streak, "before": search.before, "left": state.score, "spot": state.flash,
		"explain": false,
	}, 0)
	return search.best


## Could this bed, as the last dart, score exactly what is left? Only skips the
## hopeless ones, to keep the search quick.
static func _can_reach(s: Dictionary, context: Dictionary, bed: Dictionary) -> bool:
	var left: int = context.left
	if bed.value == left:
		return true
	if bed.value * context.heat > left + 1:
		return false
	var top: float = (bed.value + s.flats) * s.state.mods.cap * context.heat \
		* (Heat.FLASH_MULT if context.spot else 1)
	if top >= left:
		return true
	if top * 2.0 < left:
		return false
	var event := Heat.big_event(s.before, bed, s.state.mods)
	return top * Heat.EVENTS.get(event, 1.0) >= left


static func _search(s: Dictionary, context: Dictionary, cost: int) -> void:
	var after: int = s.in_hand - s.path.size() - 1  # darts left once this one lands
	var left: int = context.left
	for bed in _beds():
		var total: int = cost + HARDNESS[bed.ring] + 10  # +10 favours fewer darts
		# A dart never scores less than the bed is worth, so skip ones too big.
		if total >= s.best_cost or bed.value > left:
			continue
		if after == 0 and (not Rules.can_finish_on(s.state, bed) or not _can_reach(s, context, bed)):
			continue
		var scored := Rules.score_hit(s.state, bed, context)
		var rest: int = left - scored.points
		if rest == 0:
			if Rules.can_finish_on(s.state, bed):
				s.best = s.path + [bed]
				s.best_cost = total
		elif after > 0 and rest > s.lowest and total + 11 < s.best_cost:
			s.path.append(bed)
			s.before.append(bed)
			_search(s, {
				"dart": context.dart + 1, "last": bed.number,
				"hot": context.hot + 1 if bed.mult > 1 else 0,
				"heat": scored.heat, "streak": scored.streak, "before": s.before, "left": rest,
				"spot": {}, "explain": false,
			}, total)
			s.path.pop_back()
			s.before.pop_back()
