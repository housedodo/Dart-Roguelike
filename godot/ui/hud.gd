## All the 2D interface: score box, chips, callouts, prompts and the menus.
## Mirrors src/ui/hud.js with the colours of styles/tavern.css.
extends Control

const Flourish := preload("res://ui/flourish.gd")
const Lettering := preload("res://ui/lettering.gd")
const Guide := preload("res://ui/guide.gd")
const Upgrades := preload("res://game/upgrades.gd")
const Loadout := preload("res://game/loadout.gd")
const Drinks := preload("res://game/drinks.gd")
const Prizes := preload("res://game/prizes.gd")

signal pay_pressed
signal swap_pressed(index: int)
signal drink_pressed(index: int)
signal dart_pressed(index: int)
signal reroll_pressed(row: int)
signal cycle_pressed(row: int)
signal leave_pressed
signal guide_pressed          # open the guide, or skip the rest of it
signal mute_pressed
signal restart_pressed

const VOID := Color("0d0a07")
const WOOD_DARK := Color("2b1a10")
const WOOD_MID := Color("4a2d1b")
const WOOD_LIGHT := Color("7c4d2b")
const FELT_BLUE := Color("1d3c78")
const FELT_GREEN := Color("166b47")
const PARCHMENT := Color("5e4b56")
const BRASS_DEEP := Color("3b2b12")
const BRASS := Color("7a5a22")
const BRASS_BRIGHT := Color("c79a3b")
const GOLD := Color("f2c14e")
const TEXT := Color("f5e6c8")
const MUTED := Color("b89f78")
const DANGER := Color("ff5c4d")
const WIN := Color("6fdc7a")
const RED_INK := Color("a8261b")

var dart_images := {}  # id -> Texture2D

var _scorebox: PanelContainer
var _stage: Label
var _score: Label
var _darts: Label
var flourish: Flourish          # the shows for big finishes, over everything
var _challenge_box: PanelContainer
var _challenge: Label
var _gold: Label
var _perks: VBoxContainer
var _visit: HBoxContainer
var _finish: Label
var _finish_box: PanelContainer
var _win: PanelContainer
var _win_rows: VBoxContainer
var _win_wanted := false
var _mute: Button
var _heat_box: PanelContainer
var _heat_wanted := false
var _heat: Label
var _heat_help: Label
var _heat_bar: ColorRect
var _streak: Label
var _house: Label
var _orders: VBoxContainer
var _sum: HBoxContainer
var _stall: HBoxContainer
var _stall_text: Label
var _pay: Button
var _prize_box: PanelContainer
var _prize_name: Label
var _prize_line: Label
var _prize_note: Label
var _tip: PanelContainer
var _tip_title: Label
var _tip_text: Label
var _prompt: PanelContainer
var _prompt_text: Label
var _callouts: VBoxContainer
var _overlay: ColorRect


## The stretch mode keeps the canvas this size whatever the window is.
const SCREEN := Vector2(1280, 720)


