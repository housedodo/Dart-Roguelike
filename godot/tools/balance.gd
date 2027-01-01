## Test rounds: 1. each effect and dart on its own, 2. combos, 3. whole runs
## with shopping. Mirrors tools/balance.mjs.
##
##   godot --headless --path godot --script res://tools/balance.gd -- [rounds]
extends SceneTree

const Config := preload("res://game/config.gd")
const Upgrades := preload("res://game/upgrades.gd")
const Sim := preload("res://tools/sim.gd")

const SIGMA := 14.0  # an average player

var sim := Sim.new()
var runs := 200  # about 15 minutes; the web tool defaults to 1500


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args and args[0].is_valid_int() and int(args[0]) > 0:
		runs = int(args[0])
	_single()
	_combos()
	_whole_runs()
	quit()


func _pct(x: float) -> String:
	return "%d%%" % roundi(x * 100.0)


func _test(build: Dictionary, dart := "house", purse := 30, stage := 3) -> Dictionary:
	sim.clear_cache()
	sim.reseed(7)
	var sum := {"won": 0.0, "darts": 0.0, "combos": 0.0, "hat_tricks": 0.0, "gold": 0.0, "best": 0}
	for i in runs:
		var r := sim.play_game(stage, build, dart, purse, SIGMA)
		for key in ["won", "darts", "combos", "hat_tricks", "gold"]:
			sum[key] += float(r[key])
		sum.best = maxi(sum.best, r.best)
	for key in ["won", "darts", "combos", "hat_tricks", "gold"]:
		sum[key] /= runs
	return sum


func _single() -> void:
	var base := _test({})
	print("Average player, game 4 (%d darts, double out). No effects: %s\n" % [Config.STAGES[3].darts, _pct(base.won)])
	print("Each effect alone, one copy (win chance, change):")
	var solo := []
	for u in Upgrades.UPGRADES:
		solo.append([u.name, u.cost, _test({u.id: 1}).won])
	solo.sort_custom(func(a, b): return a[2] > b[2])
	for row in solo:
		var change := roundi((row[2] - base.won) * 100.0)
		print("  %-17s %2dg  %4s  %+d" % [row[0], row[1], _pct(row[2]), change])
	print("\nEach dart alone:")
	for id in Upgrades.DARTS:
		print("  %-8s %4s" % [id, _pct(_test({}, id).won)])


func _combos() -> void:
	var combos := [
		["Hot streak", {"hotHand": 2, "wideTreble": 2, "magnet": 1}, "house"],
		["One number", {"onARoll": 2, "lastOrders": 2, "hatTrick": 1}, "captain"],
		["Neighbourhood", {"neighbourly": 2, "onARoll": 2, "hatTrick": 1}, "kraken"],
		["Rich man", {"heavyPurse": 1, "coinPurse": 2, "brassTreble": 2}, "corsair"],
		["Sharpshooter", {"steady": 2, "heavyBarrel": 2, "ironElbow": 1}, "gull"],
		["Finisher", {"wideDouble": 3, "masterKey": 1, "softLanding": 1}, "harpoon"],
		["Glass and brass", {"brassTreble": 3, "headStart": 2, "heavyBarrel": 2}, "bottle"],
	]
	print("\nCombo rounds (gold held 60):")
	print("  combo             dart      win  combo darts/game  hat tricks  best dart")
	for combo in combos:
		var r := _test(combo[1], combo[2], 60)
		print("  %-17s %-8s %4s %12.1f %13.1f %10d" % [combo[0], combo[2], _pct(r.won), r.combos, r.hat_tricks, r.best])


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
		"hand first": _buy(state, favour.call(["Hand"]))
		"combo first": _buy(state, favour.call(["Combo", "Score"]))
		"dart first":
			var price: int = Upgrades.DARTS.harpoon.price
			if state.dart != "harpoon" and state.gold >= price:
				state.gold -= price
				state.dart = "harpoon"
			_buy(state, anything)


## Whole runs: earn gold, shop between games, until a game is lost.
func _run(strategy: String) -> Dictionary:
	var state := {"owned": {}, "gold": 0, "dart": "house"}
	var reached := Config.STAGES.size()
	for stage in Config.STAGES.size():
		if stage:
			_shop(strategy, state)
		sim.clear_cache()
		var r := sim.play_game(stage, state.owned, state.dart, state.gold, SIGMA)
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
	print("\nWhole runs (%d each): share that won games 1..5, and effects owned at the end" % full)
	for strategy in ["never shops", "buys anything", "board first", "hand first", "combo first", "dart first"]:
		sim.reseed(11)
		var results := []
		for i in full:
			results.append(_run(strategy))
		var row := ""
		for stage in Config.STAGES.size():
			row += "%5s" % _pct(results.filter(func(r): return r.reached > stage).size() / float(full))
		var owned := 0
		for r in results:
			owned += r.owned
		print("  %-14s%s   %.1f effects" % [strategy, row, owned / float(full)])
