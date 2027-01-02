## Stage state and the rules of 301/501/701 and cricket. Static functions over
## a plain Dictionary. Mirrors src/game/rules.js.
extends RefCounted

const Config := preload("res://game/config.gd")
const Board := preload("res://game/board.gd")
const Upgrades := preload("res://game/upgrades.gd")
const Heat := preload("res://game/heat.gd")
const Orders := preload("res://game/orders.gd")
const Drinks := preload("res://game/drinks.gd")
const Challenges := preload("res://game/challenges.gd")

const HAT_TRICK_LIMIT := 3
## The Cellar Rat's beds. 1 and 5 are left out: they flank the 20.
const CELLAR := [2, 3, 4, 6, 7]


## Options: build, purse, mode, house, rng, classic, orders, drink, challenge, drunk
## (how drunk the last game left you). `classic` turns off
## Heat, streaks, the flashing spot and gold orders. `rng` returns 0 up to 1.
static func new_stage(index: int, owned: Dictionary = {}, options: Dictionary = {}) -> Dictionary:
	var stage: Dictionary = Config.STAGES[index]
	var mode: String = options.get("mode", "501")
	var game: Dictionary = Config.MODES[mode]
	var mods := Upgrades.mods_for(owned, options.get("build", {}))
	var drink: String = options.get("drink", "")
	Drinks.apply(mods, drink)
	var drunk := Drinks.drunk(options.get("drunk", 0), drink)
	mods.sway += Drinks.SWAY * Drinks.haze(drunk)
	mods.scatter += Drinks.SCATTER * Drinks.haze(drunk)
	var challenge: String = options.get("challenge", "")
	var rule: Dictionary = Challenges.LIST.get(challenge, {})
	for key in rule.get("mods", {}):
		mods[key] += rule.mods[key]
	var rng: Callable = options.get("rng", Callable())
	var classic: bool = options.get("classic", false)
	var purse: int = options.get("purse", 0)
	var cricket := {}
	if mode == "cricket":
		for number in game.numbers:
			cricket[number] = game.marks
	var score: int = game.numbers.size() * game.marks if cricket else game.start - mods.head_start
	var lent := roundi(game.darts[index] * rule.get("share", 0.0))
	var budget: int = game.darts[index] + mods.extra_darts + lent
	var orders := []
	if not classic:
		orders = options.orders if options.has("orders") else Orders.roll_orders(rng)
	if drink == "port":
		orders = orders.map(func(o): return o.merged({"gold": o.gold * 2}, true))
	return {
		"index": index, "mode": mode, "challenge": challenge, "lent": lent, "drunk": drunk, "mods": mods, "classic": classic, "drink": drink,
		"house": options.get("house", 0), "rng": rng,
		"cricket": cricket,    # marks still needed by number; empty otherwise
		"double_out": not cricket and stage.double_out,
		"score": score,
		"visit_start": score,
		"darts_left": budget,
		"budget": budget,
		"visit": [],           # darts thrown in the current visit
		"visit_raw": 0,        # board value of the visit, used for gold awards
		"mercy": mods.mercy,
		"last_number": -1,     # -1 after a miss or before the first dart
		"hot": 0,              # trebles, doubles and bulls in a row
		"hat_tricks": 0,
		"thrown": 0,           # darts thrown this game, refunds and all
		"purse": purse,        # gold held, for Heavy Purse
		"gold_owed": 0.0,      # the part of a gold bonus not yet a whole coin
		"visit_purse": purse,  # frozen for the turn, so finish hints stay exact
		"heat": Drinks.HEAD_START_HEAT if drink == "rum" else 1.0,
		"streak": {"number": -1, "count": 0, "slipped": false},
		"flash": {},           # the lit bed, on the third dart of each turn
		"last_flash": {},
		"orders": orders,
		"status": "playing",   # "playing" | "won" | "lost"
	}


static func is_neighbour(a: int, b: int) -> bool:
	var i := Board.SECTORS.find(a)
	var j := Board.SECTORS.find(b)
	if i < 0 or j < 0:
		return false
	var d := absi(i - j)
	return d == 1 or d == 19


static func can_finish_on(state: Dictionary, hit: Dictionary) -> bool:
	if not state.double_out:
		return true
	return hit.mult == 2 or (state.mods.master_out and hit.mult == 3)


