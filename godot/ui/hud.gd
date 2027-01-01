## All the 2D interface: score box, chips, callouts, prompts and the menus.
## Mirrors src/ui/hud.js with the colours of styles/tavern.css.
extends Control

const Upgrades := preload("res://game/upgrades.gd")
const Loadout := preload("res://game/loadout.gd")
const Drinks := preload("res://game/drinks.gd")

signal pay_pressed
signal swap_pressed(index: int)
signal drink_pressed(index: int)
signal dart_pressed(index: int)
signal leave_pressed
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
var _gold: Label
var _perks: VBoxContainer
var _visit: HBoxContainer
var _finish: Label
var _finish_box: PanelContainer
var _mute: Button
var _heat_box: PanelContainer
var _heat: Label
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

	_finish_box = _boxed(WOOD_DARK, BRASS_DEEP)
	_finish = _text("", 13, MUTED)
	_finish_box.add_child(_finish)
	_finish_box.position = Vector2(10, 634)
	add_child(_finish_box)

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
	for node in [_heat, track, _streak, _house]:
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
	_pay = _button("3 darts · 8 gold [B]", func(): pay_pressed.emit())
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


# ---------- The running game ----------

## `data`: stage, score, darts, gold, owned, visit (array of strings), hint,
## heat, streak, house and orders.
func render(data: Dictionary) -> void:
	_stage.text = data.stage
	_score.text = data.score
	_score.add_theme_font_size_override("font_size", 30 if data.score.ends_with("marks") else 44)
	_darts.text = data.darts
	_gold.text = "%d gold" % data.gold
	_finish.text = data.hint
	_show_heat(data.heat, data.streak, data.house)
	_show_orders(data.orders)

	for child in _perks.get_children():
		_perks.remove_child(child)
		child.queue_free()
	if data.drink:
		var glass := _chip("Drinking: " + Drinks.DRINKS[data.drink].name, true, 14)
		glass.size_flags_horizontal = SIZE_SHRINK_END
		_perks.add_child(glass)
	# The dart, slot by slot.
	for slot in Loadout.SLOTS:
		var ids := Loadout.fitted(data.owned, slot)
		for i in Loadout.ROOM[slot]:
			var text := "%s: -" % Loadout.NAMES[slot]
			if i < ids.size():
				for u in Upgrades.UPGRADES:
					if u.id == ids[i]:
						var level: int = data.owned[u.id]
						text = "%s: %s%s" % [Loadout.NAMES[slot], u.name, " %d" % level if level > 1 else ""]
			var chip := _chip(text, i < ids.size(), 12)
			chip.size_flags_horizontal = SIZE_SHRINK_END
			_perks.add_child(chip)

	for child in _visit.get_children():
		_visit.remove_child(child)
		child.queue_free()
	for i in 3:
		var thrown: bool = i < data.visit.size()
		var chip := _chip(data.visit[i] if thrown else "-", thrown, 16)
		chip.custom_minimum_size.x = 80
		_visit.add_child(chip)


func set_hint(text: String) -> void:
	_finish.text = text


func _show_heat(heat: float, streak: Dictionary, house: int) -> void:
	var colour := DANGER if heat >= 3.0 else TEXT
	_heat.text = "Heat x%.1f" % heat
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
	_sum.visible = darts
	_heat_box.visible = at != "prizes"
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
	var colour: Color = {"bust": DANGER, "mult": GOLD, "combo": WIN}.get(kind, TEXT)
	var label := _text(text, 22 if kind == "combo" else 34, colour)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_constant_override("outline_size", 10)
	label.add_theme_color_override("font_outline_color", VOID)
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


func show_darts(gold: int, owned: Array, equipped: String, closed: bool) -> void:
	var intro := "No swapping darts while a game is on." if closed \
		else "You have %d gold. Only the dart in your hand works its power." % gold
	var rows := _panel(FELT_BLUE, "The Dart Wall", [intro], 2)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	rows[0].add_child(grid)
	var ids := Upgrades.DARTS.keys()
	for i in ids.size():
		var dart: Dictionary = Upgrades.DARTS[ids[i]]
		var mine: bool = ids[i] in owned
		var status := "In your hand" if ids[i] == equipped else "Owned" if mine else "%d gold" % dart.price
		var card := _card(Vector2(220, 208), func(): dart_pressed.emit(i), ids[i] == equipped)
		var body: VBoxContainer = card.get_child(0)
		_card_line(body, "[%d] %s" % [i + 1, dart.name], 15, WOOD_DARK)
		var picture := TextureRect.new()
		picture.texture = dart_images.get(ids[i])
		picture.custom_minimum_size = Vector2(190, 42)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.mouse_filter = MOUSE_FILTER_IGNORE
		body.add_child(picture)
		_card_line(body, dart.power, 14, RED_INK)
		_card_line(body, dart.text, 13, WOOD_DARK)
		_card_line(body, status, 13, BRASS)
		card.disabled = closed or (not mine and gold < dart.price)
		grid.add_child(card)
	rows[1].add_child(_leave("Back"))


## A won part whose slot is full: swap it for one of `held`, or keep them.
func show_swap(offered: Dictionary, held: Array) -> void:
	var rows := _panel(FELT_GREEN, "%s: swap or keep?" % offered.name,
		["%s: %s" % [offered.slot, offered.text], "Swapping throws the old part away, levels and all."], 2)
	for i in held.size():
		var part: Dictionary = held[i]
		var card := _card(Vector2(210, 200), func(): swap_pressed.emit(i))
		var body: VBoxContainer = card.get_child(0)
		_card_line(body, "Swap out [%d]" % (i + 1), 13, RED_INK)
		_card_line(body, part.name, 20, WOOD_DARK)
		_card_line(body, part.text, 14, WOOD_DARK)
		_card_line(body, "Level %d of %d" % [part.level, part.max], 13, BRASS)
		rows[0].add_child(card)
	rows[1].add_child(_leave("Keep what you have"))


## One glass a game: once bought, the rest wait for the next.
func show_bar(gold: int, drink: String, closed: bool) -> void:
	var intro := "One drink at a time. It lasts for one game. You have %d gold." % gold
	if closed:
		intro = "No drinks while a game is on."
	elif drink:
		intro = "Your %s will last the next game." % Drinks.DRINKS[drink].name
	var rows := _panel(PARCHMENT, "The Bar", [intro], 2)
	var ids := Drinks.DRINKS.keys()
	for i in ids.size():
		var glass: Dictionary = Drinks.DRINKS[ids[i]]
		var card := _card(Vector2(176, 200), func(): drink_pressed.emit(i), ids[i] == drink)
		var body: VBoxContainer = card.get_child(0)
		_card_line(body, "[%d]" % (i + 1), 13, WOOD_DARK)
		_card_line(body, glass.name, 17, WOOD_DARK)
		_card_line(body, glass.text, 14, WOOD_DARK)
		_card_line(body, "In your glass" if ids[i] == drink else "%d gold" % glass.price, 14, BRASS)
		card.disabled = closed or drink != "" or gold < glass.price
		rows[0].add_child(card)
	rows[1].add_child(_leave("Back"))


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
