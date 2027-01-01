## Shared simulated player: throws with a normal spread of `sigma` millimetres,
## aims at T20 and follows the finish hint. Mirrors tools/sim.mjs.
extends RefCounted

const Board := preload("res://game/board.gd")
const Rules := preload("res://game/rules.gd")
const Checkout := preload("res://game/checkout.gd")

var _seed := 1
var _cache := {}


func reseed(n: int) -> void:
	_seed = n


func random() -> float:
	_seed = (_seed * 48271) % 2147483647
	return _seed / 2147483647.0


func _gauss() -> float:
	var radius := sqrt(-2.0 * log(random()))
	return radius * cos(TAU * random())


## Call when upgrades or dart change.
func clear_cache() -> void:
	_cache.clear()


func _aim(s: Dictionary) -> Dictionary:
	var key := [s.double_out, s.score, s.visit.size(), mini(s.darts_left, 3), s.last_number,
		mini(s.hot, 3), mini(20, floori(s.visit_purse / 4.0))]
	if not _cache.has(key):
		_cache[key] = Checkout.suggest(s)
	var hint: Array = _cache[key]
	if hint:
		return hint[0]
	if s.score > 62:
		return {"number": 20, "ring": "treble"}
	return {"number": clampi(s.score - 32, 1, 20), "ring": "single"}


func play_game(index: int, owned: Dictionary, dart: String, purse: int, sigma: float) -> Dictionary:
	var s := Rules.new_stage(index, owned, dart, purse)
	var g := Board.geometry(s.mods)
	var out := {"won": false, "gold": 0, "darts": 0, "combos": 0, "hat_tricks": 0, "best": 0}
	while s.status == "playing":
		var hand := Rules.hand_mods(s)
		# Half the error comes from wobble, half from random spread.
		var spread: float = sigma * (maxf(0.5, hand.sway) + maxf(0.4, hand.scatter)) / 2.0
		var target := _aim(s)
		var p := Board.target_point(target.number, target.ring, g)
		var x := p.x + _gauss() * spread
		var y := p.y + _gauss() * spread
		var r := Rules.throw_dart(s, Board.score_at(x, y, g))
		out.darts += 1
		out.gold += r.gold
		if r.sources.size() > 1:
			out.combos += 1
		if r.hat_trick:
			out.hat_tricks += 1
		if not r.bust:
			out.best = maxi(out.best, r.points)
		out.gold += r.clear_gold
		if r.visit_over and s.status == "playing":
			Rules.end_visit(s)
	out.won = s.status == "won"
	return out