## May this many points be left after this hit?
static func _legal(state: Dictionary, left: int, hit: Dictionary) -> bool:
	return left >= 0 and not (state.double_out and (left == 1 or (left == 0 and not can_finish_on(state, hit))))


static func _round2(n: float) -> float:
	return roundf(n * 100.0) / 100.0


static func _is_cellar(hit: Dictionary) -> bool:
	return hit.ring == "single" and hit.number in CELLAR


## What a hit is worth and what it does to Heat. The context describes the
## moment of the throw (dart, last, hot, heat, streak, before, left, spot), so
## the finish hint can look ahead without changing state. `explain: false`
## skips the working.
static func score_hit(state: Dictionary, hit: Dictionary, context: Dictionary = {}) -> Dictionary:
	var m: Dictionary = state.mods
	var dart: int = context.get("dart", state.visit.size())
	var last: int = context.get("last", state.last_number)
	var hot: int = context.get("hot", state.hot)
	var heat: float = context.get("heat", state.heat)
	var streak: Dictionary = context.get("streak", state.streak)
	var before: Array = context.before if context.has("before") else state.visit.map(func(d): return d.hit)
	var left: int = context.get("left", state.score)
	var spot: Dictionary = context.get("spot", state.flash)
	var explain: bool = context.get("explain", true)
	var voided := false
	if state.challenge and hit.value > 0:
		var as_counted := Challenges.counted(state.challenge, hit, before, last)
		voided = as_counted.is_empty()
		hit = Board.make_hit(0, 0, "miss") if voided else as_counted
	var classic: bool = state.classic
	var sources := []
	var neighbour := is_neighbour(hit.number, last)

	# Streak: the same number again and again.
	var same: bool = hit.value > 0 and (hit.number == streak.number or (m.tentacles and is_neighbour(hit.number, streak.number)))
	var count: int = streak.count if same else 0
	# An Underdog's run on a low number survives one stray dart, not two in a row.
	var slip: bool = not same and m.underdog > 0 and streak.number <= 10 and streak.count > 1 and not streak.slipped
	var next_streak: Dictionary = {"number": streak.number, "count": streak.count, "slipped": true} if slip \
		else {"number": hit.number if hit.value > 0 else -1, "count": count + 1 if hit.value > 0 else 0, "slipped": false}

	if hit.value == 0:
		return {"points": 0, "sources": sources, "parts": {}, "heat": heat if classic else 1.0,
			"counted": hit, "voided": voided,
			"streak": next_streak, "event": "", "flashed": false, "chalked": false}

	# Percentage bonuses add together; flat ones are added to the bed first.
	var percents := []  # [amount, name]
	if dart == 2:
		percents.append([m.third_dart, "Last Orders"])
	if hit.number == last or (m.tentacles and neighbour):
		percents.append([m.streak, "On a Roll"])
	if neighbour:
		percents.append([m.neighbour, "Good Neighbours"])
	percents.append([m.hot * mini(hot, 3), "Hot Hand"])
	if m.purse:
		percents.append([mini(20, floori(state.visit_purse / 4.0)) / 100.0, "Heavy Purse"])
	percents.append([m.all_bonus, "Glass Cannon"])
	if hit.ring == "treble":
		percents.append([m.royal, "Royal Seal"])

	var bonus := 1.0
	var names := []
	for entry in percents:
		if entry[0] > 0.0:
			bonus += entry[0]
			names.append(entry[1])

	var flats := []  # [name, amount]
	var ball: bool = hit.ring == "bull" or hit.ring == "outer_bull"
	# Silk Road: walking round the beds of one number within a turn.
	var silk: bool = m.silk > 0 and hit.number != 20 and not before.is_empty() \
		and before.back().number == hit.number \
		and before.all(func(h): return h.number != hit.number or h.mult != hit.mult)
	if hit.ring == "treble" and m.treble_bonus != 0:
		flats.append(["Brass Trebles", m.treble_bonus])
	if m.tentacles and neighbour:
		flats.append(["Tentacles", 5])
	if hit.ring == "treble" and hit.number <= 18 and m.scenic != 0:
		flats.append(["Scenic Route", m.scenic])
	if ball and m.bait != 0:
		flats.append(["Live Bait", 5 * m.bait])
	if silk:
		flats.append(["Silk Road", 15 * m.silk])

	var event: String = "" if classic else Heat.big_event(before, hit, m)
	var now := heat
	var flashed := false
	var chalk := 0
	if not classic:
		var each: int = Heat.STREAK_BONUS + (m.underdog if hit.number <= 10 else 0)
		var run: int = count / Heat.STREAK_EVERY * each if m.streaks else 0
		if run != 0:
			flats.append(["Streak", run])
		chalk = state.house if m.chalk else 0
		if event and m.heat:
			now = minf(Heat.MAX, now * Heat.EVENTS[event])
		flashed = Heat.on_spot(spot, hit)

	var flat := chalk
	for entry in flats:
		flat += entry[1]
	var multiplier: float = minf(bonus, m.cap)
	# Rounded before flooring so 60 x 1.15 is 69, not 68.
	var raw: float = (hit.value + flat) * multiplier * now * (Heat.FLASH_MULT if flashed else 1)
	var points := floori(roundf(raw * 100.0) / 100.0)
	# Boosts never bust you: the chalker counts the plain bed instead.
	var chalked: bool = not state.cricket and not classic and points != hit.value and not _legal(state, left - points, hit)
	if chalked:
		points = hit.value
	elif explain:
		sources = names.duplicate()
		for entry in flats:
			sources.append(entry[0])
		if now > 1.0:
			sources.append("Heat")
		if flashed:
			sources.append("Flash")

	var extra: float = (0.3 * m.silk if silk else 0.0) + (0.1 * m.bait if hit.ring == "bull" else 0.0) \
		+ (m.cellar if _is_cellar(hit) else 0.0)
	var next_heat: float = heat if classic or not m.heat else _round2(minf(Heat.MAX, now + Heat.GAIN.get(hit.ring, 0.0) + extra))
	var parts := {}
	if explain:
		var shown := flats.duplicate()
		if chalk != 0:
			shown.append(["Chalk", chalk])
		parts = {"flats": shown, "names": names, "bonus": multiplier, "heat": now,
			"flash": Heat.FLASH_MULT if flashed else 1}
	return {"points": points, "sources": sources, "parts": parts, "heat": next_heat,
		"streak": next_streak, "event": event, "flashed": flashed, "chalked": chalked,
		"counted": hit, "voided": false}


