## Port of test/rules.test.js, heat.test.js and sum.test.js. Run from the
## project root:
##   godot --headless --path godot --script res://tests/run_tests.gd
extends SceneTree

const Config := preload("res://game/config.gd")
const Board := preload("res://game/board.gd")
const Rules := preload("res://game/rules.gd")
const Upgrades := preload("res://game/upgrades.gd")
const Checkout := preload("res://game/checkout.gd")
const Heat := preload("res://game/heat.gd")
const Sum := preload("res://ui/sum.gd")
const Prizes := preload("res://game/prizes.gd")
const Loadout := preload("res://game/loadout.gd")
const Drinks := preload("res://game/drinks.gd")
const Lettering := preload("res://ui/lettering.gd")
const Orders := preload("res://game/orders.gd")
const Challenges := preload("res://game/challenges.gd")
const Dart := preload("res://scene/dart.gd")

var g := Board.geometry()
var failures := 0
var finished := 0


func _initialize() -> void:
	var tests := [
		# Base rules, without Heat and friends.
		test_beds, test_nine_darter, test_bust, test_mercy, test_double_out, test_gold,
		test_out_of_darts, test_checkout, test_stack_limits, test_effect_count, test_combo_cap,
		test_royal_seal, test_neighbours, test_heavy_purse, test_dart_powers, test_gold_bonus_adds_up, test_challenges, test_drunk, test_seen_where_scored, test_big_finishes, test_lettering, test_finish_hints,
		test_hat_trick_limit,
		# Heat and friends.
		test_heat_builds, test_heat_cools, test_streak, test_house_bonus, test_spot, test_events,
		test_never_bust_on_a_boost, test_cricket, test_gold_order, test_modes, test_routes,
		# The prize board.
		test_prize_board, test_prize_throws, test_mystery_balloon, test_slots, test_drinks, test_plain_start,
		# The sum shown on every dart.
		test_sum_adds_up, test_sum_reads_plainly,
	]
	for test in tests:
		test.call()
	# A script error aborts a test without failing a check, so count completions.
	print("%d/%d tests ran, %d failed checks" % [finished, tests.size(), failures])
	quit(0 if failures == 0 and finished == tests.size() else 1)


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + what)


func bed(number: int, ring: String) -> Dictionary:
	var p := Board.target_point(number, ring, g)
	return Board.score_at(p.x, p.y, g)


## A game without Heat and friends.
func plain(index: int, owned: Dictionary = {}, options: Dictionary = {}) -> Dictionary:
	return Rules.new_stage(index, owned, options.merged({"classic": true}))


## No gold orders unless a test asks, and no spot unless a test sets one: the
## spot is pinned to the bull so random flashes cannot change a result.
func hot_stage(options: Dictionary = {}, owned: Dictionary = {}) -> Dictionary:
	return Rules.new_stage(0, owned.merged(Upgrades.RULES), options.merged({"orders": [], "rng": func(): return 0.999}))


func play(state: Dictionary, beds: Array) -> Array:
	return beds.map(func(b): return Rules.throw_dart(state, bed(b[0], b[1])))


## As `play`, ending each turn as it fills.
func play_turns(state: Dictionary, beds: Array) -> Array:
	var results := []
	for b in beds:
		results.append(Rules.throw_dart(state, bed(b[0], b[1])))
		if state.visit.size() == 3 and state.status == "playing":
			Rules.end_visit(state)
	return results


func repeat(b: Array, times: int) -> Array:
	var beds := []
	for i in times:
		beds.append(b)
	return beds


func labels(state: Dictionary) -> Array:
	return Checkout.suggest(state).map(func(b): return b.label)