func _ready() -> void:
	size = SCREEN
	mouse_filter = MOUSE_FILTER_IGNORE
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Consolas", "Courier New", "monospace"])
	font.font_weight = 700
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 16

	_scorebox = _boxed(BRASS_DEEP, BRASS)
	_scorebox.position = Vector2(10, 10)
	_scorebox.custom_minimum_size.x = 190
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	_scorebox.add_child(lines)
	_stage = _text("", 13, MUTED)
	_score = _text("", 44, TEXT)
	_darts = _text("", 14, GOLD)
	for label in [_stage, _score, _darts]:
		lines.add_child(label)
	add_child(_scorebox)

	_challenge_box = _boxed(Color("3a1414"), DANGER)
	_challenge_box.position = Vector2(390, 8)
	_challenge_box.custom_minimum_size.x = 500
	_challenge = _text("", 15, TEXT)
	_challenge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_challenge_box.add_child(_challenge)
	_challenge_box.visible = false
	add_child(_challenge_box)
	flourish = Flourish.new()
	flourish.z_index = 5
	add_child(flourish)

	var purse := _boxed(BRASS_DEEP, BRASS)
	_gold = _text("", 18, GOLD)
	purse.add_child(_gold)
	add_child(purse)
	# Grows leftwards from the corner.
	purse.anchor_left = 1.0
	purse.anchor_right = 1.0
	purse.offset_left = -10.0
	purse.offset_right = -10.0
	purse.offset_top = 10.0
	purse.grow_horizontal = GROW_DIRECTION_BEGIN

	_perks = VBoxContainer.new()
	_perks.mouse_filter = MOUSE_FILTER_IGNORE
	_perks.position = Vector2(1070, 60)
	_perks.size.x = 200
	add_child(_perks)

	_visit = HBoxContainer.new()
	_visit.mouse_filter = MOUSE_FILTER_IGNORE
	_visit.alignment = BoxContainer.ALIGNMENT_CENTER
	_visit.position = Vector2(340, 668)
	_visit.size.x = 600
	add_child(_visit)

	var dock := HBoxContainer.new()
	dock.mouse_filter = MOUSE_FILTER_IGNORE
	dock.position = Vector2(10, 676)
	add_child(dock)
	_mute = _button("", func(): mute_pressed.emit())
	dock.add_child(_mute)
	dock.add_child(_button("New run [N]", func(): restart_pressed.emit()))
	dock.add_child(_button("Help [H]", func(): guide_pressed.emit()))

	_finish_box = _boxed(WOOD_DARK, BRASS_DEEP)
	_finish = _text("Hold to aim, release to throw", 13, MUTED)
	_finish_box.add_child(_finish)
	_finish_box.position = Vector2(10, 634)
	add_child(_finish_box)

	_win = _boxed(BRASS_DEEP, GOLD)
	_win.position = Vector2(10, 98)
	_win.custom_minimum_size.x = 250
	_win_rows = VBoxContainer.new()
	_win_rows.mouse_filter = MOUSE_FILTER_IGNORE
	_win_rows.add_theme_constant_override("separation", 2)
	_win.add_child(_win_rows)
	_win.visible = false
	add_child(_win)

	_heat_box = _boxed(BRASS_DEEP, BRASS)
	_heat_box.custom_minimum_size.x = 190
	var warmth := VBoxContainer.new()
	warmth.mouse_filter = MOUSE_FILTER_IGNORE
	_heat_box.add_child(warmth)
	_heat = _text("", 15, TEXT)
	var track := ColorRect.new()
	track.color = VOID
	track.custom_minimum_size.y = 8
	track.mouse_filter = MOUSE_FILTER_IGNORE
	_heat_bar = ColorRect.new()
	_heat_bar.mouse_filter = MOUSE_FILTER_IGNORE
	_heat_bar.size.y = 8
	track.add_child(_heat_bar)
	_streak = _text("", 12, WIN)
	_house = _text("", 12, MUTED)
	_heat_help = _text("Trebles, doubles, bulls raise it.\nA miss puts it out.", 11, MUTED)
	for node in [_heat, track, _heat_help, _streak, _house]:
		warmth.add_child(node)
	add_child(_heat_box)

	# Grows upwards from the bottom right corner.
	_orders = VBoxContainer.new()
	_orders.mouse_filter = MOUSE_FILTER_IGNORE
	_orders.alignment = BoxContainer.ALIGNMENT_END
	_orders.add_theme_constant_override("separation", 8)
	_orders.position = Vector2(1040, 420)
	_orders.size = Vector2(230, 290)
	add_child(_orders)

	_sum = HBoxContainer.new()
	_sum.mouse_filter = MOUSE_FILTER_IGNORE
	_sum.alignment = BoxContainer.ALIGNMENT_CENTER
	_sum.add_theme_constant_override("separation", 6)
	_sum.position = Vector2(0, 612)  # below the shelf, where the charms are
	_sum.size.x = 1280
	add_child(_sum)

	# The prize stall: darts in hand, and a button to pay for more.
	_stall = HBoxContainer.new()
	_stall.mouse_filter = MOUSE_FILTER_IGNORE
	_stall.alignment = BoxContainer.ALIGNMENT_CENTER
	_stall.add_theme_constant_override("separation", 10)
	_stall.position = Vector2(340, 664)
	_stall.size.x = 600
	var count := _boxed(BRASS_DEEP, BRASS)
	_stall_text = _text("", 16, GOLD)
	count.add_child(_stall_text)
	_stall.add_child(count)
	_pay = _button("%d darts · %d gold [B]" % [Prizes.DARTS, Prizes.PRICE], func(): pay_pressed.emit())
	_stall.add_child(_pay)
	add_child(_stall)
	_stall.visible = false

	_prize_box = _boxed(BRASS_DEEP, GOLD)
	var rows := VBoxContainer.new()
	rows.mouse_filter = MOUSE_FILTER_IGNORE
	_prize_box.add_child(rows)
	_prize_name = _text("", 20, GOLD)
	_prize_line = _text("", 14, TEXT)
	_prize_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prize_line.custom_minimum_size.x = 420
	_prize_note = _text("", 12, MUTED)
	for label in [_prize_name, _prize_line, _prize_note]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rows.add_child(label)
	_prize_box.position = Vector2(420, 545)
	_prize_box.visible = false
	add_child(_prize_box)

	_prompt = _boxed(BRASS_DEEP, GOLD)
	_prompt_text = _text("", 18, GOLD)
	_prompt_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_child(_prompt_text)
	_prompt.position = Vector2(470, 570)
	_prompt.custom_minimum_size.x = 340
	_prompt.visible = false
	add_child(_prompt)

	_callouts = VBoxContainer.new()
	_callouts.mouse_filter = MOUSE_FILTER_IGNORE
	_callouts.position = Vector2(0, 94)
	_callouts.size.x = 1280
	add_child(_callouts)

	_overlay = ColorRect.new()
	_overlay.color = Color(VOID, 0.75)
	_overlay.visible = false
	add_child(_overlay)
	_overlay.size = SCREEN

	_tip = _boxed(Color("1d3326"), WIN)
	_tip.position = Vector2(10, 530)
	_tip.custom_minimum_size.x = 290
	var words := VBoxContainer.new()
	words.mouse_filter = MOUSE_FILTER_IGNORE
	_tip.add_child(words)
	_tip_title = _text("", 17, WIN)
	_tip_text = _text("", 14, TEXT)
	words.add_child(_tip_title)
	words.add_child(_tip_text)
	_tip.visible = false
	add_child(_tip)


