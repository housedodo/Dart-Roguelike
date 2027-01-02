## Upgrades as parts of a dart: one tip, barrel, shaft and flight, and up to
## three charms. `owned` maps a fitted upgrade's id to its level.
extends RefCounted

const Upgrades := preload("res://game/upgrades.gd")

const SLOTS := {
	"rule": ["heat", "streaks", "spot", "chalk"],  # not parts of the dart: all four fit
	"tip": ["bigBoard", "wideTreble", "wideDouble", "fatBull", "magnet"],
	"barrel": ["steady", "heavyBarrel", "ironElbow"],
	"shaft": ["brassTreble", "lastOrders", "onARoll", "hotHand", "neighbourly"],
	"flight": ["hatTrick", "shortcut", "silk", "bounty", "wideNet", "trophy", "liveBait", "scenic", "cellar", "underdog"],
	"charm": ["spareDarts", "softLanding", "masterKey", "coinPurse", "heavyPurse", "headStart"],
}
const ROOM := {"rule": 4, "tip": 1, "barrel": 1, "shaft": 1, "flight": 1, "charm": 3}
## What each slot is called on screen.
## (The dart's own tip, barrel and flight are bought parts, so the bonus slots
## are named after what they do.)
const NAMES := {"rule": "Rule", "tip": "Board", "barrel": "Hand", "shaft": "Scoring", "flight": "Trick", "charm": "Charm"}


static func slot_of(id: String) -> String:
	for slot in SLOTS:
		if id in SLOTS[slot]:
			return slot
	return ""


## The ids fitted in a slot, oldest first.
static func fitted(owned: Dictionary, slot: String) -> Array:
	return owned.keys().filter(func(id): return owned[id] > 0 and slot_of(id) == slot)


## Can this part go in without taking another out?
static func fits(owned: Dictionary, id: String) -> bool:
	var slot := slot_of(id)
	return owned.get(id, 0) > 0 or fitted(owned, slot).size() < ROOM[slot]


## Take a won part: "fitted" into a free slot, "levelled" up, "maxed" (nothing
## happens) or "full", which leaves `owned` alone until the player chooses.
static func win(owned: Dictionary, id: String) -> String:
	var level: int = owned.get(id, 0)
	if level > 0:
		for u in Upgrades.UPGRADES:
			if u.id == id and level >= u.max:
				return "maxed"
		owned[id] = level + 1
		return "levelled"
	if not fits(owned, id):
		return "full"
	owned[id] = 1
	return "fitted"


## Fit `id` in place of `old`, which is thrown away with its levels.
static func swap(owned: Dictionary, old: String, id: String) -> void:
	assert(slot_of(old) == slot_of(id), "parts of different kinds")
	owned.erase(old)
	owned[id] = 1