func test_challenges() -> void:
	check(Challenges.LIST.size() == 12, "twelve challenges")
	var under := func(id: String, beds: Array) -> Array:
		var state := plain(1, {}, {"challenge": id, "orders": []})
		return play(state, beds).map(func(r): return r.points)
	check(under.call("odds", [[20, "single"], [19, "treble"], [25, "bull"]]) == [0, 57, 50], "odds only")
	check(under.call("tenUp", [[9, "single"], [10, "single"]]) == [0, 10], "nothing under ten")
	check(under.call("topShelf", [[20, "treble"], [17, "treble"]]) == [0, 51], "top shelf")
	check(under.call("noTrebles", [[20, "treble"], [20, "double"]]) == [20, 40], "no trebles")
	check(under.call("rightHalf", [[19, "single"], [6, "single"], [20, "single"]]) == [0, 6, 0], "half a board")
	check(under.call("darkOnly", [[1, "single"], [18, "single"], [20, "single"]]) == [0, 18, 20], "dark wedges")
	check(under.call("noRepeat", [[5, "single"], [5, "double"], [6, "single"]]) == [5, 0, 6], "no repeats")
	check(under.call("noNeighbour", [[20, "single"], [1, "single"], [20, "single"]]) == [20, 0, 0], "neighbours")
	check(under.call("coldHand", [[20, "single"], [20, "single"]]) == [0, 20], "cold hand")
	var usual := plain(1)
	check(plain(1, {}, {"challenge": "shaky"}).mods.sway > usual.mods.sway, "rough seas")
	check(plain(1, {}, {"challenge": "thinWires"}).mods.treble_width < usual.mods.treble_width, "thin wires")
	check(plain(1, {}, {"challenge": "shortMeasure"}).budget == usual.budget - 2, "short measure")
	check(plain(1, {}, {"challenge": "coldHand"}).budget > usual.budget, "darts lent for a hard rule")
	var cricket := plain(1, {}, {"mode": "cricket", "challenge": "noTrebles", "orders": []})
	check(Rules.throw_dart(cricket, bed(20, "treble")).points == 1, "a treble marks once")
	var modes := ["301", "cricket", "501", "cricket", "701"]
	for i in 30:
		var rolled := Challenges.roll(modes)
		check(rolled[0] == "" and rolled.size() == 5, "first game is plain")
		check(range(1, 5).all(func(g): return rolled.find(rolled[g]) == g), "no challenge twice")
		check(Challenges.LIST[rolled[1]].get("cricket", false), "cricket stays winnable")
	var odd := plain(1, {}, {"challenge": "odds", "orders": []})
	odd.score = 57
	var plan := Checkout.suggest(odd)
	check(not plan.is_empty() and plan.all(func(b): return b.number % 2 == 1), "hints keep to the rule")
	finished += 1


func test_seen_where_scored() -> void:
	var g := Board.geometry(Upgrades.mods_for({"magnet": 1}, {"tip": "harpoon"}))
	var pulled := 0
	for i in 4000:
		var at := Vector2.from_angle(i * 2.399963) * (float(i % 400) / 400.0 * 185.0)
		var rest := Board.settle(at, g)
		check(Board.score_at(rest.x, rest.y, g).label == Board.score_at(at.x, at.y, g).label, "same score")
		var bed: Dictionary = Board.score_at(rest.x, rest.y, g)
		if bed.ring == "treble":
			check(rest.length() >= g.treble_in and rest.length() <= g.treble_out, "drawn in the treble")
		if bed.ring == "double":
			check(rest.length() >= g.double_in and rest.length() <= g.double_out, "drawn in the double")
		if rest != at:
			pulled += 1
	check(pulled > 0, "the magnets pull")
	finished += 1


func test_big_finishes() -> void:
	var mods := Upgrades.mods_for({})
	var t20 := bed(20, "treble")
	var fish := Heat.on_for([t20, t20], mods)
	check(fish.has("Big Fish") and fish["Big Fish"].all(func(b): return b.label == "Bull"), "fish needs the bull")
	var shanghai := Heat.on_for([bed(5, "single"), bed(5, "treble")], mods)
	check(shanghai.has("Shanghai") and shanghai.Shanghai[0].label == "D5", "shanghai needs the double")
	check(Heat.on_for([t20], mods).is_empty() and Heat.on_for([bed(3, "single"), bed(9, "single")], mods).is_empty(),
		"nothing on")
	var s := plain(0, {}, {"orders": []})
	play_turns(s, [[20, "treble"], [20, "treble"], [20, "treble"]])
	check(s.thrown == 3 and Heat.nine_is_on(s.mode, s.thrown, s.score), "on for nine")
	check(not Heat.nine_is_on("701", 3, 100) and not Heat.nine_is_on("501", 3, 400), "not on")
	check(Heat.is_nine_darter("501", 9, true) and not Heat.is_nine_darter("501", 10, true), "nine darts")
	finished += 1


