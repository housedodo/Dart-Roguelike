## Drinks from the bar: bought between games, one at a time, lasting one game.
extends RefCounted

const DRINKS := {
	"ale": {"name": "Harbour Ale", "price": 8, "colour": "c8862a",
		"text": "Wobble 20% less, random spread 10% more."},
	"rum": {"name": "Spiced Rum", "price": 12, "colour": "8a2f1a", "text": "Brings Heat for the game, starting at x1.5."},
	"coffee": {"name": "Black Coffee", "price": 10, "colour": "2a160c", "text": "Full focus lasts 2 seconds longer."},
	"stout": {"name": "Dockside Stout", "price": 12, "colour": "3a2216", "text": "Brings Heat for the game, and it never cools between turns."},
	"scrumpy": {"name": "Scrumpy", "price": 12, "colour": "d8b23a",
		"text": "A spot lights for the second and third dart of a turn."},
	"port": {"name": "Landlord’s Port", "price": 10, "colour": "6a1030", "text": "Gold orders pay double."},
}

const HEAD_START_HEAT := 1.5  # Spiced Rum


## Change the hand for a drink; the rest of each effect is in the rules.
static func apply(mods: Dictionary, id: String) -> void:
	match id:
		"rum", "stout":
			mods.heat = true
		"scrumpy":
			mods.spot = true
		"ale":
			mods.sway -= 0.2
			mods.scatter += 0.1
		"coffee":
			mods.hold_time += 2.0