## Marks a hit takes off the cricket board, without applying them.
static func _cricket_marks(state: Dictionary, hit: Dictionary, scored: Dictionary) -> int:
	var open: int = state.cricket.get(hit.number, 0) if hit.value > 0 else 0
	if open == 0:
		return 0
	var marks: int = (hit.mult + (1 if scored.heat >= 2.0 else 0)) * (Heat.FLASH_MULT if scored.flashed else 1)
	return mini(open, marks)


## The hand settings for the next dart.
static func hand_mods(state: Dictionary) -> Dictionary:
	var m: Dictionary = state.mods
	return {"sway": m.sway - m.tailwind * state.visit.size(), "scatter": m.scatter, "hold_time": m.hold_time}


static func _same_number(state: Dictionary) -> bool:
	var first: Dictionary = state.visit[0].hit
	if first.value == 0:
		return false
	for thrown in state.visit:
		var h: Dictionary = thrown.hit
		if h.value == 0:
			return false
		if h.number != first.number and not (state.mods.tentacles and is_neighbour(h.number, first.number)):
			return false
	return true


## Apply one dart. Changes `state` and returns what happened, for the UI.
static func throw_dart(state: Dictionary, hit: Dictionary) -> Dictionary:
	assert(state.status == "playing", "stage is over")
	if state.visit.is_empty():
		state.visit_start = state.score
		state.visit_raw = 0
		state.visit_purse = state.purse
	var scored := score_hit(state, hit)
	var event: String = scored.event
	var is_cricket: bool = not state.cricket.is_empty()
	var marks := _cricket_marks(state, scored.counted, scored) if is_cricket else 0
	var points: int = marks if is_cricket else scored.points
	var left: int = state.score - points
	var result := {
		"hit": hit, "points": points, "sources": scored.sources, "parts": scored.parts,
		"event": event, "flashed": scored.flashed, "chalked": scored.chalked, "voided": scored.voided,
		"cricket": {"heat": scored.heat >= 2.0, "flash": Heat.FLASH_MULT if scored.flashed else 1} if is_cricket else {},
		"gold": 0, "awards": [], "orders": [], "bust": false, "mercy": false, "hat_trick": false,
		"bounty": false, "visit_over": false, "clear_gold": 0,
	}
	if marks:
		state.cricket[scored.counted.number] -= marks
	state.heat = scored.heat
	state.streak = scored.streak
	if state.flash:
		state.last_flash = state.flash
		state.flash = {}

	state.darts_left -= 1
	state.thrown += 1
	state.visit.append({"hit": hit, "points": points})
	state.visit_raw += hit.value
	state.last_number = hit.number if hit.value > 0 else -1
	state.hot = state.hot + 1 if hit.mult > 1 else 0

	var hit_gold: int = Config.GOLD.get(hit.ring, 0)
	if hit.ring == "treble" or hit.ring == "double":
		hit_gold += state.mods.plunder
	if hit.ring == "bull" or hit.ring == "outer_bull":
		hit_gold += state.mods.bait

	var bust: bool = not is_cricket and not _legal(state, left, hit)
	if bust:
		result.bust = true
		result.visit_over = true
		state.score = state.visit_start
		state.heat = 1.0
		if state.mercy > 0:
			state.mercy -= 1
			result.mercy = true
			state.darts_left += state.visit.size()      # the whole visit is refunded
		else:
			state.darts_left -= 3 - state.visit.size()  # rest of the visit is forfeit
		hit_gold = 0
	else:
		state.score = left
		# Hat Trick: paid before checking whether the darts have run out.
		if state.mods.hat_trick > 0 and state.hat_tricks < HAT_TRICK_LIMIT and state.visit.size() == 3 \
				and left > 0 and _same_number(state):
			state.hat_tricks += 1
			result.hat_trick = true
			state.darts_left += state.mods.hat_trick
		if left > 0 and ((event == "Shanghai" and state.mods.bounty) or (event == "Big Fish" and state.mods.trophy)):
			state.darts_left += 3
			result.bounty = true
		result.visit_over = state.visit.size() == 3 or left == 0 or state.darts_left <= 0

	if result.visit_over and not bust:
		var raw: int = state.visit_raw
		if raw == 180:
			result.awards.append({"name": "180!", "gold": Config.GOLD.maximum})
		elif raw >= 140:
			result.awards.append({"name": "140+", "gold": Config.GOLD.ton_forty})
		elif raw >= 100:
			result.awards.append({"name": "Ton", "gold": Config.GOLD.ton})

	if result.bounty:
		result.awards.append({"name": "%s bounty" % event, "gold": 20})
	result.orders = Orders.advance(state.orders, hit, state.visit.map(func(d): return d.hit))
	var earned := hit_gold
	for award in result.awards + result.orders:
		earned += award.gold
	# A dart earns a coin or two, so a bonus is saved up until it makes one.
	var owed: float = earned * (1.0 + state.mods.gold_bonus) + state.gold_owed
	result.gold = floori(owed + 0.001)
	state.gold_owed = owed - result.gold

	state.purse += result.gold
	state.darts_left = maxi(0, state.darts_left)
	if state.score == 0:
		state.status = "won"
		result.visit_over = true
		result.clear_gold = Config.GOLD.stage_clear + floori(Config.GOLD.per_spare_dart * state.darts_left)
	elif state.darts_left == 0:
		state.status = "lost"
		result.visit_over = true
	# The spot lights up for the third dart of every turn, and on Scrumpy for
	# the second too.
	if not state.classic and state.mods.spot and state.status == "playing" and not result.visit_over \
			and (state.visit.size() == 2 or (state.drink == "scrumpy" and state.visit.size() == 1)):
		state.flash = Heat.roll_spot(state.rng, state.last_flash)
	return result


static func end_visit(state: Dictionary) -> void:
	# A turn with nothing hot in it lets the Heat cool halfway. For a Cellar
	# Rat, small singles count as hot.
	var warm := func(d): return Heat.GAIN.has(d.hit.ring) or (state.mods.cellar > 0.0 and _is_cellar(d.hit))
	if not state.visit.any(warm) and state.drink != "stout":
		state.heat = _round2(1.0 + (state.heat - 1.0) / 2.0)
	state.flash = {}
	state.visit = []
	state.visit_raw = 0
