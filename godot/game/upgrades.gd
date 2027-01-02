## Upgrades and dart parts. Numbers in `mods` ADD to the base value; booleans
## switch on. Mirrors src/game/upgrades.js and src/game/dartEffects.js.
extends RefCounted

const Config := preload("res://game/config.gd")

## The pub's own rules. A new run plays plain darts: each of these is won at
## the prize board, and the rolls of a test can take all four at once.
const RULES := {"heat": 1, "streaks": 1, "spot": 1, "chalk": 1}

## An upgrade with `needs` is only offered once that one is owned.
const UPGRADES := [
	# Rules
	{"id": "heat", "name": "Fire in the Belly", "cost": 14, "max": 1, "kind": "Rules",
		"text": "Trebles, doubles and bulls build Heat, which multiplies your score. A miss puts it out.",
		"mods": {"heat": true}},
	{"id": "streaks", "name": "Hot Streak", "cost": 12, "max": 1, "kind": "Rules",
		"text": "Every three hits on one number add +5 to each dart of the run.", "mods": {"streaks": true}},
	{"id": "spot", "name": "Lucky Spot", "cost": 14, "max": 1, "kind": "Rules",
		"text": "One bed lights up for the third dart of a turn and scores x4.", "mods": {"spot": true}},
	{"id": "chalk", "name": "Landlord’s Chalk", "cost": 12, "max": 1, "kind": "Rules",
		"text": "Every dart scores a few points extra, chalked up for the night.", "mods": {"chalk": true}},
	# Board
	{"id": "bigBoard", "name": "Bigger Board", "cost": 22, "max": 3, "kind": "Board",
		"text": "Whole board is 6% larger.", "mods": {"board_size": 0.06}},
	{"id": "wideTreble", "name": "Wide Trebles", "cost": 18, "max": 3, "kind": "Board",
		"text": "Treble ring is 25% thicker.", "mods": {"treble_width": 0.25}},
	{"id": "wideDouble", "name": "Wide Doubles", "cost": 14, "max": 3, "kind": "Board",
		"text": "Double ring is 35% thicker.", "mods": {"double_width": 0.35}},
	{"id": "fatBull", "name": "Fat Bull", "cost": 12, "max": 3, "kind": "Board",
		"text": "Bullseye and 25 are 30% larger.", "mods": {"bull_size": 0.3}},
	{"id": "magnet", "name": "Magnet Wire", "cost": 20, "max": 2, "kind": "Board",
		"text": "Darts within 1.5mm of a treble slide in.", "mods": {"magnet": 1.5}},
	# Hand
	{"id": "steady", "name": "Steady Hand", "cost": 16, "max": 3, "kind": "Hand",
		"text": "Wobble reduced by 12%.", "mods": {"sway": -0.12}},
	{"id": "heavyBarrel", "name": "Tungsten Barrel", "cost": 18, "max": 3, "kind": "Hand",
		"text": "Random spread reduced by 13%.", "mods": {"scatter": -0.13}},
	{"id": "ironElbow", "name": "Iron Elbow", "cost": 10, "max": 2, "kind": "Hand",
		"text": "Stay focused 0.8s longer.", "mods": {"hold_time": 0.8}},
	# Score
	{"id": "brassTreble", "name": "Brass Trebles", "cost": 16, "max": 3, "kind": "Score",
		"text": "Every treble scores +4.", "mods": {"treble_bonus": 4}},
	{"id": "lastOrders", "name": "Last Orders", "cost": 18, "max": 2, "kind": "Score",
		"text": "Third dart of a visit scores +20%.", "mods": {"third_dart": 0.2}},
	{"id": "onARoll", "name": "On a Roll", "cost": 16, "max": 2, "kind": "Score",
		"text": "Same number twice running: +15%.", "mods": {"streak": 0.15}},
	{"id": "headStart", "name": "Head Start", "cost": 20, "max": 2, "kind": "Score",
		"text": "Each stage starts 30 points lower.", "mods": {"head_start": 30}},
	# Safety and economy
	{"id": "spareDarts", "name": "Spare Flights", "cost": 24, "max": 2, "kind": "Rules",
		"text": "+2 darts every stage.", "mods": {"extra_darts": 2}},
	{"id": "softLanding", "name": "Barkeep’s Mercy", "cost": 14, "max": 1, "kind": "Rules",
		"text": "First bust each stage costs no darts.", "mods": {"mercy": 1}},
	{"id": "masterKey", "name": "Master Key", "cost": 20, "max": 1, "kind": "Rules",
		"text": "Trebles can also finish a double-out.", "mods": {"master_out": true}},
	{"id": "coinPurse", "name": "Coin Purse", "cost": 12, "max": 2, "kind": "Gold",
		"text": "+25% gold from hits.", "mods": {"gold_bonus": 0.25}},
	# Combo makers
	{"id": "hotHand", "name": "Hot Hand", "cost": 16, "max": 2, "kind": "Combo",
		"text": "+12% for each treble, double or bull in a row before this dart (up to 3).",
		"mods": {"hot": 0.12}},
	{"id": "neighbourly", "name": "Good Neighbours", "cost": 14, "max": 2, "kind": "Combo",
		"text": "Hit next door to your last number: +15%.", "mods": {"neighbour": 0.15}},
	{"id": "hatTrick", "name": "Hat Trick", "cost": 26, "max": 1, "kind": "Combo",
		"text": "Three darts in one number: win a dart back. Three times a game.",
		"mods": {"hat_trick": 1}},
	{"id": "heavyPurse", "name": "Heavy Purse", "cost": 16, "max": 1, "kind": "Combo",
		"text": "+1% score for every 4 gold you hold (up to +20%).", "mods": {"purse": true}},
	# Routes: rewards for playing something other than treble 20.
	{"id": "shortcut", "needs": "heat", "name": "Shanghai Shortcut", "cost": 14, "max": 1, "kind": "Route",
		"text": "Three darts in one number with a double among them, plus a single or treble, is a Shanghai.",
		"mods": {"shortcut": true}},
	{"id": "silk", "name": "Silk Road", "cost": 16, "max": 2, "kind": "Route",
		"text": "Any number but 20: a new bed of the number you just hit scores +15 and adds 0.3 Heat.",
		"mods": {"silk": 1}},
	{"id": "bounty", "name": "Shanghai Bounty", "cost": 12, "max": 1, "kind": "Route",
		"text": "A Shanghai wins 3 darts back and 20 gold.", "mods": {"bounty": true}},
	{"id": "wideNet", "needs": "heat", "name": "Wide Net", "cost": 14, "max": 1, "kind": "Route",
		"text": "A Big Fish only needs two darts in 20 or 19 (any bed) and a 25 or bull.",
		"mods": {"wide_net": true}},
	{"id": "trophy", "name": "Trophy Catch", "cost": 12, "max": 1, "kind": "Route",
		"text": "A Big Fish wins 3 darts back and 20 gold.", "mods": {"trophy": true}},
	{"id": "liveBait", "name": "Live Bait", "cost": 16, "max": 1, "kind": "Route",
		"text": "Bull and 25 score +5 and pay 1 gold. The bull adds 0.1 more Heat.", "mods": {"bait": 1}},
	{"id": "scenic", "name": "Scenic Route", "cost": 18, "max": 2, "kind": "Route",
		"text": "Trebles on 1 to 18 score +12.", "mods": {"scenic": 12}},
	{"id": "cellar", "needs": "heat", "name": "Cellar Rat", "cost": 14, "max": 1, "kind": "Route",
		"text": "Singles on 2, 3, 4, 6 and 7 add 0.2 Heat.", "mods": {"cellar": 0.2}},
	{"id": "underdog", "needs": "streaks", "name": "Underdog", "cost": 16, "max": 1, "kind": "Route",
		"text": "Streaks on 1 to 10 pay +25 more per set of three, and survive one stray dart.",
		"mods": {"underdog": 25}},
]