func test_lettering() -> void:
	var said := ["Treble 20", "+12 gold", "Bust!", "Barkeep’s mercy", "Heat x1.5", "The spot is lit: x4",
		"Next: 501, 27 darts, double out", "Hat Trick! +1 dart", "Big Fish ON: Outer bull"]
	for id in Challenges.LIST:
		said.append("%s: %s" % [Challenges.LIST[id].name, Challenges.LIST[id].text])
	for id in Drinks.STATES:
		said.append("%s. Steady now..." % Drinks.STATES[id])
	for order in Orders.ORDERS:
		said.append("%s +%dg" % [order.name, order.gold])
	for words in said:
		check(Lettering.can_write(words.to_upper()), "no letter missing from " + words)
	for letter in Lettering.GLYPHS:
		var rows: PackedStringArray = Lettering.GLYPHS[letter].split(" ")
		check(rows.size() == Lettering.TALL and Array(rows).all(func(r): return r.length() == 5), "five by seven: " + letter)
	finished += 1


func test_drunk() -> void:
	check(Drinks.drunk(0, "ale") == 1 and Drinks.drunk(1, "rum") == 2, "round after round")
	check(Drinks.drunk(4, "port") == 4, "there is a limit")
	check(Drinks.drunk(3, "") == 2 and Drinks.drunk(3, "coffee") == 1, "sobering up")
	var first := plain(1, {}, {"drink": "port"})
	check(first.drunk == 1 and first.mods.sway == plain(1).mods.sway, "one drink does no harm")
	var third := plain(1, {}, {"drink": "port", "drunk": 2})
	check(third.drunk == 3 and third.mods.sway > first.mods.sway and third.mods.scatter > first.mods.scatter,
		"the third is felt")
	finished += 1


func test_gold_bonus_adds_up() -> void:
	var paid := func(build: Dictionary) -> int:
		var state := plain(0, {}, {"build": build, "orders": []})
		play(state, repeat([20, "double"], 3))
		play_turns(state, [])
		return state.purse
	var without: int = paid.call({})
	check(without > 0 and paid.call({"tip": "nail"}) > without, "Lucky Nail pays")
	check(paid.call({"flight": "parrot"}) > without, "Parrot pays")
	finished += 1


func test_beds() -> void:
	for n in Board.SECTORS:
		check(bed(n, "single").value == n, "single %d" % n)
		check(bed(n, "double").value == n * 2, "double %d" % n)
		check(bed(n, "treble").value == n * 3, "treble %d" % n)
	check(Board.score_at(0, 0, g).value == 50, "bull")
	check(Board.score_at(0, 12, g).value == 25, "outer bull")
	check(Board.score_at(0, 171, g).value == 0, "miss")
	finished += 1


func test_nine_darter() -> void:
	var s := plain(3)
	var path := repeat([20, "treble"], 7)
	path.append_array([[19, "treble"], [12, "double"]])
	var last := {}
	for b in path:
		last = Rules.throw_dart(s, bed(b[0], b[1]))
		if last.visit_over and s.status == "playing":
			Rules.end_visit(s)
	check(s.status == "won", "nine-darter wins")
	check(last.clear_gold == 6 + (21 - 9) / 2, "clear gold")
	finished += 1


func test_bust() -> void:
	var s := plain(0)
	s.score = 30
	var before: int = s.darts_left
	var r := Rules.throw_dart(s, bed(20, "treble"))
	check(r.bust and s.score == 30, "bust restores score")
	check(s.darts_left == before - 3, "bust forfeits visit")
	check(r.gold == 0, "no gold on bust")
	finished += 1


func test_mercy() -> void:
	var s := plain(0, {"softLanding": 1})
	s.score = 30
	var before: int = s.darts_left
	check(Rules.throw_dart(s, bed(20, "treble")).mercy, "first bust is forgiven")
	check(s.darts_left == before, "darts refunded")
	Rules.end_visit(s)
	check(not Rules.throw_dart(s, bed(20, "treble")).mercy, "only the first")
	finished += 1


func test_double_out() -> void:
	var s := plain(3)
	s.score = 20
	check(Rules.throw_dart(s, bed(20, "single")).bust, "single cannot finish")
	var k := plain(3, {"masterKey": 1})
	k.score = 60
	Rules.throw_dart(k, bed(20, "treble"))
	check(k.status == "won", "Master Key finishes on a treble")
	finished += 1


