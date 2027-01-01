## Test rounds, mirroring tools/balance.mjs:
## 1. every game type by skill, 2. Heat against plain darts, 3. money,
## 4. each effect and dart alone, 5. whole runs with shopping, 6. routes.
##
##   godot --headless --path godot --script res://tools/balance.gd -- [rounds] [sections]
##
## e.g. `-- 5000 3` runs only the money check with 5000 rounds.
extends SceneTree

const Config := preload("res://game/config.gd")
const Upgrades := preload("res://game/upgrades.gd")
const Orders := preload("res://game/orders.gd")
const Heat := preload("res://game/heat.gd")
const Sim := preload("res://tools/sim.gd")

const SKILL := {"casual": 22.0, "average": 14.0, "good": 9.0}  # spread in millimetres
## Each route, the upgrades built for it and the sim's style of aiming for it.
const ROUTES := [
	["Shanghai", "shanghai", {"shortcut": 1, "bounty": 1, "silk": 1}],
	["Big Fish", "fish", {"wideNet": 1, "trophy": 1}],
	["Scenic", "scenic", {"scenic": 1}],
	["Bull", "bull", {"liveBait": 1}],
	["Cellar", "cellar", {"cellar": 1}],
	["Underdog", "underdog", {"underdog": 1}],
]

var sim := Sim.new()
var runs := 200  # the web tool defaults to 1000, but GDScript is much slower


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args and args[0].is_valid_int() and int(args[0]) > 0:
		runs = int(args[0])
	var sections := [_game_types, _new_rules, _money, _single, _whole_runs, _routes]
	var wanted := Array(args).slice(1).map(func(a): return int(a))
	for i in sections.size():
		if wanted.is_empty() or i + 1 in wanted:
			sections[i].call()
	quit()


func _pct(x: float) -> String:
	return "%d%%" % roundi(x * 100.0)


func _games(stage: int, options: Dictionary = {}) -> Array:
	sim.reseed(7)
	var all := {"sigma": SKILL.average}
	all.merge(options, true)
	var results := []
	for i in runs:
		results.append(sim.play_game(stage, all))
	return results


func _mean(list: Array, f: Callable) -> float:
	var sum := 0.0
	for r in list:
		sum += float(f.call(r))
	return sum / list.size()


func _of(list: Array, key: String) -> float:
	return _mean(list, func(r): return r[key])


func _win_rate(stage: int, options: Dictionary = {}) -> float:
	return _of(_games(stage, options), "won")


func _game_types() -> void:
	print("1. Win rate with no upgrades, games 1..5 (%d each)" % runs)
	for mode in Config.MODES:
		var game: Dictionary = Config.MODES[mode]
		print("  %-8s darts %s" % [game.title, "/".join(game.darts.map(func(d): return str(d)))])
		for skill in SKILL:
			var row := ""
			for stage in Config.STAGES.size():
				row += "%6s" % _pct(_win_rate(stage, {"mode": mode, "sigma": SKILL[skill]}))
			print("    %-8s%s" % [skill, row])


func _new_rules() -> void:
	print("\n2. What the new rules change (501, game 4, average player)")
	for entry in [["plain darts", {"classic": true}], ["with Heat", {}]]:
		var r := _games(3, entry[1])
		var best: int = r.reduce(func(top, x): return maxi(top, x.best), 0)
		print("  %-12s win %4s   top Heat %.2f   top streak %.1f   best dart %d" % [entry[0],
			_pct(_of(r, "won")), _of(r, "max_heat"), _of(r, "max_streak"), best])
	var heat := _games(3)
	print("  spot hit %s of the time, boosts counted plain %.1f per game" % [
		_pct(_of(heat, "flashes") / _of(heat, "flash_chances")), _of(heat, "chalked")])
	for event in ["180", "Shanghai", "Big Fish"]:
		print("  %-9s in %s of games" % [event, _pct(_mean(heat, func(x): return x.events.has(event)))])


func _money_line(name: String, r: Array) -> void:
	var gold := _of(r, "gold")
	var typical := 0.0
	var cheapest := 1000
	for u in Upgrades.UPGRADES:
		typical += u.cost
		cheapest = mini(cheapest, u.cost)
	typical /= Upgrades.UPGRADES.size()
	var awards := _of(r, "award_gold")
	var orders := _of(r, "order_gold")
	var clear := _of(r, "clear_gold")  # the game win and the spare darts together
	var spare := _mean(r, func(x): return x.clear_gold - Config.GOLD.stage_clear if x.won else 0)
	print("  %-22s %3.0fg = hits %.0f, awards %.0f, orders %.0f, win %.0f, spare darts %.0f  (%.1f upgrades; cheapest %dg, average %.0fg)" % [
		name, gold, gold - awards - orders - clear, awards, orders, clear - spare, spare,
		gold / typical, cheapest, typical])