## The dart is built from a tip, a barrel and a flight, bought at the dart wall
## and kept for the run. Only the three in your hand count. Listed row by row.
const PART_SLOTS := ["tip", "barrel", "flight"]
const PARTS := {
	"plainTip": {"slot": "tip", "name": "Plain Point", "price": 0, "text": "An honest point.", "mods": {}},
	"harpoon": {"slot": "tip", "name": "Harpoon Barb", "price": 35,
		"text": "Darts within 3mm of the double ring are pulled in.", "mods": {"double_magnet": 3.0}},
	"corsair": {"slot": "tip", "name": "Corsair Hook", "price": 15,
		"text": "Trebles and doubles pay +2 gold.", "mods": {"plunder": 2}},
	"plainBarrel": {"slot": "barrel", "name": "Brass Barrel", "price": 0, "text": "Plain brass.", "mods": {}},
	"bottle": {"slot": "barrel", "name": "Bottle Glass", "price": 25,
		"text": "Every dart scores +15%, but spreads 15% more.", "mods": {"all_bonus": 0.15, "scatter": 0.15}},
	"captain": {"slot": "barrel", "name": "Captain’s Gold", "price": 35,
		"text": "Trebles +10%. The bonus limit rises from x1.5 to x1.75.", "mods": {"royal": 0.1, "cap": 0.25}},
	"plainFlight": {"slot": "flight", "name": "Red Flight", "price": 0, "text": "It flies straight enough.", "mods": {}},
	"gull": {"slot": "flight", "name": "Gull Feather", "price": 20,
		"text": "Each dart of a turn wobbles 15% less than the one before.", "mods": {"tailwind": 0.15}},
	"kraken": {"slot": "flight", "name": "Kraken", "price": 30,
		"text": "Next-door numbers count as the same number, and score +5.", "mods": {"tentacles": true}},
}
## What the house lends you, slot by slot.
const PLAIN := {"tip": "plainTip", "barrel": "plainBarrel", "flight": "plainFlight"}


## `build` maps a slot to the bought part in it; a missing slot is plain.
static func mods_for(owned: Dictionary = {}, build: Dictionary = {}) -> Dictionary:
	var mods := {
		"board_size": 0.0, "treble_width": 0.0, "double_width": 0.0, "bull_size": 0.0, "magnet": 0.0,
		"sway": 1.0, "scatter": 1.0, "hold_time": 0.0,
		"treble_bonus": 0, "third_dart": 0.0, "streak": 0.0, "head_start": 0,
		"extra_darts": 0, "mercy": 0, "master_out": false, "gold_bonus": 0.0,
		"hot": 0.0, "neighbour": 0.0, "hat_trick": 0, "purse": false,
		"plunder": 0, "tailwind": 0.0, "double_magnet": 0.0, "all_bonus": 0.0, "tentacles": false,
		"royal": 0.0,
		"shortcut": false, "silk": 0, "bounty": false, "wide_net": false, "trophy": false,
		"bait": 0, "scenic": 0, "cellar": 0.0, "underdog": 0,
		"cap": Config.BONUS_CAP,
		"heat": false, "streaks": false, "spot": false, "chalk": false,
	}
	for upgrade in UPGRADES:
		for i in owned.get(upgrade.id, 0):
			_apply(mods, upgrade.mods)
	for id in build.values():
		_apply(mods, PARTS[id].mods)
	return mods


static func _apply(mods: Dictionary, changes: Dictionary) -> void:
	for key in changes:
		if changes[key] is bool:
			mods[key] = changes[key]
		else:
			mods[key] += changes[key]