func test_gold() -> void:
	var r := Rules.throw_dart(plain(0, {"brassTreble": 3}), bed(20, "treble"))
	check(r.points == 72, "boosted points")
	check(r.gold == 2, "gold follows the board")
	finished += 1


func test_out_of_darts() -> void:
	var s := plain(4)
	while s.status == "playing":
		if Rules.throw_dart(s, Board.score_at(0, 999, g)).visit_over and s.status == "playing":
			Rules.end_visit(s)
	check(s.status == "lost", "lost when darts run out")
	finished += 1


func test_checkout() -> void:
	var s := plain(3)
	s.score = 170
	check(labels(s) == ["T20", "T20", "Bull"], "170 finish")
	s.score = 40
	check(labels(s) == ["D20"], "40 finish")
	s.score = 169
	check(labels(s).is_empty(), "169 has no finish")
	finished += 1


func test_stack_limits() -> void:
	var owned := {}
	for u in Upgrades.UPGRADES:
		owned[u.id] = u.max
	check(Prizes.new_board(owned).all(func(p): return p.id == ""), "nothing left to hang")
	check(Upgrades.mods_for(owned).sway > 0.6, "sway limit")
	finished += 1


func test_effect_count() -> void:
	var ids := {}
	for u in Upgrades.UPGRADES:
		ids[u.id] = true
	check(Upgrades.UPGRADES.size() == 33 and ids.size() == 33, "33 distinct effects")
	check(Upgrades.UPGRADES.filter(func(u): return u.kind == "Route").size() == 9, "nine routes")
	finished += 1


func test_combo_cap() -> void:
	var s := plain(0, {"lastOrders": 2, "onARoll": 2, "hotHand": 2})
	var r := play(s, repeat([20, "treble"], 3))
	check(r[0].points == 60 and r[1].points == 90 and r[2].points == 90, "combos cap at x1.5")
	check(r[2].sources == ["Last Orders", "On a Roll", "Hot Hand"], "sources named")
	finished += 1


func test_royal_seal() -> void:
	var s := plain(0, {"lastOrders": 2, "onARoll": 2}, {"build": {"barrel": "captain"}})
	check(play(s, repeat([20, "treble"], 3))[2].points == 105, "raised limit")
	finished += 1


func test_neighbours() -> void:
	var one := plain(0, {"neighbourly": 1})
	check(play(one, [[20, "single"], [1, "single"]])[1].points == 1, "neighbour bonus")
	var two := plain(0, {"neighbourly": 2})
	check(play(two, [[1, "single"], [20, "single"]])[1].points == 26, "stacked neighbour bonus")
	var k := plain(0, {"onARoll": 1, "hatTrick": 1}, {"build": {"flight": "kraken"}})
	var before: int = k.darts_left
	var r := play(k, [[20, "single"], [1, "single"], [20, "single"]])
	check(r[1].points == 6, "tentacles points")
	check(r[2].hat_trick and k.darts_left == before - 2, "tentacles hat trick")
	finished += 1


func test_heavy_purse() -> void:
	var s := plain(0, {"heavyPurse": 1}, {"purse": 400})
	check(play(s, [[20, "single"]])[0].points == 24, "purse capped")
	finished += 1