## The finish panel sits under the Heat box, however tall that has grown.
func _process(_delta: float) -> void:
	_win.position.y = maxf(98.0, _heat_box.position.y + _heat_box.size.y + 10.0) if _heat_box.visible else 98.0


# ---------- The running game ----------

## `data`: stage, score, darts, gold, owned, visit (array of strings), hint,
## heat, streak, house and orders.
func render(data: Dictionary) -> void:
	_stage.text = data.stage
	var rule: Dictionary = data.get("challenge", {})
	_challenge.text = "%s: %s" % [rule.name.to_upper(), rule.text] if rule else ""
	if rule and data.lent:
		_challenge.text += " +%d darts." % data.lent
	_challenge_box.visible = _challenge_box.visible and not rule.is_empty()
	_score.text = data.score
	_score.add_theme_font_size_override("font_size", 30 if data.score.ends_with("marks") else 44)
	_darts.text = data.darts
	_gold.text = "%d gold" % data.gold
	show_finish(data.finish)
	_show_heat(data.heat, data.streak, data.house, data.rules)
	_show_orders(data.orders)

	for child in _perks.get_children():
		_perks.remove_child(child)
		child.queue_free()
	if data.drink:
		var glass := _chip("Drinking: " + Drinks.DRINKS[data.drink].name, true, 14)
		glass.size_flags_horizontal = SIZE_SHRINK_END
		_perks.add_child(glass)
	_show_bonuses(data.owned, data.build)

	for child in _visit.get_children():
		_visit.remove_child(child)
		child.queue_free()
	for i in 3:
		var thrown: bool = i < data.visit.size()
		var chip := _chip(data.visit[i] if thrown else "-", thrown, 16)
		chip.custom_minimum_size.x = 80
		_visit.add_child(chip)


## Only what you have, and where there is still room.
func _show_bonuses(owned: Dictionary, build: Dictionary) -> void:
	var lines := []  # [text, size, colour]
	var room := []
	for slot in Loadout.SLOTS:
		var ids := Loadout.fitted(owned, slot)
		for id in ids:
			for u in Upgrades.UPGRADES:
				if u.id == id:
					var level: int = owned[id]
					lines.append(["%s: %s%s" % [Loadout.NAMES[slot], u.name, " %d" % level if level > 1 else ""], 13, GOLD])
		var free: int = Loadout.ROOM[slot] - ids.size()
		if free > 0 and slot != "rule":
			room.append("%d %s" % [free, Loadout.NAMES[slot]] if free > 1 else Loadout.NAMES[slot])
	var box := _boxed(BRASS_DEEP, BRASS)
	box.size_flags_horizontal = SIZE_SHRINK_END
	var rows := VBoxContainer.new()
	rows.mouse_filter = MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 1)
	box.add_child(rows)
	rows.add_child(_text("BONUSES", 15, TEXT))
	if lines.is_empty():
		lines.append(["None yet. Win them at", 12, MUTED])
		lines.append(["the prize board.", 12, MUTED])
	if room:
		lines.append(["Room for:", 12, MUTED])
		lines.append([", ".join(room.slice(0, 3)), 12, MUTED])
		if room.size() > 3:
			lines.append([", ".join(room.slice(3)), 12, MUTED])
	var bought := Upgrades.PART_SLOTS.filter(func(slot): return build.has(slot))
	if bought:
		lines.append(["YOUR DART", 15, TEXT])
		for slot in bought:
			lines.append([Upgrades.PARTS[build[slot]].name, 13, GOLD])
	for line in lines:
		rows.add_child(_text(line[0], line[1], line[2]))
	_perks.add_child(box)