func _money() -> void:
	print("\n3. Money: gold from one first game, no upgrades")
	for skill in SKILL:
		for mode in ["301", "501"]:
			_money_line("%-8s %s" % [skill, mode], _games(0, {"mode": mode, "sigma": SKILL[skill]}))
	for mode in ["501", "701"]:
		var r := _games(0, {"mode": mode, "chase": true})
		_money_line("order hunter %s" % mode, r)
		print("    game 1 win %s; game 4 win %s" % [_pct(_of(r, "won")), _pct(_win_rate(3, {"mode": mode, "chase": true}))])
	var filled := {}
	for r in _games(0, {"mode": "501"}):
		for id in r.orders:
			filled[id] = filled.get(id, 0) + 1
	var shares := []
	for id in filled:
		shares.append("%s %s" % [id, _pct(filled[id] / float(runs) / (3.0 / Orders.ORDERS.size()))])
	print("  orders filled without trying (share of games it was possible): %s" % ", ".join(shares))


func _single() -> void:
	print("\n4. One copy of each effect (501, game 4): win chance, change")
	var base := _win_rate(3)
	var solo := []
	for u in Upgrades.UPGRADES:
		solo.append([u.name, u.cost, _win_rate(3, {"owned": {u.id: 1}})])
	solo.sort_custom(func(a, b): return a[2] > b[2])
	print("  nothing %s" % _pct(base))
	for row in solo:
		print("  %-17s %2dg  %4s  %+d" % [row[0], row[1], _pct(row[2]), roundi((row[2] - base) * 100.0)])
	var darts := []
	for id in Upgrades.DARTS:
		darts.append("%s %s" % [id, _pct(_win_rate(3, {"dart": id}))])
	print("  darts: " + ", ".join(darts))


## Buy what `prefer` rates highest among three offers, while the gold lasts.
func _buy(state: Dictionary, prefer: Callable) -> void:
	var rated := []
	for u in Upgrades.roll_shop(state.owned, 3, sim.random):
		rated.append([prefer.call(u), u])
	rated.sort_custom(func(a, b): return a[0] > b[0])
	for entry in rated:
		var u: Dictionary = entry[1]
		if state.gold >= u.cost:
			state.gold -= u.cost
			state.owned[u.id] = state.owned.get(u.id, 0) + 1


func _shop(strategy: String, state: Dictionary) -> void:
	var anything := func(_u): return sim.random()
	var favour := func(kinds: Array) -> Callable:
		return func(u): return float(u.kind in kinds) + sim.random() / 2.0
	match strategy:
		"buys anything": _buy(state, anything)
		"board first": _buy(state, favour.call(["Board"]))
		"combo first": _buy(state, favour.call(["Combo", "Score"]))
		"dart first":
			var price: int = Upgrades.DARTS.harpoon.price
			if state.dart != "harpoon" and state.gold >= price:
				state.gold -= price
				state.dart = "harpoon"
			_buy(state, anything)


## A whole run: random game types, earn gold, shop between games, until one is lost.
func _run(strategy: String, sigma: float) -> Dictionary:
	var state := {"owned": {}, "gold": 0, "dart": "house"}
	var modes := Config.roll_modes(sim.random)
	var house := Heat.roll_house_bonus(sim.random)
	var reached := Config.STAGES.size()
	for stage in Config.STAGES.size():
		if stage:
			_shop(strategy, state)
		var r := sim.play_game(stage, {"mode": modes[stage], "owned": state.owned, "dart": state.dart,
			"purse": state.gold, "house": house, "sigma": sigma})
		state.gold += r.gold
		if not r.won:
			reached = stage
			break
	var effects := 0
	for count in state.owned.values():
		effects += count
	return {"reached": reached, "owned": effects}


func _whole_runs() -> void:
	var full := maxi(1, roundi(runs / 5.0))
	for skill in SKILL:
		print("\n5. Whole runs, %s (%d each): share that won games 1..5, effects owned at the end" % [skill, full])
		for strategy in ["never shops", "buys anything", "board first", "combo first", "dart first"]:
			sim.reseed(11)
			var results := []
			for i in full:
				results.append(_run(strategy, SKILL[skill]))
			var row := ""
			for stage in Config.STAGES.size():
				row += "%5s" % _pct(results.filter(func(r): return r.reached > stage).size() / float(full))
			print("  %-14s%s   %.1f effects" % [strategy, row, _of(results, "owned")])


func _routes() -> void:
	print("\n6. Routes (501, game 4, average player): win chance aiming as usual, and aiming for the route")
	print("  route      no upgrades: usual  route    with upgrades: usual  route")
	for route in ROUTES:
		print("  %-10s %18s %6s %21s %6s" % [route[0],
			_pct(_win_rate(3)), _pct(_win_rate(3, {"route": route[1]})),
			_pct(_win_rate(3, {"owned": route[2]})), _pct(_win_rate(3, {"owned": route[2], "route": route[1]}))])