func test_dart_powers() -> void:
	check(play(plain(0, {}, {"build": {"tip": "corsair"}}), [[20, "double"]])[0].gold == 3, "plunder")
	var h := Board.geometry(Upgrades.mods_for({}, {"tip": "harpoon"}))
	check(Board.score_at(0, h.double_in - 2, h).ring == "double", "reel in, inside")
	check(Board.score_at(0, h.double_out + 2, h).ring == "double", "reel in, outside")
	check(Board.score_at(0, h.double_out + 4, h).ring == "miss", "reel in, too far")
	var b := plain(0, {}, {"build": {"barrel": "bottle"}})
	check(play(b, [[20, "treble"]])[0].points == 69, "glass cannon")
	check(Rules.hand_mods(b).scatter > 1.0, "glass cannon spreads")
	var t := plain(0, {}, {"build": {"flight": "gull"}})
	play(t, [[20, "single"], [20, "single"]])
	check(absf(Rules.hand_mods(t).sway - 0.7) < 1e-9, "tailwind")
	var all := Upgrades.mods_for({}, {"tip": "harpoon", "barrel": "bottle", "flight": "gull"})
	check(all.double_magnet == 3.0 and all.all_bonus > 0.0 and all.tailwind > 0.0, "three parts work together")
	for slot in Upgrades.PART_SLOTS:
		var plain_part: Dictionary = Upgrades.PARTS[Upgrades.PLAIN[slot]]
		check(plain_part.slot == slot and plain_part.price == 0, "a free plain " + slot)
		check(Upgrades.PARTS.values().filter(func(p): return p.slot == slot and p.price > 0).size() == 9, "nine to buy: " + slot)
		var first := Upgrades.roll_parts(slot, [])
		var second := Upgrades.roll_parts(slot, [], first)
		check(first.size() == 3 and second.size() == 3, "three on offer: " + slot)
		check(second.all(func(id): return not id in first and Upgrades.PARTS[id].slot == slot), "a reroll shows others")
		check(Upgrades.roll_parts(slot, first).all(func(id): return not id in first), "owned parts are not offered")
	for id in Upgrades.PARTS:
		for key in Upgrades.PARTS[id].mods:
			check(Upgrades.mods_for({}).has(key), "a real effect on " + id)
		var drawn := Dart.create({Upgrades.PARTS[id].slot: id})
		check(drawn.get_child_count() > 3, "it can be drawn: " + id)
		drawn.free()
	finished += 1


func test_finish_hints() -> void:
	var s := plain(3, {"hotHand": 1})
	s.score = 100
	var last := {}
	for b in Checkout.suggest(s):
		last = Rules.throw_dart(s, bed(b.number, b.ring))
	check(not last.is_empty() and not last.bust and s.status == "won", "hint finishes with combos")
	var hot := hot_stage({"mode": "701"})
	hot.heat = 4.0
	hot.score = 400
	check(Checkout.suggest(hot).is_empty(), "the simulator still stops at 170")
	var total := 0
	for row in Checkout.plan(hot, Checkout.suggest(hot, 3, 100000)):
		total += row.points
	check(total == 400, "heat finishes from past 170, and the plan adds up")
	finished += 1


func test_hat_trick_limit() -> void:
	var s := plain(0, {"hatTrick": 1})
	var paid := 0
	for turn in 5:
		if play(s, repeat([5, "single"], 3))[2].hat_trick:
			paid += 1
		Rules.end_visit(s)
	check(paid == 3, "pays three times")
	finished += 1


func test_heat_builds() -> void:
	var s := hot_stage({"mode": "701"})
	var r := play_turns(s, [[20, "treble"], [19, "treble"]])
	check(r[0].points == 60, "first treble")
	check(r[1].points == int(57 * 1.2), "Heat multiplies the next dart")
	check(s.heat == 1.4, "Heat after two trebles")
	finished += 1


func test_heat_cools() -> void:
	var s := hot_stage({"mode": "701"})
	play_turns(s, [[20, "treble"]])
	Rules.throw_dart(s, Board.score_at(0, 400, g))
	check(s.heat == 1.0, "a miss puts the Heat out")
	s.heat = 3.0
	s.visit = [{"hit": bed(5, "single")}]
	Rules.end_visit(s)
	check(s.heat == 2.0, "a cold turn halves it")
	finished += 1


func test_streak() -> void:
	var s := hot_stage({"mode": "701"})
	var r := play_turns(s, repeat([5, "single"], 7))
	check(r.map(func(x): return x.points) == [5, 5, 5, 10, 10, 10, 15], "streak grows every three")
	check(play_turns(s, [[9, "single"]])[0].points == 9, "another number breaks it")
	check(play_turns(s, [[5, "single"]])[0].points == 5, "and it starts again")
	finished += 1


func test_house_bonus() -> void:
	check(play_turns(hot_stage({"house": 3}), [[5, "single"]])[0].points == 8, "house bonus")
	finished += 1


func test_spot() -> void:
	var s := hot_stage({"mode": "701", "rng": func(): return 0.0})
	play_turns(s, [[5, "single"], [9, "single"]])
	var first: Dictionary = s.flash
	check(not first.is_empty(), "the spot lights on the third dart")
	var r := Rules.throw_dart(s, bed(first.number, first.ring))
	check(r.flashed and r.points == r.hit.value * 4, "flash pays x4")
	check(not Heat.on_spot(first, Heat.roll_spot(func(): return 0.0, first)), "the spot moves")
	finished += 1