## The card for a first visit, or nothing.
func set_tip(tip: Array) -> void:
	_tip.visible = not tip.is_empty()
	if tip:
		_tip_title.text = tip[0]
		_tip_text.text = tip[1]
		_tip.reset_size()


## A page of the guide, with its way on.
func show_guide(page: int) -> void:
	var sheet: Dictionary = Guide.PAGES[page]
	var rows := _panel(PARCHMENT, sheet.title, sheet.lines, 2)
	if sheet.get("slots", false):
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 4)
		rows[0].add_child(column)
		for slot in Guide.SLOTS:
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 14)
			column.add_child(line)
			var name := _text(Loadout.NAMES[slot[0]], 18, GOLD)
			name.custom_minimum_size.x = 100
			var count := _text("x%s" % slot[1] if slot[1] != "all" else "all", 18, MUTED)
			count.custom_minimum_size.x = 40
			for label in [name, count, _text(slot[2], 17, TEXT)]:
				line.add_child(label)
	var last := page == Guide.PAGES.size() - 1
	rows[1].add_child(_leave("Got it" if last else "Next  %d/%d" % [page + 1, Guide.PAGES.size()]))
	if not last:
		rows[1].add_child(_button("Skip [H]", func(): guide_pressed.emit()))


## What wins the game from here. `info`: darts (left this turn, 0 hides the
## panel), left, plan (from Checkout.plan), pending, cricket (marks still
## needed, empty otherwise), double_out, master and heat.
func show_finish(info: Dictionary) -> void:
	for child in _win_rows.get_children():
		_win_rows.remove_child(child)
		child.queue_free()
	_win_wanted = info.darts > 0
	_win.visible = _win_wanted and _finish_box.visible
	if not _win_wanted:
		return
	var darts := "%d dart%s" % [info.darts, "" if info.darts == 1 else "s"]
	var last := "" if not info.double_out \
		else "Last dart: a double%s." % (" or treble" if info.master else "")
	if info.cricket:
		_win_line("TO WIN, HIT", 16, GOLD)
		for number in info.cricket:
			var marks: int = info.cricket[number]
			if marks > 0:
				_win_line("%s  x%d" % ["Bull" if number == 25 else str(number), marks], 18, TEXT)
		_win_line("Double counts 2, treble 3." + (" Heat adds 1." if info.heat >= 2.0 else ""), 12, MUTED)
	elif info.plan:
		_win_line("TO WIN: %d LEFT" % info.left, 16, GOLD)
		for i in info.plan.size():
			var row: Dictionary = info.plan[i]
			_win_line("%d. %s  = %d" % [i + 1, row.name, row.points], 19 if i == 0 else 16,
				TEXT if i == 0 else MUTED)
			if row.how:
				_win_line("    " + row.how, 12, MUTED)
		_win_line("Throw at the white bed.", 12, MUTED)
	elif info.pending:
		_win_line("TO WIN: %d LEFT" % info.left, 16, GOLD)
		_win_line("Working it out...", 13, MUTED)
	else:
		_win_line("%d LEFT" % info.left, 16, GOLD)
		_win_line("No finish with %s." % darts, 13, TEXT)
		_win_line("Score as much as you can.", 13, MUTED)
		if last:
			_win_line(last, 12, MUTED)


func _win_line(text: String, size: int, colour: Color) -> void:
	_win_rows.add_child(_text(text, size, colour))


