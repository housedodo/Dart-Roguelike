## Shared simulated player: throws with a normal spread of `sigma` millimetres,
## goes for the finish or the flashing spot, and otherwise the obvious bed.
## Mirrors tools/sim.mjs, and with the same seed throws the same darts.
extends RefCounted

const Board := preload("res://game/board.gd")
const Rules := preload("res://game/rules.gd")
const Upgrades := preload("res://game/upgrades.gd")
const Checkout := preload("res://game/checkout.gd")
const Heat := preload("res://game/heat.gd")
const Prizes := preload("res://game/prizes.gd")
const Loadout := preload("res://game/loadout.gd")
const Drinks := preload("res://game/drinks.gd")
const Config := preload("res://game/config.gd")
const Challenges := preload("res://game/challenges.gd")

var _seed := 1


func reseed(n: int) -> void:
	_seed = n


func random() -> float:
	_seed = (_seed * 48271) % 2147483647
	return _seed / 2147483647.0


func _gauss() -> float:
	var radius := sqrt(-2.0 * log(random()))
	return radius * cos(TAU * random())


static func _bed(number: int, ring: String) -> Dictionary:
	return {"number": number, "ring": ring}


## Where a player who wants the gold would throw for the first open order.
func _order_bed(s: Dictionary) -> Dictionary:
	var open: Array = s.orders.filter(func(x): return not x.done)
	if open.is_empty():
		return {}
	var o: Dictionary = open[0]
	var thrown: Array = s.visit.map(func(d): return d.hit.number)
	var missing := func(numbers: Array, otherwise: int) -> int:
		for n in numbers:
			if n not in thrown:
				return n
		return otherwise
	match o.id:
		"count": return _bed(o.progress + 1, "single")
		"breakfast": return _bed(missing.call([20, 5, 1], 20), "single")
		"sevens": return _bed(7, "single")
		"change": return _bed(missing.call([1, 2, 3, 4, 5, 6], 1), "single")
		"tiny": return _bed(3, "double")
		"fours": return _bed(4, "single")
	return _bed(10 if o.progress else 5, "single")


## A player committed to a route. Returns {} to fall back to the usual aim.
func _route_bed(s: Dictionary, route: String) -> Dictionary:
	var turn: Array = s.visit.map(func(d): return d.hit)
	if route == "shanghai" and s.score > 120:
		var number: int = turn[0].number if turn and turn[0].value > 0 else 18
		if number < 1 or number > 20:
			return {}
		var hit := func(mult: int) -> bool:
			return turn.any(func(h): return h.number == number and h.mult == mult)
		return _bed(number, "treble" if not hit.call(3) else "single" if not hit.call(1) else "double")
	if route == "fish" and s.score > 170 and turn.size() == 2 \
			and turn.all(func(h): return h.number == 20 or h.number == 19):
		return _bed(25, "bull")
	if route == "scenic" and s.score > 66:
		return _bed(18, "treble")
	if route == "bull" and s.score > 100:
		return _bed(25, "bull")
	if route == "cellar" and s.score > 100 and s.heat < 3.0 and turn.is_empty():
		return _bed(7, "single")
	if route == "underdog" and s.score > 100:
		return _bed(7, "single")
	return {}


## Would this bed score anything under the house challenge?
static func _counts(s: Dictionary, number: int, ring: String) -> bool:
	if not s.challenge:
		return true
	var hit := Board.make_hit(number, {"single": 1, "double": 2, "treble": 3}[ring], ring)
	return not Challenges.counted(s.challenge, hit, s.visit.map(func(d): return d.hit), s.last_number).is_empty()