func test_events() -> void:
	var c: Dictionary = play_turns(hot_stage({"mode": "701"}), repeat([20, "treble"], 3))[2]
	check(c.event == "180" and c.points == int(60 * 1.4 * 1.5), "180")
	check(play_turns(hot_stage(), [[6, "single"], [6, "double"], [6, "treble"]])[2].event == "Shanghai", "Shanghai")
	check(play_turns(hot_stage(), [[20, "treble"], [25, "bull"], [20, "treble"]])[2].event == "Big Fish", "Big Fish")
	finished += 1


func test_never_bust_on_a_boost() -> void:
	var s := hot_stage({"house": 5})
	s.score = 40
	s.heat = 3.0
	s.double_out = true
	check(labels(s) == ["D20"], "hint ignores a boost that would bust")
	var r := Rules.throw_dart(s, bed(20, "double"))
	check(r.chalked and s.status == "won", "counted plain")
	finished += 1


func test_cricket() -> void:
	var s := hot_stage({"mode": "cricket"})
	check(s.score == 21, "21 marks")
	check(play_turns(s, [[20, "treble"]])[0].points == 3, "treble closes")
	check(play_turns(s, [[20, "treble"]])[0].points == 0, "closed number")
	s.heat = 2.0
	check(play_turns(s, [[19, "single"]])[0].points == 2, "Heat adds a mark")
	check(play_turns(s, [[1, "treble"]])[0].points == 0, "not a cricket number")
	check(s.score == 16, "marks left")
	finished += 1


func test_gold_order() -> void:
	var s := Rules.new_stage(0, {}, {"mode": "701", "rng": func(): return 0.0})
	var r := play_turns(s, [[1, "single"], [2, "single"], [3, "single"]])
	check(r[2].orders.size() == 1 and r[2].orders[0].id == "count", "order filled")
	check(r[2].gold == 16, "order gold")
	check(play_turns(s, [[1, "single"], [2, "single"], [3, "single"]])[2].orders.is_empty(), "pays once")
	finished += 1


func test_modes() -> void:
	for i in 300:
		var modes := Config.roll_modes()
		var ok: bool = modes.size() == 5 and modes[0] in ["301", "501"]
		for j in modes.size():
			ok = ok and Config.MODES.has(modes[j]) and not (j > 0 and modes[j] == "cricket" and modes[j - 1] == "cricket")
		check(ok, "a run opens short and never has cricket twice running: %s" % [modes])
	finished += 1


func test_routes() -> void:
	var s := hot_stage({"mode": "701"}, {"shortcut": 1, "bounty": 1})
	var darts: int = s.darts_left
	var r: Dictionary = play_turns(s, [[6, "single"], [6, "double"], [6, "single"]])[2]
	check(r.event == "Shanghai" and s.darts_left == darts, "shortcut and bounty")
	var net := hot_stage({}, {"wideNet": 1})
	check(play_turns(net, [[19, "single"], [20, "single"], [25, "outer_bull"]])[2].event == "Big Fish", "wide net")
	check(play_turns(hot_stage({}, {"scenic": 1}), [[18, "treble"]])[0].points == 66, "scenic")
	var silk := hot_stage({"mode": "701"}, {"silk": 1})
	check(play_turns(silk, [[6, "single"], [6, "double"]])[1].points == 12 + 15, "silk road")
	var rat := hot_stage({}, {"cellar": 1})
	play_turns(rat, [[3, "single"]])
	check(rat.heat == 1.2, "cellar rat warms")
	play_turns(rat, [[5, "single"]])
	check(rat.heat == 1.2, "1 and 5 are too easy to hit by accident")
	check(play_turns(hot_stage({}, {"underdog": 1}), repeat([7, "single"], 4))[3].points == 37, "underdog")
	var dog := play_turns(hot_stage({"mode": "701"}, {"underdog": 1}),
		[7, 7, 7, 19, 7, 19, 19, 7].map(func(n): return [n, "single"]))
	check(dog[4].points == 37 and dog[7].points == 7, "one stray forgiven, two are not")
	finished += 1


