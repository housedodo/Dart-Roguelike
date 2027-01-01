## Port of test/rules.test.js. Run from the godot/ folder:
##   godot --headless --script res://tests/run_tests.gd
extends SceneTree

const Board := preload("res://game/board.gd")
const Rules := preload("res://game/rules.gd")
const Upgrades := preload("res://game/upgrades.gd")
const Checkout := preload("res://game/checkout.gd")

var g := Board.geometry()
var failures := 0
var finished := 0


func _initialize() -> void:
	var tests := [
		test_beds, test_nine_darter, test_bust, test_mercy, test_double_out, test_gold,
		test_out_of_darts, test_checkout, test_stack_limits, test_effect_count, test_combo_cap,
		test_royal_seal, test_neighbours, test_heavy_purse, test_dart_powers, test_finish_hints,
		test_hat_trick_limit,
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


func play(state: Dictionary, beds: Array) -> Array:
	return beds.map(func(b): return Rules.throw_dart(state, bed(b[0], b[1])))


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
	var s := Rules.new_stage(3)
	var path := []
	for i in 7:
		path.append([20, "treble"])
	path.append_array([[19, "treble"], [12, "double"]])
	var last := {}
	for b in path:
		last = Rules.throw_dart(s, bed(b[0], b[1]))
		if last.visit_over and s.status == "playing":
			Rules.end_visit(s)
	check(s.status == "won", "nine-darter wins")
	check(last.clear_gold == 14 + (21 - 9), "clear gold")
	finished += 1


func test_bust() -> void:
	var s := Rules.new_stage(0)
	s.score = 30
	var before: int = s.darts_left
	var r := Rules.throw_dart(s, bed(20, "treble"))
	check(r.bust and s.score == 30, "bust restores score")
	check(s.darts_left == before - 3, "bust forfeits visit")
	check(r.gold == 0, "no gold on bust")
	finished += 1


func test_mercy() -> void:
	var s := Rules.new_stage(0, {"softLanding": 1})
	s.score = 30
	var before: int = s.darts_left
	check(Rules.throw_dart(s, bed(20, "treble")).mercy, "first bust is forgiven")
	check(s.darts_left == before, "darts refunded")
	Rules.end_visit(s)
	check(not Rules.throw_dart(s, bed(20, "treble")).mercy, "only the first")
	finished += 1


func test_double_out() -> void:
	var s := Rules.new_stage(3)
	s.score = 20
	check(Rules.throw_dart(s, bed(20, "single")).bust, "single cannot finish")
	var k := Rules.new_stage(3, {"masterKey": 1})
	k.score = 60
	Rules.throw_dart(k, bed(20, "treble"))
	check(k.status == "won", "Master Key finishes on a treble")
	finished += 1


func test_gold() -> void:
	var r := Rules.throw_dart(Rules.new_stage(0, {"brassTreble": 3}), bed(20, "treble"))
	check(r.points == 72, "boosted points")
	check(r.gold == 3, "gold follows the board")
	finished += 1


func test_out_of_darts() -> void:
	var s := Rules.new_stage(4)
	while s.status == "playing":
		if Rules.throw_dart(s, Board.score_at(0, 999, g)).visit_over and s.status == "playing":
			Rules.end_visit(s)
	check(s.status == "lost", "lost when darts run out")
	finished += 1


func labels(state: Dictionary) -> Array:
	return Checkout.suggest(state).map(func(b): return b.label)


func test_checkout() -> void:
	var s := Rules.new_stage(3)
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
	check(Upgrades.roll_shop(owned).is_empty(), "nothing left to offer")
	check(Upgrades.mods_for(owned).sway > 0.6, "sway limit")
	finished += 1


func test_effect_count() -> void:
	var ids := {}
	for u in Upgrades.UPGRADES:
		ids[u.id] = true
	check(Upgrades.UPGRADES.size() == 20 and ids.size() == 20, "twenty distinct effects")
	finished += 1


func test_combo_cap() -> void:
	var s := Rules.new_stage(0, {"lastOrders": 2, "onARoll": 2, "hotHand": 2})
	var r := play(s, [[20, "treble"], [20, "treble"], [20, "treble"]])
	check(r[0].points == 60 and r[1].points == 90 and r[2].points == 90, "combos cap at x1.5")
	check(r[2].sources == ["Last Orders", "On a Roll", "Hot Hand"], "sources named")
	finished += 1


func test_royal_seal() -> void:
	var s := Rules.new_stage(0, {"lastOrders": 2, "onARoll": 2}, "captain")
	check(play(s, [[20, "treble"], [20, "treble"], [20, "treble"]])[2].points == 105, "raised limit")
	finished += 1


func test_neighbours() -> void:
	var plain := Rules.new_stage(0, {"neighbourly": 1})
	check(play(plain, [[20, "single"], [1, "single"]])[1].points == 1, "neighbour bonus")
	var two := Rules.new_stage(0, {"neighbourly": 2})
	check(play(two, [[1, "single"], [20, "single"]])[1].points == 26, "stacked neighbour bonus")
	var k := Rules.new_stage(0, {"onARoll": 1, "hatTrick": 1}, "kraken")
	var before: int = k.darts_left
	var r := play(k, [[20, "single"], [1, "single"], [20, "single"]])
	check(r[1].points == 6, "tentacles points")
	check(r[2].hat_trick and k.darts_left == before - 2, "tentacles hat trick")
	finished += 1


func test_heavy_purse() -> void:
	var s := Rules.new_stage(0, {"heavyPurse": 1}, "house", 400)
	check(play(s, [[20, "single"]])[0].points == 24, "purse capped")
	finished += 1


func test_dart_powers() -> void:
	check(play(Rules.new_stage(0, {}, "corsair"), [[20, "double"]])[0].gold == 4, "plunder")
	var h := Board.geometry(Upgrades.mods_for({}, "harpoon"))
	check(Board.score_at(0, h.double_in - 2, h).ring == "double", "reel in, inside")
	check(Board.score_at(0, h.double_out + 2, h).ring == "double", "reel in, outside")
	check(Board.score_at(0, h.double_out + 4, h).ring == "miss", "reel in, too far")
	var b := Rules.new_stage(0, {}, "bottle")
	check(play(b, [[20, "treble"]])[0].points == 69, "glass cannon")
	check(Rules.hand_mods(b).scatter > 1.0, "glass cannon spreads")
	var t := Rules.new_stage(0, {}, "gull")
	play(t, [[20, "single"], [20, "single"]])
	check(absf(Rules.hand_mods(t).sway - 0.7) < 1e-9, "tailwind")
	finished += 1


func test_finish_hints() -> void:
	var s := Rules.new_stage(3, {"hotHand": 1})
	s.score = 100
	var last := {}
	for b in Checkout.suggest(s):
		last = Rules.throw_dart(s, bed(b.number, b.ring))
	check(not last.is_empty() and not last.bust and s.status == "won", "hint finishes with combos")
	finished += 1


func test_hat_trick_limit() -> void:
	var s := Rules.new_stage(0, {"hatTrick": 1})
	var paid := 0
	for turn in 5:
		if play(s, [[5, "single"], [5, "single"], [5, "single"]])[2].hat_trick:
			paid += 1
		Rules.end_visit(s)
	check(paid == 3, "pays three times")
	finished += 1
