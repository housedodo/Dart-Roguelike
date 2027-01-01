## The fairground prize board that hangs between games: what is on it, what a
## dart hits, and what that wins. Millimetres from the middle, +y up.
extends RefCounted

const Upgrades := preload("res://game/upgrades.gd")
const Heat := preload("res://game/heat.gd")

const PRICE := 8    # gold for a set of darts
const DARTS := 3
const REFUND := 2   # a dart that hits no prize pays this back
const RADIUS := {"common": 28.0, "uncommon": 18.0, "rare": 10.0}
const COUNT := {"common": 6, "uncommon": 4, "rare": 2}
## Twelve pegs, four across and three down.
const PEGS := [
	Vector2(-135, 90), Vector2(-45, 90), Vector2(45, 90), Vector2(135, 90),
	Vector2(-135, 0), Vector2(-45, 0), Vector2(45, 0), Vector2(135, 0),
	Vector2(-135, -90), Vector2(-45, -90), Vector2(45, -90), Vector2(135, -90),
]


## Common prizes are upgrades priced 14 or less, uncommon 16 to 18, rare 20 up.
static func rarity(upgrade: Dictionary) -> String:
	return "common" if upgrade.cost <= 14 else "uncommon" if upgrade.cost <= 18 else "rare"


static func upgrade(id: String) -> Dictionary:
	for u in Upgrades.UPGRADES:
		if u.id == id:
			return u
	return {}


## A fresh board: the rarities dealt over the pegs, then filled. `random`
## returns 0 up to 1, or is left empty.
static func new_board(owned: Dictionary, random := Callable()) -> Array:
	var deal := []
	for kind in COUNT:
		for i in COUNT[kind]:
			deal.append(kind)
	var board := []
	for peg in PEGS:
		board.append({"x": peg.x, "y": peg.y, "rarity": deal.pop_at(Heat.pick_index(random, deal.size())), "id": ""})
	refill(board, owned, random)
	return board


## Hang something new on every empty peg, and take down what can no longer be
## levelled up. No two prizes are the same.
static func refill(board: Array, owned: Dictionary, random := Callable()) -> void:
	for prize in board:
		if prize.id and owned.get(prize.id, 0) >= upgrade(prize.id).max:
			prize.id = ""
	for prize in board:
		if prize.id:
			continue
		var taken := board.map(func(p): return p.id)
		var pool := Upgrades.UPGRADES.filter(func(u):
			return rarity(u) == prize.rarity and u.id not in taken and owned.get(u.id, 0) < u.max)
		if pool:
			prize.id = pool[Heat.pick_index(random, pool.size())].id


## The peg whose prize a point is on, or -1.
static func peg_at(board: Array, x: float, y: float) -> int:
	for i in board.size():
		var p: Dictionary = board[i]
		if p.id and Vector2(x - p.x, y - p.y).length() <= RADIUS[p.rarity]:
			return i
	return -1


## One dart. A hit takes the prize off the board and returns its id; a miss
## returns the gold paid back.
static func throw_at(board: Array, x: float, y: float) -> Dictionary:
	var i := peg_at(board, x, y)
	if i < 0:
		return {"id": "", "peg": -1, "gold": REFUND}
	var id: String = board[i].id
	board[i].id = ""
	return {"id": id, "peg": i, "gold": 0}