func test_prize_board() -> void:
	for game in 200:
		var board := Prizes.new_board({})
		var kinds := {"common": 0, "uncommon": 0, "rare": 0}
		var ids := {}
		var right := true
		for p in board:
			kinds[p.rarity] += 1
			ids[p.id] = true
			right = right and Prizes.rarity(Prizes.upgrade(p.id)) == p.rarity
		check(kinds == Prizes.COUNT and ids.size() == Prizes.PEGS.size() and right, "each rarity in its number, all different")
	for u in Upgrades.UPGRADES:
		var expected := "common" if u.cost <= 14 else "uncommon" if u.cost <= 18 else "rare"
		check(Prizes.rarity(u) == expected and (u.cost < 15 or u.cost > 15), "rarity of " + u.id)
	# Prizes never touch, so one dart can only ever win one.
	for a in Prizes.PEGS.size():
		for b in range(a + 1, Prizes.PEGS.size()):
			check(Prizes.PEGS[a].distance_to(Prizes.PEGS[b]) > 56.0, "pegs apart")
	finished += 1


func test_mystery_balloon() -> void:
	for n in 100:
		var board := Prizes.new_board({})
		var hidden := board.filter(func(p): return p.mystery)
		check(hidden.size() == 1 and hidden[0].rarity == "rare" and hidden[0].id != "", "one hidden rare")
		var could := Prizes.candidates(board, {}, hidden[0])
		var other: Dictionary = board.filter(func(p): return p.rarity == "rare" and not p.mystery)[0]
		check(hidden[0].id in could and other.id not in could, "never the one on show")
		Prizes.throw_at(board, hidden[0].x, hidden[0].y)
		Prizes.refill(board, {})
		check(board.filter(func(p): return p.mystery and p.id != "").size() == 1, "a new one goes up")
	finished += 1


func test_prize_throws() -> void:
	var board := Prizes.new_board({})
	var target: Dictionary = board[5]
	var id: String = target.id
	var edge: float = Prizes.RADIUS[target.rarity] - 0.5
	var won := Prizes.throw_at(board, target.x + edge, target.y)
	check(won.id == id and won.gold == 0 and board[5].id == "", "you keep what you hit")
	check(Prizes.throw_at(board, target.x, target.y).gold == 2, "an empty peg pays 2 back")
	check(Prizes.throw_at(board, 0, 500).gold == 2, "a miss pays 2 back")
	check(3 * Prizes.REFUND < Prizes.PRICE, "missing on purpose never pays")
	Prizes.refill(board, {})
	check(board[5].id != "" and Prizes.rarity(Prizes.upgrade(board[5].id)) == board[5].rarity, "restocked")
	# What has reached its limit comes down.
	var maxed := {board[0].id: Prizes.upgrade(board[0].id).max}
	var old: String = board[0].id
	Prizes.refill(board, maxed)
	check(board.all(func(p): return p.id != old), "maxed prizes are taken down")
	finished += 1


func test_slots() -> void:
	var seen := {}
	for slot in Loadout.SLOTS:
		for id in Loadout.SLOTS[slot]:
			seen[id] = true
			check(not Prizes.upgrade(id).is_empty(), "no such upgrade: " + id)
	check(seen.size() == Upgrades.UPGRADES.size(), "every upgrade has a slot")
	var owned := {}
	check(Loadout.win(owned, "wideTreble") == "fitted", "free slot")
	check(Loadout.win(owned, "wideTreble") == "levelled" and owned.wideTreble == 2, "levels up")
	Loadout.win(owned, "wideTreble")
	check(Loadout.win(owned, "wideTreble") == "maxed" and owned.wideTreble == 3, "up to its maximum")
	check(Loadout.win(owned, "fatBull") == "full" and owned == {"wideTreble": 3}, "one tip")
	Loadout.swap(owned, "wideTreble", "fatBull")
	check(owned == {"fatBull": 1}, "the old part and its levels go")
	for id in ["spareDarts", "softLanding", "masterKey"]:
		check(Loadout.win(owned, id) == "fitted", "three charms")
	check(Loadout.win(owned, "coinPurse") == "full", "not a fourth")
	Loadout.swap(owned, "softLanding", "coinPurse")
	check(Loadout.fitted(owned, "charm") == ["spareDarts", "masterKey", "coinPurse"], "charm swapped")
	finished += 1


