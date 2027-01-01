## Suggests how to finish from the current score. Mirrors src/game/checkout.js.
extends RefCounted

const Board := preload("res://game/board.gd")
const Rules := preload("res://game/rules.gd")

## Singles are far easier than doubles, which are easier than trebles.
const HARDNESS := {"single": 1, "double": 3, "treble": 4, "outer_bull": 4, "bull": 8}


static func _beds() -> Array:
	var numbers := Board.SECTORS.duplicate()
	numbers.sort()
	numbers.reverse()
	var beds := []
	for n in numbers:
		beds.append(Board.make_hit(n, 1, "single"))
	for n in range(20, 0, -1):
		beds.append(Board.make_hit(n, 2, "double"))
	for n in range(20, 0, -1):
		beds.append(Board.make_hit(n, 3, "treble"))
	beds.append(Board.make_hit(25, 1, "outer_bull"))
	beds.append(Board.make_hit(25, 2, "bull"))
	return beds


## The easiest list of beds that finishes with the darts in hand, or [].
static func suggest(state: Dictionary) -> Array:
	var in_hand := mini(3 - state.visit.size(), state.darts_left)
	# The most any single dart can be worth, used to skip hopeless branches.
	var most := ceili((60 + state.mods.treble_bonus + 5) * state.mods.cap)
	if in_hand <= 0 or state.score > most * in_hand:
		return []
	var search := {
		"state": state, "beds": _beds(), "in_hand": in_hand, "most": most,
		"extra": state.mods.treble_bonus + 5,  # the most added to a bed before bonuses
		"lowest": 1 if state.double_out else 0,  # a score that can never be left
		"path": [], "best": [], "best_cost": 1000000,
		"points": {},  # what each bed scores, by its place in the visit
	}
	_search(search, state.score, state.visit.size(), state.last_number, state.hot, 0)
	return search.best


static func _search(s: Dictionary, left: int, dart: int, last: int, hot: int, cost: int) -> void:
	var after: int = s.in_hand - s.path.size() - 1  # darts left once this one lands
	# Everything besides the bed that changes what it scores, as one number.
	var place := (dart + 3 * (mini(hot, 3) + 4 * (last + 1))) * 100
	for i in s.beds.size():
		var bed: Dictionary = s.beds[i]
		var total: int = cost + HARDNESS[bed.ring] + 10  # +10 favours fewer darts
		# A dart never scores less than the bed is worth, so skip ones too big.
		if total >= s.best_cost or bed.value > left:
			continue
		var top: float = (bed.value + s.extra) * s.state.mods.cap  # the most it can score
		# Too small to finish with, and no use as a stepping stone either.
		if left > top and (after == 0 or total + 11 >= s.best_cost or left - top > s.most * after):
			continue
		if after == 0 and not Rules.can_finish_on(s.state, bed):
			continue
		var points: int = s.points.get(place + i, -1)
		if points < 0:
			points = Rules.score_hit(s.state, bed, dart, last, hot).points
			s.points[place + i] = points
		var rest := left - points
		if rest == 0:
			if Rules.can_finish_on(s.state, bed):
				s.best = s.path + [bed]
				s.best_cost = total
		elif after > 0 and rest > s.lowest and rest <= s.most * after and total + 11 < s.best_cost:
			s.path.append(bed)
			_search(s, rest, dart + 1, bed.number, hot + 1 if bed.mult > 1 else 0, total)
			s.path.pop_back()
