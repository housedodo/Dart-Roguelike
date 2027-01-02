## House challenges: from the second game on, each game is played under one of
## these, never the same twice in a run. Some stop beds counting, some make the
## throw or the board harder. Bulls count under every rule about numbers.
extends RefCounted

const Board := preload("res://game/board.gd")

## `share` of the budget is lent on top of it to make up for the rule, `mods` change
## the hand or board, and `cricket` marks the ones cricket can be played under.
const LIST := {
	"odds": {"name": "Odds Only", "text": "Even numbers don’t count.", "share": 0.1},
	"tenUp": {"name": "Nothing Under Ten", "text": "Numbers 1 to 9 don’t count.", "share": 0.14},
	"topShelf": {"name": "Top Shelf Closed", "text": "18, 19 and 20 don’t count.", "share": 0.14},
	"noTrebles": {"name": "No Trebles", "text": "A treble only counts as a single.", "share": 0.29,
		"cricket": true},
	"rightHalf": {"name": "Half a Board", "text": "Only the right half of the board counts.", "share": 0.14},
	"darkOnly": {"name": "Dark Wedges", "text": "Only numbers on black wedges count.", "share": 0.1},
	"noRepeat": {"name": "No Repeats", "text": "A number you already scored this turn doesn’t count.", "share": 0.0},
	"noNeighbour": {"name": "Keep Your Distance", "text": "A number next door to your last dart doesn’t count.",
		"share": 0.0},
	"coldHand": {"name": "Cold Hand", "text": "The first dart of every turn doesn’t count.", "share": 0.5,
		"cricket": true},
	"shaky": {"name": "Rough Seas", "text": "The floor rolls: 25% more wobble.", "share": 0.12,
		"mods": {"sway": 0.25}, "cricket": true},
	"thinWires": {"name": "Thin Wires", "text": "Double and treble rings are 30% thinner.", "share": 0.14,
		"mods": {"double_width": -0.3, "treble_width": -0.3}, "cricket": true},
	"shortMeasure": {"name": "Short Measure", "text": "Two darts fewer.", "share": 0.0,
		"mods": {"extra_darts": -2}, "cricket": true},
}


## One challenge for each game of `modes`, "" for the first. `random` returns 0
## up to 1.
static func roll(modes: Array, random := Callable()) -> Array:
	var out := [""]
	for i in range(1, modes.size()):
		var pool := LIST.keys().filter(func(id):
			return id not in out and (modes[i] != "cricket" or LIST[id].get("cricket", false)))
		var at: float = random.call() if random.is_valid() else randf()
		out.append(pool[mini(int(at * pool.size()), pool.size() - 1)])
	return out


## Is the number itself barred, whatever the ring?
static func bars_number(id: String, number: int) -> bool:
	if number < 1 or number > 20:
		return false
	var at := Board.SECTORS.find(number)  # clockwise from the top
	match id:
		"odds": return number % 2 == 0
		"tenUp": return number < 10
		"topShelf": return number >= 18
		"rightHalf": return at > 10 or at == 0
		"darkOnly": return at % 2 == 1
	return false


## The hit as the rules count it: {} when it scores nothing. `before` holds the
## hits earlier in the turn, `last` the number of the dart before this one.
static func counted(id: String, hit: Dictionary, before: Array, last: int) -> Dictionary:
	if bars_number(id, hit.number):
		return {}
	match id:
		"noTrebles":
			if hit.ring == "treble":
				return Board.make_hit(hit.number, 1, "single")
		"noRepeat":
			if before.any(func(h): return h.number == hit.number):
				return {}
		"noNeighbour":
			var a := Board.SECTORS.find(hit.number)
			var b := Board.SECTORS.find(last)
			if a >= 0 and b >= 0 and (absi(a - b) == 1 or absi(a - b) == 19):
				return {}
		"coldHand":
			if before.is_empty():
				return {}
	return hit
