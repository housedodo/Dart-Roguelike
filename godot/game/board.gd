## Dartboard geometry and hit detection. Millimetres, origin at the bull,
## +y is up (flip it when drawing on screen). Mirrors src/game/board.js.
extends RefCounted

const SECTORS := [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]

const BASE_BULL := 6.35
const BASE_OUTER_BULL := 15.9
const BASE_TREBLE_MID := 103.0
const BASE_DOUBLE_MID := 166.0
const BASE_BAND := 8.0


static func geometry(mods: Dictionary = {}) -> Dictionary:
	var size: float = 1.0 + mods.get("board_size", 0.0)
	var treble: float = BASE_BAND * (1.0 + mods.get("treble_width", 0.0))
	var double_band: float = BASE_BAND * (1.0 + mods.get("double_width", 0.0))
	var bull: float = 1.0 + mods.get("bull_size", 0.0)
	return {
		"bull": BASE_BULL * bull * size,
		"outer_bull": BASE_OUTER_BULL * bull * size,
		"treble_in": (BASE_TREBLE_MID - treble / 2.0) * size,
		"treble_out": (BASE_TREBLE_MID + treble / 2.0) * size,
		# Doubles grow inwards so the outer wire stays put.
		"double_in": (BASE_DOUBLE_MID + BASE_BAND / 2.0 - double_band) * size,
		"double_out": (BASE_DOUBLE_MID + BASE_BAND / 2.0) * size,
		"magnet": float(mods.get("magnet", 0.0)) * size,
		"double_magnet": float(mods.get("double_magnet", 0.0)) * size,
	}


static func make_hit(number: int, mult: int, ring: String) -> Dictionary:
	var label := str(number)
	match ring:
		"miss": label = "Miss"
		"bull": label = "Bull"
		"outer_bull": label = "25"
		"treble": label = "T%d" % number
		"double": label = "D%d" % number
	return {"number": number, "mult": mult, "ring": ring, "value": number * mult, "label": label}


static func score_at(x: float, y: float, g: Dictionary) -> Dictionary:
	var r := sqrt(x * x + y * y)
	if r <= g.bull:
		return make_hit(25, 2, "bull")
	if r <= g.outer_bull:
		return make_hit(25, 1, "outer_bull")
	if r > g.double_out + g.double_magnet:
		return make_hit(0, 0, "miss")
	# Angle measured clockwise from 12 o'clock; each sector is 18 degrees.
	var deg := fposmod(rad_to_deg(atan2(x, y)), 360.0)
	var number: int = SECTORS[int(floor((deg + 9.0) / 18.0)) % 20]
	if r >= g.treble_in - g.magnet and r <= g.treble_out + g.magnet:
		return make_hit(number, 3, "treble")
	if r >= g.double_in - g.double_magnet:
		return make_hit(number, 2, "double")
	return make_hit(number, 1, "single")


## Where a dart comes to rest: one pulled into a treble or double by a magnet
## slides there, so that it is seen in the bed it is scored in.
static func settle(at: Vector2, g: Dictionary) -> Vector2:
	var hit := score_at(at.x, at.y, g)
	if hit.ring != "treble" and hit.ring != "double":
		return at
	var inner: float = g.treble_in if hit.ring == "treble" else g.double_in
	var outer: float = g.treble_out if hit.ring == "treble" else g.double_out
	var r := at.length()
	if r >= inner and r <= outer:
		return at
	return at * (clampf(r, inner + 0.8, outer - 0.8) / r)


## Centre of a named bed.
static func target_point(number: int, ring: String, g: Dictionary) -> Vector2:
	if ring == "bull":
		return Vector2.ZERO
	if ring == "outer_bull":
		return Vector2(0.0, (g.bull + g.outer_bull) / 2.0)
	var angle := SECTORS.find(number) * PI / 10.0
	var r: float = (g.treble_out + g.double_in) / 2.0
	if ring == "treble":
		r = (g.treble_in + g.treble_out) / 2.0
	elif ring == "double":
		r = (g.double_in + g.double_out) / 2.0
	return Vector2(sin(angle) * r, cos(angle) * r)
