## Gold orders: small numbers that are worth nothing on the scoreboard but pay
## in gold. Three are chalked up each game and each pays once.
## Mirrors src/game/orders.js.
extends RefCounted

const Heat := preload("res://game/heat.gd")

const ORDERS := [
	{"id": "count", "name": "One Two Three", "text": "1, then 2, then 3", "gold": 16, "goal": 3},
	{"id": "breakfast", "name": "Bed and Breakfast", "text": "20, 5 and 1 in one turn", "gold": 8, "goal": 3},
	{"id": "sevens", "name": "Lucky Sevens", "text": "Hit 7 three times", "gold": 12, "goal": 3},
	{"id": "change", "name": "Small Change", "text": "Three different of 1-6 in one turn", "gold": 12, "goal": 3},
	{"id": "tiny", "name": "Tiny Double", "text": "Double 1, 2 or 3", "gold": 10, "goal": 1},
	{"id": "fours", "name": "Pair of Fours", "text": "Two 4s in a row", "gold": 10, "goal": 2},
	{"id": "dime", "name": "Five and Dime", "text": "5, then 10", "gold": 9, "goal": 2},
]


static func roll_orders(random := Callable(), count: int = 3) -> Array:
	var pool := ORDERS.duplicate()
	var rolled := []
	for i in count:
		var order: Dictionary = pool.pop_at(Heat.pick_index(random, pool.size())).duplicate()
		order.progress = 0
		order.done = false
		rolled.append(order)
	return rolled


## The same orders with nothing filled in, for setting a game up again.
static func fresh(orders: Array) -> Array:
	return orders.map(func(o):
		var copy: Dictionary = o.duplicate()
		copy.progress = 0
		copy.done = false
		return copy)


## The progress after `hit`. `turn` holds this turn's hits, `hit` included.
static func _step(id: String, progress: int, hit: Dictionary, turn: Array) -> int:
	match id:
		"count":
			return progress + 1 if hit.number == progress + 1 else progress
		"breakfast":
			return _different(turn, [20, 5, 1])
		"sevens":
			return progress + (1 if hit.number == 7 else 0)
		"change":
			return _different(turn, [1, 2, 3, 4, 5, 6])
		"tiny":
			return 1 if hit.ring == "double" and hit.number <= 3 else progress
		"fours":
			return progress + 1 if hit.number == 4 else 0
		"dime":
			if progress == 0 and hit.number == 5:
				return 1
			return 2 if progress == 1 and hit.number == 10 else progress
	return progress


static func _different(turn: Array, wanted: Array) -> int:
	var seen := {}
	for h in turn:
		if h.number in wanted:
			seen[h.number] = true
	return seen.size()


## Advance every open order. Returns the ones this dart completed.
static func advance(orders: Array, hit: Dictionary, turn: Array) -> Array:
	var completed := []
	for o in orders:
		if o.done:
			continue
		o.progress = _step(o.id, o.progress, hit, turn)
		o.done = o.progress >= o.goal
		if o.done:
			completed.append(o)
	return completed