## Only what is in play shows; on a plain game the whole box is gone.
func _show_heat(heat: float, streak: Dictionary, house: int, rules: Dictionary) -> void:
	_heat.visible = rules.heat
	_heat_help.visible = rules.heat
	_heat_bar.get_parent().visible = rules.heat
	_streak.visible = rules.streaks
	_house.visible = rules.chalk
	_heat_wanted = rules.heat or rules.streaks or rules.chalk
	_heat_box.visible = _heat_wanted and _heat_box.visible
	var colour := DANGER if heat >= 3.0 else TEXT
	_heat.text = "Heat x%.1f" % heat
	_heat.tooltip_text = ""
	_house.tooltip_text = ""
	_heat.add_theme_color_override("font_color", colour)
	_heat_bar.size.x = 166.0 * (heat - 1.0) / 4.0
	_heat_bar.color = DANGER if heat >= 3.0 else GOLD
	var count: int = streak.count
	var run := ""
	if count > 1:
		run = "%s x%d" % ["Bull" if streak.number == 25 else str(streak.number), count]
		if count >= 3:
			run += " (+%d)" % (count / 3 * 5)
	_streak.text = run
	_house.text = "+%d a dart" % house


func _show_orders(orders: Array) -> void:
	for child in _orders.get_children():
		_orders.remove_child(child)
		child.queue_free()
	if orders:
		var heading := _text("BONUS GOLD if you hit:", 13, TEXT)
		heading.add_theme_constant_override("outline_size", 6)
		heading.add_theme_color_override("font_outline_color", VOID)
		_orders.add_child(heading)
	for order in orders:
		var box := _boxed(BRASS_DEEP, BRASS)
		var rows := VBoxContainer.new()
		rows.mouse_filter = MOUSE_FILTER_IGNORE
		rows.add_theme_constant_override("separation", 0)
		box.add_child(rows)
		rows.add_child(_text("%s  %s" % [order.name, "paid" if order.done else "%dg" % order.gold], 13, GOLD))
		var goal: String = order.text
		if order.goal > 1 and not order.done:
			goal += " (%d/%d)" % [order.progress, order.goal]
		var line := _text(goal, 12, MUTED)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = 206
		rows.add_child(line)
		box.modulate.a = 0.45 if order.done else 1.0
		_orders.add_child(box)


## The sum for the last dart, revealed one piece at a time.
func show_sum(pieces: Array) -> void:
	for child in _sum.get_children():
		_sum.remove_child(child)
		child.queue_free()
	var colours := {"flat": WIN, "bonus": GOLD, "mult": Color("ff9a6c"), "total": GOLD, "bad": DANGER}
	for i in pieces.size():
		var piece: Dictionary = pieces[i]
		var total: bool = piece.kind == "total"
		var box := _boxed(BRASS_DEEP, BRASS_BRIGHT if total else BRASS)
		box.size_flags_vertical = SIZE_SHRINK_BEGIN
		var rows := VBoxContainer.new()
		rows.mouse_filter = MOUSE_FILTER_IGNORE
		rows.add_theme_constant_override("separation", 0)
		box.add_child(rows)
		var number := _text(piece.text, 26 if total else 19, colours.get(piece.kind, TEXT))
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rows.add_child(number)
		if piece.label:
			var label := _text(piece.label, 10, MUTED)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			rows.add_child(label)
		box.modulate.a = 0.0
		_sum.add_child(box)
		var tween := box.create_tween()
		tween.tween_interval(i * 0.11)
		tween.tween_property(box, "modulate:a", 1.0, 0.1)


## `at` is the line stood at: "darts", "prizes", or "" while walking. At the
## dartboard the chalkboard takes over from the score box.
func set_view(at: String) -> void:
	var darts := at == "darts"
	_scorebox.visible = at == ""
	_visit.visible = darts
	_finish_box.visible = darts
	_win.visible = darts and _win_wanted
	_sum.visible = darts
	_heat_box.visible = at != "prizes" and _heat_wanted
	_challenge_box.visible = at != "prizes" and _challenge.text != ""
	_orders.visible = at != "prizes"
	_heat_box.position = Vector2(10, 10 if darts else 126)
	_stall.visible = at == "prizes"


func show_stall(darts: int, can_pay: bool, closed: bool) -> void:
	if closed:
		_stall_text.text = "Closed while a game is on"
	else:
		_stall_text.text = "Prize darts: %d · a miss pays 2 gold" % darts
	_pay.visible = not closed and darts == 0
	_pay.disabled = not can_pay


## The prize being aimed at, or {} for none.
func show_prize(prize: Dictionary) -> void:
	_prize_box.visible = not prize.is_empty()
	if prize:
		_prize_name.text = prize.name
		_prize_line.text = prize.text
		_prize_note.text = prize.note