func test_plain_start() -> void:
	var s := Rules.new_stage(0, {}, {"mode": "501", "house": 3, "orders": []})
	var turn := play(s, repeat([20, "treble"], 3))
	check(turn.all(func(t): return t.points == 60), "a new run scores the plain bed")
	check(s.heat == 1.0 and s.flash.is_empty() and s.score == 321, "no Heat and no spot")
	var board := Prizes.new_board({})
	check(board.all(func(p): return not p.id in ["shortcut", "wideNet", "cellar", "underdog"]),
		"nothing on offer that needs a rule you lack")
	finished += 1


func test_drinks() -> void:
	check(Drinks.DRINKS.size() == 6, "six drinks")
	var ale := Rules.hand_mods(hot_stage({"drink": "ale"}))
	check(is_equal_approx(ale.sway, 0.8) and is_equal_approx(ale.scatter, 1.1), "ale")
	var rum := hot_stage({"drink": "rum", "mode": "701"})
	check(rum.heat == 1.5 and play_turns(rum, [[19, "single"]])[0].points == 28, "rum")
	check(Rules.hand_mods(hot_stage({"drink": "coffee"})).hold_time == 2.0, "coffee")
	var stout := hot_stage({"drink": "stout"})
	stout.heat = 3.0
	stout.visit = [{"hit": bed(5, "single")}]
	Rules.end_visit(stout)
	check(stout.heat == 3.0, "stout")
	var scrumpy := hot_stage({"drink": "scrumpy", "mode": "701", "rng": func(): return 0.0})
	Rules.throw_dart(scrumpy, bed(5, "single"))
	var second: Dictionary = scrumpy.flash
	check(not second.is_empty(), "scrumpy lights the second dart")
	Rules.throw_dart(scrumpy, bed(9, "single"))
	check(not scrumpy.flash.is_empty() and not Heat.on_spot(second, scrumpy.flash), "and the third, elsewhere")
	var plain_one := hot_stage({"mode": "701"})
	Rules.throw_dart(plain_one, bed(5, "single"))
	check(plain_one.flash.is_empty(), "without it the second dart is dark")
	var port := Rules.new_stage(0, {}, {"mode": "701", "drink": "port", "rng": func(): return 0.0})
	check(play_turns(port, [[1, "single"], [2, "single"], [3, "single"]])[2].gold == 32, "port doubles orders")
	finished += 1


func test_sum_adds_up() -> void:
	var seeds := [5]
	var rng := func() -> float:
		seeds[0] = (seeds[0] * 48271) % 2147483647
		return seeds[0] / 2147483647.0
	var checked := 0
	var wrong := 0
	for game in 600:
		var owned := {}
		for u in Upgrades.UPGRADES:
			if rng.call() < 0.3:
				owned[u.id] = 1
		var build: Dictionary = [{}, {"flight": "kraken"}, {"barrel": "bottle"}, {"barrel": "captain"}][game % 4]
		var s := Rules.new_stage(game % 5, owned, {"mode": "701", "build": build, "house": 1 + game % 5, "rng": rng})
		var board := Board.geometry(s.mods)
		while s.status == "playing":
			# Cluster the throws high on the board so streaks and events happen.
			var x: float = (rng.call() - 0.5) * 120.0
			var y: float = rng.call() * 190.0 - 20.0
			var r := Rules.throw_dart(s, Board.score_at(x, y, board))
			if not r.bust and not r.chalked and r.hit.value > 0:
				var p: Dictionary = r.parts
				var flat := 0
				for f in p.flats:
					flat += f[1]
				var worked := floori(roundf((r.hit.value + flat) * p.bonus * p.heat * p.flash * 100.0) / 100.0)
				if worked != r.points or Sum.parts_of(r).back().text != "= %d" % r.points:
					wrong += 1
				checked += 1
			if r.visit_over and s.status == "playing":
				Rules.end_visit(s)
	check(wrong == 0, "%d sums did not work out to the points" % wrong)
	check(checked > 5000, "only %d darts checked" % checked)
	finished += 1


func test_sum_reads_plainly() -> void:
	var miss := {"hit": {"value": 0, "label": "Miss"}, "points": 0, "bust": false}
	check(Sum.parts_of(miss).map(func(p): return p.text) == ["Miss"], "miss")
	var s := hot_stage({"mode": "cricket"})
	var r := Rules.throw_dart(s, Board.score_at(0, 103, Board.geometry()))
	check(Sum.parts_of(r).map(func(p): return p.text) == ["T20", "= 3 marks"], "cricket marks")
	finished += 1
