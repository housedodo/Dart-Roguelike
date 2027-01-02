## Heat, streaks, big events and the flashing spot. All tuning is here.
## Mirrors src/game/heat.js.
extends RefCounted

const Board := preload("res://game/board.gd")

const MAX := 5.0
## The 25 builds none: it is big and safe, and made the bull route unbeatable.
const GAIN := {"treble": 0.2, "double": 0.1, "bull": 0.3}
const EVENTS := {"180": 1.5, "Shanghai": 2.0, "Big Fish": 2.0}  # each multiplies Heat
const STREAK_EVERY := 3
const STREAK_BONUS := 5  # +5 per full set of three
const FLASH_MULT := 4
const HOUSE_MIN := 1     # "+x on every dart", rolled per run
const HOUSE_MAX := 5


## An index below `size`. `random` returns 0 up to 1, or is left empty.
static func pick_index(random: Callable, size: int) -> int:
	var roll: float = random.call() if random.is_valid() else randf()
	return mini(int(roll * size), size - 1)


## A big event needs all three darts of a turn, as physically thrown.
## Returns "" when the dart completes none.
static func big_event(before: Array, hit: Dictionary, mods: Dictionary) -> String:
	if before.size() != 2:
		return ""
	var three := before + [hit]
	var t20 := 0
	var eye := 0
	var high := 0
	var same := true
	var beds := {}
	for h in three:
		if h.label == "T20":
			t20 += 1
		if h.label == "Bull" or (mods.wide_net and h.label == "25"):
			eye += 1
		if h.number == 20 or h.number == 19:
			high += 1
		if h.number != hit.number:
			same = false
		beds[h.mult] = true
	if t20 == 3:
		return "180"
	var fish: int = high if mods.wide_net else t20
	if fish == 2 and eye == 1:
		return "Big Fish"
	if hit.number >= 1 and hit.number <= 20 and same:
		if beds.size() == 3 or (mods.shortcut and beds.size() == 2 and beds.has(2)):
			return "Shanghai"
	return ""


## The shows one more dart could still bring: each name with the beds that would
## do it, as {name: [bed, ...]}. Only with two darts of the turn thrown.
static func on_for(before: Array, mods: Dictionary) -> Dictionary:
	var out := {}
	if before.size() != 2:
		return out
	for spot in spots():
		var hit := Board.make_hit(spot.number, spot.mult, spot.ring)
		var event := big_event(before, hit, mods)
		if event == "Big Fish" or event == "Shanghai":
			if not out.has(event):
				out[event] = []
			out[event].append(hit)
	return out


## The most that can be left, by darts thrown, for nine darts at 501 to be on.
const NINE_PACE := {3: 350, 4: 290, 5: 230, 6: 170, 7: 110, 8: 50}


static func nine_is_on(mode: String, thrown: int, score: int) -> bool:
	return mode == "501" and NINE_PACE.has(thrown) and score <= NINE_PACE[thrown]


static func is_nine_darter(mode: String, thrown: int, won: bool) -> bool:
	return won and mode == "501" and thrown <= 9


## Every bed the spot can light up.
static func spots() -> Array:
	var all := []
	for number in Board.SECTORS:
		all.append({"number": number, "ring": "single", "mult": 1})
		all.append({"number": number, "ring": "double", "mult": 2})
		all.append({"number": number, "ring": "treble", "mult": 3})
	all.append({"number": 25, "ring": "outer_bull", "mult": 1})
	all.append({"number": 25, "ring": "bull", "mult": 2})
	return all


## An empty `spot` means nothing is lit.
static func on_spot(spot: Dictionary, hit: Dictionary) -> bool:
	return not spot.is_empty() and spot.number == hit.number and spot.ring == hit.ring


## A random bed, never the one that was lit last time.
static func roll_spot(random: Callable, previous: Dictionary) -> Dictionary:
	var pool := spots().filter(func(s): return not on_spot(previous, s))
	return pool[pick_index(random, pool.size())]


static func roll_house_bonus(random := Callable()) -> int:
	return HOUSE_MIN + pick_index(random, HOUSE_MAX - HOUSE_MIN + 1)
