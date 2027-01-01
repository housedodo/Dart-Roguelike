## The working behind a dart, as a list of pieces shown one after another:
## (bed + flat bonuses) x percentages x Heat x Flash = total.
## Mirrors src/ui/sum.js.
extends RefCounted


static func _times(n: float) -> String:
	return "×" + ("%.2f" % n).rstrip("0").rstrip(".")


static func _piece(text: String, kind: String, label: String = "") -> Dictionary:
	return {"text": text, "kind": kind, "label": label}


static func parts_of(result: Dictionary) -> Array:
	var hit: Dictionary = result.hit
	var points: int = result.points
	if result.bust:
		return [_piece(hit.label, "bed"), _piece("Bust", "bad")]
	if hit.value == 0:
		return [_piece("Miss", "bad")]
	var out := [_piece(hit.label, "bed")]

	var cricket: Dictionary = result.cricket
	if cricket:
		if points == 0:
			return out + [_piece("No mark", "bad")]
		if cricket.heat:
			out.append(_piece("+1", "flat", "Heat"))
		if cricket.flash > 1:
			out.append(_piece(_times(cricket.flash), "mult", "Flash"))
		return out + [_piece("= %d %s" % [points, "marks" if points > 1 else "mark"], "total")]
	if result.chalked:
		return out + [_piece("Too hot, counted plain", "bad"), _piece("= %d" % points, "total")]

	var parts: Dictionary = result.parts
	out[0] = _piece(str(hit.value), "bed", "Single" if hit.ring == "single" else hit.label)
	for flat in parts.flats:
		out.append(_piece("+%d" % flat[1], "flat", flat[0]))
	if parts.bonus > 1.0:
		out.append(_piece(_times(parts.bonus), "bonus", ", ".join(parts.names)))
	if parts.heat > 1.0:
		out.append(_piece(_times(parts.heat), "mult", "Heat"))
	if parts.flash > 1:
		out.append(_piece(_times(parts.flash), "mult", "Flash"))
	out.append(_piece("= %d" % points, "total"))
	return out
