## The large balance run: parts, drinks, money and whole runs, split over
## several processes so thousands of games take minutes.
##
##   godot --headless --path godot --script res://tools/report.gd -- [games] [jobs] [what]
##
## `what` is "singles", "runs" or "all". Every game and run has its own seed, so
## two reports of the same size throw the same darts.
extends SceneTree

const Config := preload("res://game/config.gd")
const Upgrades := preload("res://game/upgrades.gd")
const Drinks := preload("res://game/drinks.gd")
const Prizes := preload("res://game/prizes.gd")
const Loadout := preload("res://game/loadout.gd")
const Sim := preload("res://tools/sim.gd")

const SKILL := {"casual": 22.0, "average": 14.0, "good": 9.0}
const STRATEGIES := ["never shops", "buys anything", "no drinks", "no parts", "informed"]
const PURSE := 24  # gold held, so Heavy Purse has something to weigh
## The only cases whose gold is worth counting.
const EARNERS := ["nothing", "coinPurse", "liveBait", "bounty", "trophy", "part corsair", "drink port", "drink rum"]

var sim := Sim.new()
var games := 5000
var what := "all"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		games = int(args[0])
	var jobs := int(args[1]) if args.size() > 1 else maxi(1, OS.get_processor_count() - 2)
	if args.size() > 2:
		what = args[2]
	if args.size() > 4:  # a child: its share, and where to write it
		var share := _work(int(args[3]), jobs)
		var file := FileAccess.open(args[4], FileAccess.WRITE)
		file.store_string(JSON.stringify(share))
		file.close()
		quit()
		return
	_lead(jobs)
	quit()


func _lead(jobs: int) -> void:
	var children := []
	var files := []
	for i in jobs:
		var path := ProjectSettings.globalize_path("user://report_%d_%d.json" % [OS.get_process_id(), i])
		files.append(path)
		children.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path",
			ProjectSettings.globalize_path("res://"), "--script", "res://tools/report.gd", "--",
			str(games), str(jobs), what, str(i), path]))
	while children.any(func(pid): return OS.is_process_running(pid)):
		OS.delay_msec(500)
	var total := {}
	for path in files:
		var share = JSON.parse_string(FileAccess.get_file_as_string(path))
		assert(share != null, "a job wrote nothing")
		for key in share:
			if not total.has(key):
				total[key] = {}
			for field in share[key]:
				total[key][field] = total[key].get(field, 0.0) + share[key][field]
		DirAccess.remove_absolute(path)
	_print(total)


# ---------- The work ----------

## Each case of the single-game tests: a name and the options that make it.
func _cases() -> Array:
	var out := [["nothing", {}]]
	for u in Upgrades.UPGRADES:
		out.append([u.id, {"owned": {u.id: 1}}])
	for id in Upgrades.PARTS:
		if Upgrades.PARTS[id].price > 0:
			out.append(["part " + id, {"build": {Upgrades.PARTS[id].slot: id}}])
	for id in Drinks.DRINKS:
		out.append(["drink " + id, {"drink": id}])
	return out


func _seed_for(i: int) -> int:
	return 1 + hash([7, i]) % 2147483646


func _add(into: Dictionary, key: String, field: String, amount: float) -> void:
	if not into.has(key):
		into[key] = {}
	into[key][field] = into[key].get(field, 0.0) + amount


func _work(job: int, jobs: int) -> Dictionary:
	var out := {}
	if what != "runs":
		for c in _cases():
			for i in range(job, games, jobs):
				sim.reseed(_seed_for(i))
				var options: Dictionary = {"sigma": SKILL.average, "purse": PURSE, "mode": "501"}
				options.merge(c[1])
				_add(out, "one:" + c[0], "won", float(sim.play_game(3, options).won))
				_add(out, "one:" + c[0], "n", 1)
				if c[0] in EARNERS:
					sim.reseed(_seed_for(i))
					options.purse = 0
					_add(out, "one:" + c[0], "gold", sim.play_game(0, options).gold)
	if what != "singles":
		for skill in SKILL:
			for strategy in STRATEGIES:
				var key: String = "run:%s:%s" % [skill, strategy]
				for i in range(job, games, jobs):
					sim.reseed(_seed_for(i))
					_record(out, key, sim.play_run(strategy, SKILL[skill]))
	return out