func set_muted(muted: bool) -> void:
	_mute.text = "Sound %s [M]" % ("off" if muted else "on")


func set_prompt(text: String) -> void:
	_prompt.visible = text != ""
	_prompt_text.text = text


## A line that rises and fades. `kind`: "", "bust", "mult" or "combo".
func callout(text: String, kind: String = "") -> void:
	# Face colours, lit top and shaded bottom.
	var faces: Array = {"bust": ["ffb0a0", "c8261c"], "mult": ["fff3c4", "e0982a"],
		"combo": ["d8ffd0", "2f9a54"]}.get(kind, ["fffaf0", "c9b48a"])
	var words := text.to_upper().replace("'", "’")
	var px := 3.0 if kind == "combo" else 5.0
	px = minf(px, px * 1100.0 / maxf(1.0, Lettering.width(words, px)))
	var label := Control.new()
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.custom_minimum_size = Vector2(1280, px * Lettering.TALL + px + 8.0)
	label.draw.connect(func():
		Lettering.write(label, words, label.size / 2.0, px, Color(faces[0]), Color(faces[1])))
	_callouts.add_child(label)
	var tween := label.create_tween()
	tween.tween_interval(1.0)
	tween.tween_property(label, "modulate:a", 0.0, 0.4)
	tween.tween_callback(label.queue_free)


func clear_callouts() -> void:
	for child in _callouts.get_children():
		child.queue_free()


# ---------- Menus ----------

func close_overlay() -> void:
	_overlay.visible = false


## Title and game-over screens.
func show_screen(title: String, lines: Array, action: String) -> void:
	var rows := _panel(PARCHMENT, title, lines, 1)
	rows[0].add_child(_leave(action))


func show_darts(gold: int, owned: Array, build: Dictionary, offers: Dictionary, closed: bool) -> void:
	var intro := "No changing your dart while a game is on." if closed \
		else "You have %d gold. These change your dart, on top of your bonuses." % gold
	var rows := _panel(FELT_BLUE, "Build your dart", [intro], 2)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	rows[0].add_child(column)
	column.add_child(_dart_picture("yours", Vector2(300, 48)))
	var number := 0
	for row in Upgrades.PART_SLOTS.size():
		var slot: String = Upgrades.PART_SLOTS[row]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		column.add_child(line)
		# What is on your dart now; press it to go through the ones you own.
		var side := VBoxContainer.new()
		side.custom_minimum_size.x = 190
		side.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_child(side)
		side.add_child(_text(slot.to_upper(), 16, TEXT))
		var spares := owned.filter(func(id): return Upgrades.PARTS[id].slot == slot).size()
		var on: String = build.get(slot, Upgrades.PLAIN[slot])
		var swap := _button(Upgrades.PARTS[on].name, func(): cycle_pressed.emit(row))
		swap.disabled = closed or spares == 0
		side.add_child(swap)
		side.add_child(_text("press to change" if spares else "on your dart", 11, MUTED))
		for id in offers[slot]:
			var i := number
			number += 1
			var part: Dictionary = Upgrades.PARTS[id]
			var fitted: bool = on == id
			var mine: bool = id in owned
			var status := "On your dart" if fitted else "Owned" if mine else "%d gold" % part.price
			var card := _card(Vector2(248, 134), func(): dart_pressed.emit(i), fitted)
			var body: VBoxContainer = card.get_child(0)
			body.add_theme_constant_override("separation", 0)
			_card_line(body, "[%d] %s" % [i + 1, part.name], 15, WOOD_DARK)
			body.add_child(_dart_picture(id, Vector2(220, 30)))
			_card_line(body, part.text, 12, WOOD_DARK)
			_card_line(body, status, 13, BRASS)
			card.disabled = closed or (not mine and gold < part.price)
			line.add_child(card)
		var again := _button("Reroll %dg [%s]" % [Upgrades.REROLL, "ZXC"[row]], func(): reroll_pressed.emit(row))
		again.disabled = closed or gold < Upgrades.REROLL
		again.size_flags_vertical = SIZE_SHRINK_CENTER
		line.add_child(again)
	rows[1].add_child(_leave("Back"))


func _dart_picture(id: String, least: Vector2) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = dart_images.get(id)
	picture.custom_minimum_size = least
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	return picture