## Under a challenge: the biggest treble that counts, or near the end a single
## that leaves a double which will.
func _challenge_bed(s: Dictionary) -> Dictionary:
	var numbers := range(20, 0, -1).filter(func(n): return _counts(s, n, "single"))
	if numbers.is_empty():
		return _bed(25, "outer_bull")
	if s.score > 62:
		return _bed(numbers[0], "single" if s.challenge == "noTrebles" else "treble")
	if s.double_out:
		for n in numbers:
			var rest: int = s.score - n
			if rest > 1 and rest % 2 == 0 and rest <= 40 and not Challenges.bars_number(s.challenge, rest / 2):
				return _bed(n, "single")
	for n in numbers:
		if n <= s.score - (2 if s.double_out else 0):
			return _bed(n, "single")
	return _bed(numbers.back(), "single")


func _aim(s: Dictionary, chase: bool, route: String) -> Dictionary:
	if s.cricket:
		for number in [20, 19, 18, 17, 16, 15, 25]:
			if s.cricket[number]:
				return _bed(number, "bull" if number == 25 else "treble")
	var finish := Checkout.suggest(s, 2)  # two darts ahead keeps it quick
	if finish:
		return finish[0]
	# Chase the spot when it pays more than a good treble would.
	if s.flash:
		var lit: Dictionary = s.flash.duplicate()
		lit.value = lit.number * lit.mult
		lit.label = ""
		var got := Rules.score_hit(s, lit, {"explain": false})
		if got.flashed and not got.chalked and got.points >= 50 and s.score - got.points > 1:
			return s.flash
	# A gold-hunter spends the first third of a game on the orders.
	if chase and s.darts_left > s.budget * 2.0 / 3.0:
		var wanted := _order_bed(s)
		if wanted:
			return wanted
	var special := _route_bed(s, route) if route else {}
	if special:
		return special
	if s.challenge:
		return _challenge_bed(s)
	if s.score > 62:
		return _bed(20, "treble")
	return _bed(clampi(s.score - 32, 1, 20), "single")


## The prize board between games: pay for three darts while the gold lasts,
## each thrown at the prize `want` rates highest for its chance of a hit, with
## the usual spread. Changes `owned` and `prizes`; returns the gold left and
## the ids won.
func visit_stall(prizes: Array, owned: Dictionary, gold: int, build: Dictionary, sigma: float,
		want: Callable, refill := true) -> Dictionary:
	var out := {"gold": gold, "won": [], "sets": 0, "refunds": 0}
	while out.gold >= Prizes.PRICE:
		var hand: Dictionary = Upgrades.mods_for(owned, build)
		var spread: float = sigma * (maxf(0.5, hand.sway) + maxf(0.4, hand.scatter)) / 2.0
		var best := _wanted(prizes, owned, spread, want)
		if best < 0:
			break  # nothing worth a dart
		out.gold -= Prizes.PRICE
		out.sets += 1
		for i in Prizes.DARTS:
			best = _wanted(prizes, owned, spread, want)
			var aim := Vector2(prizes[best].x, prizes[best].y) if best >= 0 else Vector2(0, 500)
			var won := Prizes.throw_at(prizes, aim.x + _gauss() * spread, aim.y + _gauss() * spread)
			out.gold += won.gold
			if won.id:
				if Loadout.win(owned, won.id) == "full":
					var old := _weakest(owned, Loadout.slot_of(won.id), want)
					if want.call(won.id) > _held_worth(owned, old, want):
						Loadout.swap(owned, old, won.id)
				out.won.append(won.id)
			else:
				out.refunds += 1
		if refill:
			Prizes.refill(prizes, owned, random)
	return out


func _wanted(prizes: Array, owned: Dictionary, spread: float, want: Callable) -> int:
	var best := -1
	var score := 0.0
	for i in prizes.size():
		var p: Dictionary = prizes[i]
		if not p.id or owned.get(p.id, 0) >= Prizes.upgrade(p.id).max:
			continue
		# The black balloon could hold any rare part: no peeking.
		var could: Array = Prizes.candidates(prizes, owned, p) if p.mystery else [p.id]
		var gain := 0.0
		for id in could:
			var won: float = want.call(id)
			if not Loadout.fits(owned, id):
				won = maxf(0.0, won - _held_worth(owned, _weakest(owned, Loadout.slot_of(id), want), want))
			gain += won / could.size()
		var chance := 1.0 - exp(-pow(Prizes.RADIUS[p.rarity] / spread, 2.0) / 2.0)
		var worth: float = gain * chance
		if worth > score:
			score = worth
			best = i
	return best


