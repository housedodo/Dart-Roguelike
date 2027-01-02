## Drinks from the bar: bought between games, one at a time, lasting one game.
extends RefCounted

const DRINKS := {
	"ale": {"name": "Harbour Ale", "price": 8, "colour": "c8862a",
		"text": "Steadier hand, but darts scatter a little more."},
	"rum": {"name": "Spiced Rum", "price": 12, "colour": "8a2f1a", "text": "Heat: trebles, doubles and bulls multiply your score. Starts at x1.5."},
	"coffee": {"name": "Black Coffee", "price": 10, "colour": "2a160c", "text": "Full focus lasts 2 seconds longer. Sobers you up."},
	"stout": {"name": "Dockside Stout", "price": 12, "colour": "3a2216", "text": "Heat that never cools down between turns."},
	"scrumpy": {"name": "Scrumpy", "price": 12, "colour": "d8b23a",
		"text": "A lit bed scores x4, on your 2nd and 3rd dart."},
	"port": {"name": "Landlord’s Port", "price": 10, "colour": "6a1030", "text": "Gold orders pay double."},
}

const HEAD_START_HEAT := 1.5  # Spiced Rum

## Drinking round after round goes to your head. One drink does no harm; from
## the second on you see double and the hand gets unsteady.
const MOST := 4
const STATES := {2: "Tipsy", 3: "Drunk", 4: "Plastered"}
const SWAY := 0.2      # more wobble for each step past the first drink
const SCATTER := 0.12  # and more spread


## How drunk you are in a game: `before` is how drunk the last one left you and
## `id` what is in the glass now. A game without a drink sobers you one step,
## coffee two.
static func drunk(before: int, id: String) -> int:
	var step := -2 if id == "coffee" else -1 if id == "" else 1
	return clampi(before + step, 0, MOST)


## How hard it hits: nothing for the first drink, then 1 to 3.
static func haze(level: int) -> int:
	return maxi(level - 1, 0)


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
