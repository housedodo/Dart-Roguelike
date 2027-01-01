## Stage state and the 501 rules. Static functions over a plain Dictionary.
## Mirrors src/game/rules.js.
extends RefCounted

const Config := preload("res://game/config.gd")
const Board := preload("res://game/board.gd")
const Upgrades := preload("res://game/upgrades.gd")

const HAT_TRICK_LIMIT := 3


static func new_stage(index: int, owned: Dictionary = {}, dart: String = "house", purse: int = 0) -> Dictionary:
	var stage: Dictionary = Config.STAGES[index]
	var mods := Upgrades.mods_for(owned, dart)
	var score: int = Config.START_SCORE - mods.head_start
	return {
		"index": index, "mods": mods,
		"double_out": stage.double_out,
		"score": score,
		"visit_start": score,
		"darts_left": stage.darts + mods.extra_darts,
		"visit": [],           # darts thrown in the current visit
		"visit_raw": 0,        # board value of the visit, used for gold awards
		"mercy": mods.mercy,
		"last_number": -1,     # -1 after a miss or before the first dart
		"hot": 0,              # trebles, doubles and bulls in a row
		"hat_tricks": 0,
		"purse": purse,
		"visit_purse": purse,  # frozen for the turn, so finish hints stay exact
		"status": "playing",   # "playing" | "won" | "lost"
	}


static func is_neighbour(a: int, b: int) -> bool:
	var i := Board.SECTORS.find(a)
	var j := Board.SECTORS.find(b)
	if i < 0 or j < 0:
		return false
	var d := absi(i - j)
	return d == 1 or d == 19


## What a hit is worth once effects apply, and which effects took part.
## Percentages add together and are limited by mods.cap.
static func score_hit(state: Dictionary, hit: Dictionary, dart: int, last: int, hot: int) -> Dictionary:
	if hit.value == 0:
		return {"points": 0, "sources": []}
	var m: Dictionary = state.mods
	var neighbour := is_neighbour(hit.number, last)
	var bonuses := []  # [amount, name]
	if dart == 2:
		bonuses.append([m.third_dart, "Last Orders"])
	if hit.number == last or (m.tentacles and neighbour):
		bonuses.append([m.streak, "On a Roll"])
	if neighbour:
		bonuses.append([m.neighbour, "Good Neighbours"])
	bonuses.append([m.hot * mini(hot, 3), "Hot Hand"])
	if m.purse:
		bonuses.append([mini(20, floori(state.visit_purse / 4.0)) / 100.0, "Heavy Purse"])
	bonuses.append([m.all_bonus, "Glass Cannon"])
	if hit.ring == "treble":
		bonuses.append([m.royal, "Royal Seal"])

	var sources := []
	var bonus := 1.0
	var flat := 0
	for entry in bonuses:
		if entry[0] > 0.0:
			bonus += entry[0]
			sources.append(entry[1])
	if hit.ring == "treble" and m.treble_bonus > 0:
		flat += m.treble_bonus
		sources.append("Brass Trebles")
	if m.tentacles and neighbour:
		flat += 5
		sources.append("Tentacles")
	# Rounded before flooring so 60 x 1.15 is 69, not 68.
	var raw: float = (hit.value + flat) * minf(bonus, m.cap)
	return {"points": floori(roundf(raw * 100.0) / 100.0), "sources": sources}


## The hand settings for the next dart.
static func hand_mods(state: Dictionary) -> Dictionary:
	var m: Dictionary = state.mods
	return {"sway": m.sway - m.tailwind * state.visit.size(), "scatter": m.scatter, "hold_time": m.hold_time}


static func can_finish_on(state: Dictionary, hit: Dictionary) -> bool:
	if not state.double_out:
		return true
	return hit.mult == 2 or (state.mods.master_out and hit.mult == 3)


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
	var scored := score_hit(state, hit, state.visit.size(), state.last_number, state.hot)
	var left: int = state.score - scored.points
	var result := {
		"hit": hit, "points": scored.points, "sources": scored.sources, "gold": 0, "awards": [],
		"bust": false, "mercy": false, "hat_trick": false, "visit_over": false, "clear_gold": 0,
	}

	state.darts_left -= 1
	state.visit.append({"hit": hit, "points": scored.points})
	state.visit_raw += hit.value
	state.last_number = hit.number if hit.value > 0 else -1
	state.hot = state.hot + 1 if hit.mult > 1 else 0

	var hit_gold: int = Config.GOLD.get(hit.ring, 0)
	if hit.ring == "treble" or hit.ring == "double":
		hit_gold += state.mods.plunder

	var bust: bool = left < 0 or (state.double_out and (left == 1 or (left == 0 and not can_finish_on(state, hit))))
	if bust:
		result.bust = true
		result.visit_over = true
		state.score = state.visit_start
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
		result.visit_over = state.visit.size() == 3 or left == 0 or state.darts_left <= 0

	if result.visit_over and not bust:
		var raw: int = state.visit_raw
		if raw == 180:
			result.awards.append({"name": "180!", "gold": Config.GOLD.maximum})
		elif raw >= 140:
			result.awards.append({"name": "140+", "gold": Config.GOLD.ton_forty})
		elif raw >= 100:
			result.awards.append({"name": "Ton", "gold": Config.GOLD.ton})

	var earned := hit_gold
	for award in result.awards:
		earned += award.gold
	result.gold = roundi(earned * (1.0 + state.mods.gold_bonus))

	state.purse += result.gold
	state.darts_left = maxi(0, state.darts_left)
	if state.score == 0:
		state.status = "won"
		result.visit_over = true
		result.clear_gold = Config.GOLD.stage_clear + Config.GOLD.per_spare_dart * state.darts_left
	elif state.darts_left == 0:
		state.status = "lost"
		result.visit_over = true
	return result


static func end_visit(state: Dictionary) -> void:
	state.visit = []
	state.visit_raw = 0