## A won part whose slot is full: swap it for one of `held`, or keep them.
## A bonus won for a full slot: the new one beside what is in the way.
func show_swap(offered: Dictionary, held: Array) -> void:
	var one := held.size() == 1
	var rows := _panel(FELT_GREEN, "Your %s slot is full" % offered.slot,
		["You can carry %s %s bonus%s. Which do you keep?" % [
			"one" if one else str(held.size()), offered.slot, "" if one else "es"],
			"The one you give up is gone."], 2)
	var fresh := _card(Vector2(230, 190), func():
		if one:
			swap_pressed.emit(0), true)
	var body: VBoxContainer = fresh.get_child(0)
	_card_line(body, "NEW PRIZE", 14, Color("1f6b3e"))
	_card_line(body, offered.name, 20, WOOD_DARK)
	_card_line(body, offered.text, 14, WOOD_DARK)
	if one:
		_card_line(body, "Click to take it [1]", 13, RED_INK)
	rows[0].add_child(fresh)
	var divider := _text("or" if one else "replaces\none of", 18, GOLD)
	divider.size_flags_vertical = SIZE_SHRINK_CENTER
	rows[0].add_child(divider)
	for i in held.size():
		var part: Dictionary = held[i]
		var card := _card(Vector2(230 if one else 190, 190),
			func(): leave_pressed.emit() if one else swap_pressed.emit(i))
		var mine: VBoxContainer = card.get_child(0)
		_card_line(mine, "YOURS", 14, BRASS)
		_card_line(mine, part.name, 20 if one else 17, WOOD_DARK)
		_card_line(mine, part.text, 14 if one else 12, WOOD_DARK)
		if part.max > 1:
			_card_line(mine, "Level %d of %d" % [part.level, part.max], 12, BRASS)
		_card_line(mine, "Click to keep it [Space]" if one else "Click to drop it [%d]" % (i + 1), 13, RED_INK)
		rows[0].add_child(card)
	rows[1].add_child(_leave("Keep what I have"))


## Keep the screen clear while leaning on the bar.
func set_at_bar(at_bar: bool) -> void:
	for box in [_perks, _orders]:
		box.visible = not at_bar
	# On a plain game there is no Heat box to bring back.
	_heat_box.visible = _heat_wanted and not at_bar
	if at_bar:
		_challenge_box.visible = false
	if at_bar:
		_scorebox.visible = false


## One glass a game: once bought, the rest wait for the next.
## Chalked over the menu board: each drink with what it does under its name.
func show_bar(board: Rect2, gold: int, drink: String, closed: bool, drunk := 0) -> void:
	for child in _overlay.get_children():
		_overlay.remove_child(child)
		child.queue_free()
	_overlay.color = Color.TRANSPARENT  # the board itself is the background
	_overlay.visible = true
	var intro := "THE BAR  -  one drink a game  -  you have %d gold" % gold
	if closed:
		intro = "THE BAR  -  no drinks while a game is on"
	elif drink:
		intro = "Your %s will last the next game" % Drinks.DRINKS[drink].name
	elif drunk > 0:
		intro = "THE BAR  -  another round will go to your head  -  %d gold" % gold
	_chalk(_overlay, intro, 24, GOLD, Rect2(board.position + Vector2(0, 14), Vector2(board.size.x, 30)))
	var ids := Drinks.DRINKS.keys()
	var cell := Vector2((board.size.x - 40.0) / 3.0, (board.size.y - 66.0) / 2.0)
	for i in ids.size():
		var glass: Dictionary = Drinks.DRINKS[ids[i]]
		var button := Button.new()
		button.focus_mode = FOCUS_NONE
		button.position = board.position + Vector2(20.0 + (i % 3) * cell.x, 56.0 + (i / 3) * cell.y)
		button.size = cell - Vector2(8, 8)
		var chosen: bool = ids[i] == drink
		for state_name in ["normal", "disabled"]:
			button.add_theme_stylebox_override(state_name,
				_style(Color(1, 1, 1, 0.06 if chosen else 0.0), GOLD if chosen else Color(1, 1, 1, 0.18), 2, 0, 0))
		for state_name in ["hover", "pressed"]:
			button.add_theme_stylebox_override(state_name, _style(Color(1, 1, 1, 0.1), GOLD, 3, 0, 0))
		button.disabled = closed or drink != "" or gold < glass.price
		button.pressed.connect(func(): drink_pressed.emit(i))
		_overlay.add_child(button)
		var chalk := TEXT if not button.disabled or chosen else TEXT.darkened(0.35)
		var wide := button.size.x - 20.0
		_chalk(button, "%d. %s" % [i + 1, glass.name], 22, chalk, Rect2(10, 10, wide, 30))
		_chalk(button, "in your glass" if chosen else "%d gold" % glass.price, 17,
			GOLD if not button.disabled or chosen else GOLD.darkened(0.35), Rect2(10, 44, wide, 24))
		_chalk(button, glass.text, 18, chalk, Rect2(10, 76, wide, button.size.y - 80.0))
	var leave := _leave("Back")
	_overlay.add_child(leave)
	leave.position = Vector2(board.get_center().x - 60.0, minf(board.end.y + 22.0, SCREEN.y - 44.0))