## What a fitted part is worth to keep: more for each level it has gained.
func _held_worth(owned: Dictionary, id: String, want: Callable) -> float:
	return want.call(id) * (1.0 + 0.5 * (owned[id] - 1))


func _weakest(owned: Dictionary, slot: String, want: Callable) -> String:
	var held := Loadout.fitted(owned, slot)
	var best: String = held[0]
	for id in held:
		if _held_worth(owned, id, want) < _held_worth(owned, best, want):
			best = id
	return best


## What an informed player thinks each part and drink is worth: roughly the win
## points measured by tools/report.gd. Anything not listed counts for 0.5.
const INFORMED := {"heat": 19.3, "hatTrick": 11.9, "spot": 10.1, "chalk": 9.2, "spareDarts": 9.1,
	"onARoll": 6.8, "magnet": 6.3, "streaks": 5.1, "headStart": 4.3, "wideTreble": 4.0, "lastOrders": 3.9,
	"heavyPurse": 3.8, "brassTreble": 3.0, "heavyBarrel": 2.8, "steady": 2.5, "hotHand": 2.3, "bigBoard": 2.3,
	"wideDouble": 1.7, "masterKey": 1.7, "neighbourly": 1.4, "scenic": 1.4}
## The same for dart parts, best first.
const INFORMED_PARTS := ["harpoon", "lodestone", "bottle", "gull", "swallow", "tungsten", "anchor",
	"captain", "kraken", "needle", "albatross", "silver", "raven", "knurled", "chisel"]
const INFORMED_DRINKS := ["rum", "stout", "scrumpy", "ale"]  # best first


## A whole run: random game types, earn gold, go to the bar and the prize board
## between games, until one is lost. Strategies: "never shops", "buys anything"
## (random taste and drinks), "informed", "no drinks" (informed, stall only).
func play_run(strategy: String, sigma: float) -> Dictionary:
	var state := {"owned": {}, "build": {}, "gold": 0, "prizes": Prizes.new_board({}, random)}
	var taste := {}
	for u in Upgrades.UPGRADES:
		var known: float = INFORMED.get(u.id, 0.5)
		taste[u.id] = 0.5 + random() / 2.0 if strategy == "buys anything" else known
	var want := func(id): return taste[id]
	var modes := Config.roll_modes(random)
	var house := Heat.roll_house_bonus(random)
	var challenges := Challenges.roll(modes, random)
	var out := {"reached": 0, "won": {}, "drinks": {}, "sets": 0, "refunds": 0, "gold_after_first": -1,
		"parts_first_visit": 0, "parts_bought": 0, "owned": {}}
	var drunk := 0
	for stage in Config.STAGES.size():
		var drink := ""
		if stage and strategy != "never shops":
			var first: bool = stage == 1
			if first:
				out.gold_after_first = state.gold
			# One part for an empty slot each time, before the prize board.
			if strategy != "no parts":
				# What the wall shows, three to a row; the simulator never rerolls.
				var shown := []
				for slot in Upgrades.PART_SLOTS:
					shown.append_array(Upgrades.roll_parts(slot, [], [], random))
				var wanted: Array = INFORMED_PARTS.filter(func(id): return id in shown)
				if strategy == "buys anything":
					wanted = [shown[int(random() * shown.size())]]
				for id in wanted:
					var part: Dictionary = Upgrades.PARTS[id]
					if not state.build.has(part.slot) and state.gold >= part.price:
						state.gold -= part.price
						state.build[part.slot] = id
						out.parts_bought += 1
						break
			var visit := visit_stall(state.prizes, state.owned, state.gold, state.build, sigma, want)
			state.gold = visit.gold
			out.sets += visit.sets
			out.refunds += visit.refunds
			if first:
				out.parts_first_visit = visit.won.size()
			for id in visit.won:
				out.won[id] = out.won.get(id, 0) + 1
			# The bar gets what the stall leaves.
			if strategy != "no drinks":
				var menu: Array = INFORMED_DRINKS
				if strategy == "buys anything":
					menu = [Drinks.DRINKS.keys()[int(random() * Drinks.DRINKS.size())]]
				for id in menu:
					if state.gold >= Drinks.DRINKS[id].price:
						state.gold -= Drinks.DRINKS[id].price
						drink = id
						out.drinks[id] = out.drinks.get(id, 0) + 1
						break
		var r := play_game(stage, {"mode": modes[stage], "owned": state.owned, "purse": state.gold,
			"house": house, "sigma": sigma, "drink": drink, "build": state.build,
			"challenge": challenges[stage], "drunk": drunk})
		drunk = Drinks.drunk(drunk, drink)
		state.gold += r.gold
		if not r.won:
			break
		out.reached = stage + 1
	out.owned = state.owned
	return out