func _record(out: Dictionary, key: String, r: Dictionary) -> void:
	_add(out, key, "n", 1)
	for stage in r.reached:
		_add(out, key, "won%d" % stage, 1)
	_add(out, key, "sets", r.sets)
	_add(out, key, "refunds", r.refunds)
	var rare := 0
	for id in r.owned:
		_add(out, key, "has " + id, 1)
		_add(out, key, "parts", 1)
		if Prizes.rarity(Prizes.upgrade(id)) == "rare":
			rare += 1
	_add(out, key, "rare%d" % rare, 1)
	for id in r.won:
		_add(out, key, "got " + id, r.won[id])
	for id in r.drinks:
		_add(out, key, "drank " + id, r.drinks[id])
		_add(out, key, "drinks", r.drinks[id])
	if r.gold_after_first >= 0:
		_add(out, key, "shopped", 1)
		_add(out, key, "gold1", r.gold_after_first)
		_add(out, key, "parts1", r.parts_first_visit)


# ---------- The report ----------

func _print(total: Dictionary) -> void:
	if total.has("one:nothing"):
		var base: Dictionary = total["one:nothing"]
		print("One thing at a time (501, average player, %d games): win rate of game 4, change, gold from game 1" % games)
		for c in _cases():
			var row: Dictionary = total["one:" + c[0]]
			print("  %-16s %5.1f%%  %+5.1f   %s" % [c[0], 100.0 * row.won / row.n,
				100.0 * (row.won / row.n - base.won / base.n), "%4.1fg" % (row.gold / row.n) if row.has("gold") else ""])
	for skill in SKILL:
		if not total.has("run:%s:informed" % skill):
			continue
		print("\nWhole runs, %s (%d each): won games 1..5 | after game 1: gold, parts won | per run: sets, parts fitted, drinks" % [skill, games])
		for strategy in STRATEGIES:
			var t: Dictionary = total["run:%s:%s" % [skill, strategy]]
			var row := ""
			for stage in Config.STAGES.size():
				row += "%6.1f" % (100.0 * t.get("won%d" % stage, 0.0) / t.n)
			var shopped: float = maxf(1.0, t.get("shopped", 0.0))
			print("  %-14s%s | %4.1fg %.2f | %.1f %.2f %.2f" % [strategy, row, t.get("gold1", 0.0) / shopped,
				t.get("parts1", 0.0) / shopped, t.sets / t.n, t.get("parts", 0.0) / t.n, t.get("drinks", 0.0) / t.n])
		for strategy in ["buys anything", "informed"]:
			var t: Dictionary = total["run:%s:%s" % [skill, strategy]]
			var rare := ""
			for k in 6:
				rare += " %d: %.1f%%" % [k, 100.0 * t.get("rare%d" % k, 0.0) / t.n]
			print("  %s, rare parts fitted at the end of a run:%s" % [strategy, rare])
	if total.has("run:average:buys anything"):
		print("\nPicked by the average player: parts won per 100 runs and fitted at the end (%), random taste | informed")
		var any: Dictionary = total["run:average:buys anything"]
		var informed: Dictionary = total["run:average:informed"]
		for u in Upgrades.UPGRADES:
			print("  %-16s %-6s %-8s %5.1f %5.1f | %5.1f %5.1f" % [u.id, Loadout.slot_of(u.id), Prizes.rarity(u),
				100.0 * any.get("got " + u.id, 0.0) / any.n, 100.0 * any.get("has " + u.id, 0.0) / any.n,
				100.0 * informed.get("got " + u.id, 0.0) / informed.n, 100.0 * informed.get("has " + u.id, 0.0) / informed.n])
		print("  drinks bought per 100 runs, random | informed")
		for id in Drinks.DRINKS:
			print("  %-16s %5.1f | %5.1f" % [id, 100.0 * any.get("drank " + id, 0.0) / any.n,
				100.0 * informed.get("drank " + id, 0.0) / informed.n])