## Lettering centred in `where`, wrapped to fit.
func _chalk(parent: Control, words: String, font_size: int, colour: Color, where: Rect2) -> void:
	var label := _text(words, font_size, colour)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = where.position
	label.size = where.size
	parent.add_child(label)


# ---------- Pieces ----------

func _text(text: String, font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	return label


## Square corners and a hard, stepped shadow: no blur anywhere.
func _style(fill: Color, border: Color, width := 2, padding := 10, shadow := 4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_content_margin_all(padding)
	style.anti_aliasing = false
	if shadow > 0:
		style.shadow_color = VOID
		style.shadow_size = 1
		style.shadow_offset = Vector2(0, shadow)
	return style


func _boxed(fill: Color, border: Color) -> PanelContainer:
	var box := PanelContainer.new()
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", _style(fill, border))
	return box


func _chip(text: String, active: bool, font_size: int) -> PanelContainer:
	var chip := _boxed(BRASS_DEEP if active else WOOD_DARK, GOLD if active else BRASS_DEEP)
	var label := _text(text, font_size, GOLD if active else MUTED)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chip.add_child(label)
	return chip


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = FOCUS_NONE  # Space belongs to the game
	button.add_theme_stylebox_override("normal", _style(WOOD_LIGHT, BRASS, 2, 8))
	button.add_theme_stylebox_override("hover", _style(BRASS_BRIGHT, GOLD, 2, 8))
	button.add_theme_stylebox_override("pressed", _style(BRASS, GOLD, 2, 8, 1))
	button.add_theme_stylebox_override("disabled", _style(WOOD_DARK, BRASS_DEEP, 2, 8, 0))
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", TEXT)
	button.add_theme_color_override("font_disabled_color", MUTED)
	button.pressed.connect(action)
	return button


func _leave(label: String) -> Button:
	return _button("%s [Space]" % label, func(): leave_pressed.emit())


## A cream playing card; add its lines to the first child.
func _card(card_size: Vector2, action: Callable, equipped := false) -> Button:
	var card := Button.new()
	card.focus_mode = FOCUS_NONE
	card.custom_minimum_size = card_size
	var edge := BRASS_BRIGHT if equipped else WOOD_DARK
	var width := 6 if equipped else 3
	card.add_theme_stylebox_override("normal", _style(TEXT, edge, width, 0, 6))
	card.add_theme_stylebox_override("hover", _style(Color("fff5dc"), GOLD, 4, 0, 6))
	card.add_theme_stylebox_override("pressed", _style(MUTED, GOLD, 4, 0, 2))
	card.add_theme_stylebox_override("disabled", _style(TEXT.darkened(0.4), edge, width, 0, 6))
	var body := VBoxContainer.new()
	body.mouse_filter = MOUSE_FILTER_IGNORE
	body.add_theme_constant_override("separation", 4)
	card.add_child(body)
	body.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 10)
	if action.is_valid():
		card.pressed.connect(action)
	return card


func _card_line(body: VBoxContainer, text: String, font_size: int, colour: Color) -> void:
	var label := _text(text, font_size, colour)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(label)


## Replace the overlay with a felt panel; returns its empty rows.
func _panel(felt: Color, title: String, intro: Array, rows: int) -> Array:
	_overlay.color = Color(VOID, 0.75)
	for child in _overlay.get_children():
		_overlay.remove_child(child)
		child.queue_free()
	var centre := CenterContainer.new()
	_overlay.add_child(centre)
	centre.size = SCREEN
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(felt, WOOD_MID, 6, 20, 8))
	centre.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)

	var heading := _text(title, 34, GOLD)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	for line in intro:
		var label := _text(line, 17, TEXT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 620
		column.add_child(label)
	var made := []
	for i in rows:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 16)
		column.add_child(row)
		made.append(row)
	_overlay.visible = true
	return made
