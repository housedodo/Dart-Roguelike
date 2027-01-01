## Upgrades and dart powers. Numbers in `mods` ADD to the base value; booleans
## switch on. Mirrors src/game/upgrades.js and src/game/dartEffects.js.
extends RefCounted

const Config := preload("res://game/config.gd")

const UPGRADES := [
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
		"text": "+3 darts every stage.", "mods": {"extra_darts": 3}},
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
]

## Only the dart in your hand counts. Listed in dart wall order.
const DARTS := {
	"house": {"name": "House Dart", "price": 0, "power": "None",
		"text": "An honest dart. No tricks.", "mods": {}},
	"corsair": {"name": "Corsair", "price": 25, "power": "Plunder",
		"text": "Trebles and doubles pay +2 gold.", "mods": {"plunder": 2}},
	"gull": {"name": "Gull Feather", "price": 40, "power": "Tailwind",
		"text": "Each dart of a turn wobbles 15% less than the one before.", "mods": {"tailwind": 0.15}},
	"harpoon": {"name": "Harpoon", "price": 50, "power": "Reel In",
		"text": "Darts within 3mm of the double ring are pulled in.", "mods": {"double_magnet": 3.0}},
	"bottle": {"name": "Bottle Glass", "price": 45, "power": "Glass Cannon",
		"text": "Every dart scores +15%, but spreads 15% more.", "mods": {"all_bonus": 0.15, "scatter": 0.15}},
	"kraken": {"name": "Kraken", "price": 60, "power": "Tentacles",
		"text": "Next-door numbers count as the same number, and score +5.", "mods": {"tentacles": true}},
	"captain": {"name": "Captain’s Gold", "price": 70, "power": "Royal Seal",
		"text": "Trebles +10%. The bonus limit rises from x1.5 to x1.75.", "mods": {"royal": 0.1, "cap": 0.25}},
}


static func mods_for(owned: Dictionary = {}, dart: String = "house") -> Dictionary:
	var mods := {
		"board_size": 0.0, "treble_width": 0.0, "double_width": 0.0, "bull_size": 0.0, "magnet": 0.0,
		"sway": 1.0, "scatter": 1.0, "hold_time": 0.0,
		"treble_bonus": 0, "third_dart": 0.0, "streak": 0.0, "head_start": 0,
		"extra_darts": 0, "mercy": 0, "master_out": false, "gold_bonus": 0.0,
		"hot": 0.0, "neighbour": 0.0, "hat_trick": 0, "purse": false,
		"plunder": 0, "tailwind": 0.0, "double_magnet": 0.0, "all_bonus": 0.0, "tentacles": false,
		"royal": 0.0, "cap": Config.BONUS_CAP,
	}
	for upgrade in UPGRADES:
		for i in owned.get(upgrade.id, 0):
			_apply(mods, upgrade.mods)
	_apply(mods, DARTS[dart].mods)
	return mods


static func _apply(mods: Dictionary, changes: Dictionary) -> void:
	for key in changes:
		if changes[key] is bool:
			mods[key] = changes[key]
		else:
			mods[key] += changes[key]


## Draw `count` distinct upgrades that are not maxed out. `random` returns
## 0 up to 1, so the balance simulator can seed it.
static func roll_shop(owned: Dictionary, count: int = 3, random := Callable()) -> Array:
	var pool := UPGRADES.filter(func(u): return owned.get(u.id, 0) < u.max)
	var offers := []
	while offers.size() < count and pool:
		var roll: float = random.call() if random.is_valid() else randf()
		offers.append(pool.pop_at(mini(int(roll * pool.size()), pool.size() - 1)))
	return offers