## Options: mode, owned, build, purse, sigma, house, classic, chase, route, drink.
func play_game(index: int, options: Dictionary) -> Dictionary:
	var house: int = options.house if options.has("house") else Heat.roll_house_bonus(random)
	var s := Rules.new_stage(index, options.get("owned", {}), {
		"mode": options.get("mode", "501"), "build": options.get("build", {}),
		"purse": options.get("purse", 0), "house": house,
		"classic": options.get("classic", false), "rng": random, "drink": options.get("drink", ""),
		"challenge": options.get("challenge", ""), "drunk": options.get("drunk", 0),
	})
	var sigma: float = options.sigma
	var chase: bool = options.get("chase", false)
	var route: String = options.get("route", "")
	var g := Board.geometry(s.mods)
	var out := {
		"won": false, "gold": 0, "order_gold": 0, "award_gold": 0, "clear_gold": 0, "darts": 0,
		"combos": 0, "hat_tricks": 0, "best": 0, "events": {}, "orders": {}, "flashes": 0,
		"flash_chances": 0, "chalked": 0, "max_heat": 1.0, "max_streak": 0,
	}
	while s.status == "playing":
		var hand := Rules.hand_mods(s)
		# Half the error comes from wobble, half from random spread.
		var spread: float = sigma * (maxf(0.5, hand.sway) + maxf(0.4, hand.scatter)) / 2.0
		if s.flash:
			out.flash_chances += 1
		var t := _aim(s, chase, route)
		var p := Board.target_point(t.number, t.ring, g)
		var x := p.x + _gauss() * spread
		var y := p.y + _gauss() * spread
		var r := Rules.throw_dart(s, Board.score_at(x, y, g))
		out.darts += 1
		out.gold += r.gold
		if r.sources.size() > 1:
			out.combos += 1
		if r.hat_trick:
			out.hat_tricks += 1
		if r.flashed:
			out.flashes += 1
		if r.chalked:
			out.chalked += 1
		if r.event:
			out.events[r.event] = out.events.get(r.event, 0) + 1
		for o in r.orders:
			out.orders[o.id] = out.orders.get(o.id, 0) + 1
			out.order_gold += o.gold
		for a in r.awards:
			out.award_gold += a.gold
		out.max_heat = maxf(out.max_heat, s.heat)
		out.max_streak = maxi(out.max_streak, s.streak.count)
		if not r.bust:
			out.best = maxi(out.best, r.points)
		out.gold += r.clear_gold
		out.clear_gold += r.clear_gold
		if r.visit_over and s.status == "playing":
			Rules.end_visit(s)
	out.won = s.status == "won"
	return out
