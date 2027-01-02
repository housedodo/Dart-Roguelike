## Walk the pub, step up to the line, play the five games, win upgrades at the
## prize board between them and buy darts from the wall.
extends Node3D

const Config := preload("res://game/config.gd")
const Board := preload("res://game/board.gd")
const Rules := preload("res://game/rules.gd")
const Upgrades := preload("res://game/upgrades.gd")
const Checkout := preload("res://game/checkout.gd")
const Heat := preload("res://game/heat.gd")
const Orders := preload("res://game/orders.gd")
const Guide := preload("res://ui/guide.gd")
const Challenges := preload("res://game/challenges.gd")
const Sum := preload("res://ui/sum.gd")
const Prizes := preload("res://game/prizes.gd")
const Loadout := preload("res://game/loadout.gd")
const Drinks := preload("res://game/drinks.gd")
const Charms := preload("res://scene/charms.gd")
const Tin := preload("res://scene/tin.gd")
const Booth := preload("res://scene/booth.gd")
const Bar := preload("res://scene/bar.gd")
const PrizeBoard := preload("res://scene/prizeboard.gd")
const Balloon := preload("res://scene/balloon.gd")
const Thrower := preload("res://game/thrower.gd")
const Dartboard := preload("res://scene/dartboard.gd")
const Dart := preload("res://scene/dart.gd")
const Tavern := preload("res://scene/tavern.gd")
const Player := preload("res://scene/player.gd")
const Hand := preload("res://scene/hand.gd")
const Chalkboard := preload("res://scene/chalkboard.gd")
const Sfx := preload("res://game/sfx.gd")
const Hud := preload("res://ui/hud.gd")
const Pub := preload("res://scene/pub.gd")
const Clutter := preload("res://scene/clutter.gd")
const Village := preload("res://scene/village.gd")
const Details := preload("res://scene/details.gd")

# Real measurements, in metres.
const BULL_HEIGHT := 1.73
const THROW_DISTANCE := 2.37
const FACE_Z := 0.009         # aim at the tiles, not the board body
const SINK := 0.004           # how far the point goes in
# The prize board hangs down a hallway behind the right wall. It is drawn large;
# its hit sizes are still measured in its own millimetres.
const PRIZE_AT := Vector3(5.28, BULL_HEIGHT, Booth.Z)
const PRIZE_SCALE := 3.0
const PRIZE_DISTANCE := 3.98
const PRIZE_FOV := 30.0
const FLIGHT_TIME := 0.42
const ROAM_FOV := 64.0
const BAR_FOV := 34.0
const CAT := Vector2(-2.08, 4.28)  # where it sleeps, as (x, z)
const PROMPTS := {"cat": "Pet the cat", "line": "Step up to the line", "prizes": "Try the prize board", "darts": "Look at the dart wall", "bar": "Order at the bar"}

var thrower := Thrower.new()
var stage_index := 0
var modes := []                # the type of each of the five games
var house := 0                 # tonight's flat bonus on every dart
var orders := []               # this game's gold orders
var hint := []                 # the finish on offer, from Checkout.plan
var _hint_wanted := 0
var _hint_tasks := {}          # request number -> worker task
var owned := {}
var gold := 0
var state := {}
var geometry := {}
var prizes := []               # what hangs on the prize board
var prize_darts := 0           # darts paid for and not yet thrown
var spot := "darts"            # which board the line in use faces
var prize_board: Node3D
var booth: Node3D
var bar: Node3D
var bar_blend := 0.0            # 0 = walking view, 1 = leaning on the bar
var _pouring := ""              # the drink being made, for the eye to follow
var _bar_eye := Vector3.ZERO
var _bar_look := Vector3.ZERO
var charms: Node3D
var tin: Node3D
var offered := ""               # a won part waiting for "swap or keep"
var drink := ""                 # what is in the glass for this game
var drunk := 0                  # how drunk the last game left you
var _page := 0                  # of the guide
var _before_guide := ""         # the menu to go back to
var _tip_on := ""               # the first-visit tip showing
var _tips_seen := {}
var parts_owned := []          # bought dart parts
var build := {}                # slot -> the bought part fitted in it
var offers := {}               # slot -> the three part ids on the wall
var challenges := []           # the house challenge of each game, "" for none
var _preview: SubViewport      # the dart as built, for the dart wall
var stuck: Array[Node3D] = []  # darts in the board this visit
var prize_stuck: Array[Node3D] = []
var flight := {}               # the dart in the air, or empty
var menu := ""                 # "" | "title" | "over" | "darts" | "bar" | "pour" | "swap"
var camera: Camera3D
var player := Player.new()
var view := "roam"             # "roam" | "going" | "line" | "returning"
var blend := 0.0               # 0 = walking view, 1 = at the line
var _environment: Environment
var board: Node3D
var chalkboard: Node3D
var sfx := Sfx.new()
var hand: Control
var _retro: ShaderMaterial
var _haze := 0.0                # how blurred the view is, 0 to 1
var hud: Control
var pub: Node3D
var village: Node3D
var tavern: Node3D
var details: Node3D
var _time := 0.0
var _reticle: Control
var _wait := 0.0               # pause before _after runs
var _after := Callable()


func _ready() -> void:
	add_child(sfx)
	Checkout.warm_up()
	_build_room()
	var layer := CanvasLayer.new()
	add_child(layer)
	hand = Hand.new()
	layer.add_child(hand)
	_reticle = Control.new()
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reticle.draw.connect(_draw_reticle)
	layer.add_child(_reticle)
	hud = Hud.new()
	layer.add_child(hud)
	hud.pay_pressed.connect(pay_for_darts)
	hud.swap_pressed.connect(swap_part)
	hud.drink_pressed.connect(buy_drink)
	hud.dart_pressed.connect(pick_dart)
	hud.reroll_pressed.connect(reroll_parts)
	hud.cycle_pressed.connect(cycle_part)
	hud.guide_pressed.connect(toggle_guide)
	hud.leave_pressed.connect(leave_menu)
	hud.mute_pressed.connect(toggle_mute)
	hud.restart_pressed.connect(new_run)
	new_run()
	_draw_dart_images()


## A small picture of each part on an otherwise plain dart, rendered once, and
## one of your own dart that is redrawn as you change it.
func _draw_dart_images() -> void:
	for id in Upgrades.PARTS:
		var viewport := _dart_viewport(Vector2i(95, 21))
		viewport.add_child(Dart.create({Upgrades.PARTS[id].slot: id}))
		hud.dart_images[id] = viewport.get_texture()
	_preview = _dart_viewport(Vector2i(150, 33))
	_preview.add_child(Dart.create())
	hud.dart_images["yours"] = _preview.get_texture()


func _dart_viewport(pixels: Vector2i) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.size = pixels
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	var view_camera := Camera3D.new()
	view_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view_camera.size = 0.19
	view_camera.keep_aspect = Camera3D.KEEP_WIDTH
	viewport.add_child(view_camera)
	view_camera.look_at_from_position(Vector3(1.0, 0.25, 0.08), Vector3(0.0, 0.0, 0.08))
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(-0.7, 1.2, 0.0)
	light.light_energy = 1.6
	viewport.add_child(light)
	return viewport


func _redraw_preview() -> void:
	if not _preview:
		return
	var old := _preview.get_child(_preview.get_child_count() - 1)
	_preview.remove_child(old)
	old.queue_free()
	_preview.add_child(Dart.create(build, owned))
	_preview.render_target_update_mode = SubViewport.UPDATE_ONCE


func _build_room() -> void:
	var environment := Environment.new()
	_environment = environment
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("0d0a07")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("ffd9b0")
	environment.ambient_light_energy = 0.35
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	camera = Camera3D.new()
	add_child(camera)
	_retro = ShaderMaterial.new()
	_retro.shader = preload("res://scene/retro.gdshader")
	_retro.render_priority = -100  # before the see-through bits, so they survive
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	var screen := MeshInstance3D.new()
	screen.mesh = quad
	screen.material_override = _retro
	screen.extra_cull_margin = 16384.0
	camera.add_child(screen)

	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, BULL_HEIGHT + 0.55, 0.5)
	lamp.light_color = Color("ffd29a")
	lamp.light_energy = 0.15
	lamp.omni_range = 3.0
	add_child(lamp)
	# The picture lamp: well forward of the board, so dart shadows are short.
	var spot := SpotLight3D.new()
	add_child(spot)
	spot.look_at_from_position(Vector3(0.0, BULL_HEIGHT + 0.3, 0.44), Vector3(0.0, BULL_HEIGHT - 0.06, -0.05))
	spot.light_color = Color("ffd08a")
	spot.light_energy = 0.3
	spot.spot_range = 2.2
	spot.spot_angle = 45.0
	spot.spot_angle_attenuation = 0.8
	spot.shadow_enabled = true
	spot.shadow_bias = 0.02
	spot.shadow_normal_bias = 0.5
	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(-0.45, 0.3, 0.0)
	fill.light_color = Color("ffc890")
	fill.light_energy = 0.1
	add_child(fill)

	tavern = Tavern.new()
	add_child(tavern)
	details = Details.new()
	add_child(details)
	pub = Pub.new()
	add_child(pub)
	add_child(Clutter.new())
	village = Village.new()
	add_child(village)
	player.colliders = tavern.colliders + pub.colliders
	player.bounds = Tavern.BOUNDS

	chalkboard = Chalkboard.new()
	chalkboard.position = Vector3(-0.462, BULL_HEIGHT - 0.035, -0.058)
	add_child(chalkboard)

	board = Dartboard.new()
	board.position.y = BULL_HEIGHT
	add_child(board)

	prize_board = PrizeBoard.new()
	prize_board.position = PRIZE_AT
	prize_board.rotation.y = -PI / 2.0  # its right is the player's right
	prize_board.scale = Vector3.ONE * PRIZE_SCALE
	add_child(prize_board)
	booth = Booth.new()
	add_child(booth)
	bar = Bar.new()
	add_child(bar)
	bar.poured.connect(leave_menu)

	charms = Charms.new()
	add_child(charms)
	tin = Tin.new()
	tin.position = Vector3(2.52, 0.882, 3.62)
	add_child(tin)


func new_run() -> void:
	stage_index = 0
	modes = Config.roll_modes()
	challenges = Challenges.roll(modes)
	house = Heat.roll_house_bonus()
	orders = Orders.roll_orders()
	owned = {}
	gold = 0
	prizes = Prizes.new_board(owned)
	prize_darts = 0
	offered = ""
	drink = ""
	drunk = 0
	bar.clear()
	bar_blend = 0.0
	spot = "darts"
	parts_owned = []
	build = {}
	offers = {}
	_roll_offers()
	view = "roam"
	blend = 0.0
	player.reset()
	hud.clear_callouts()
	hud.flourish.clear()
	prize_board.set_prizes(prizes)
	_clear(prize_stuck)
	prepare_stage()
	_place_camera()
	_show_title()


func _show_title() -> void:
	_show_screen("title", "Last Orders: 501", [
		"Win five darts games in a row.",
		"Between games, win bonuses and build your dart.",
		"New here? Press H for a short guide."], "Play")


## H: open the guide, or close it from any page.
func toggle_guide() -> void:
	if menu == "guide":
		_close_guide()
	elif menu in ["", "title"]:
		_before_guide = menu
		_page = 0
		menu = "guide"
		thrower.cancel()
		hud.set_prompt("")
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hud.show_guide(_page)
		refresh()


func _close_guide() -> void:
	if _before_guide == "title":
		_show_title()
		refresh()
	else:
		close_menu()


## The tip for a first visit, gone for good once you move on.
func _show_tip() -> void:
	var now := ""
	if menu == "":
		if view == "roam":
			now = "walk"
		elif spot == "prizes":
			now = "prizes"
		elif not started():
			now = "line"
	if menu != "":  # a screen is up: the tip waits behind it
		hud.set_tip([])
		return
	if _tip_on and now != _tip_on:
		_tips_seen[_tip_on] = true
	_tip_on = "" if _tips_seen.has(now) else now
	hud.set_tip(Guide.TIPS.get(_tip_on, []))


## Set up the game (also after buying, so upgrades apply before the first dart).
func prepare_stage() -> void:
	_after = Callable()
	if not flight.is_empty():
		flight.dart.queue_free()
		flight = {}
	clear_darts()
	# Buying something must not reroll the orders.
	state = Rules.new_stage(stage_index, owned, {"build": build, "purse": gold,
		"mode": modes[stage_index], "house": house, "orders": Orders.fresh(orders), "drink": drink,
		"challenge": challenges[stage_index], "drunk": drunk})
	geometry = Board.geometry(state.mods)
	board.set_geometry(geometry)
	board.set_barred(range(1, 21).filter(func(n): return Challenges.bars_number(state.challenge, n)))
	hud.show_sum([])
	hud.flourish.tease("")
	hand.set_dart(build, owned)
	_redraw_preview()
	charms.set_charms(Loadout.fitted(owned, "charm"))
	charms.set_drink(drink)
	tin.set_parts(owned)
	thrower.cancel()
	thrower.mods = _hand_here()
	_find_hint()
	refresh()


## Apply a new upgrade to the game to come, without dropping the pause before
## the prize board is restocked.
func prepare_stage_keeping_the_stall() -> void:
	var waiting := _after
	prepare_stage()
	_after = waiting


## The finish search can take most of a second, so it runs beside the game.
func _find_hint() -> void:
	hint = []
	_hint_wanted += 1
	if state.status != "playing":
		return
	var wanted := _hint_wanted
	var snapshot := state.duplicate(true)
	_hint_tasks[wanted] = WorkerThreadPool.add_task(func():
		# Heat puts finishes far past 170 in reach, so search as far as it goes.
		var found := Checkout.plan(snapshot, Checkout.suggest(snapshot, 3, 100000))
		_hint_found.call_deferred(wanted, found))


func _hint_found(wanted: int, found: Array) -> void:
	if _hint_tasks.has(wanted):
		WorkerThreadPool.wait_for_task_completion(_hint_tasks[wanted])
		_hint_tasks.erase(wanted)
	if wanted == _hint_wanted:  # otherwise another dart has gone since
		hint = found
		_show_finish()


func _finish_info() -> Dictionary:
	var playing: bool = state.status == "playing" and not _after.is_valid()
	return {
		"darts": mini(3 - state.visit.size(), state.darts_left) if playing else 0,
		"left": state.score, "plan": hint, "pending": _hint_tasks.has(_hint_wanted),
		"cricket": state.cricket, "double_out": state.double_out,
		"master": state.mods.master_out, "heat": state.heat,
	}


func _show_finish() -> void:
	var info := _finish_info()
	hud.show_finish(info)
	board.set_target(hint[0] if hint and info.darts > 0 else {})


func _exit_tree() -> void:
	for task in _hint_tasks.values():
		WorkerThreadPool.wait_for_task_completion(task)
	_hint_tasks.clear()


func clear_darts() -> void:
	_clear(stuck)


func _clear(darts: Array[Node3D]) -> void:
	for dart in darts:
		dart.queue_free()
	darts.clear()


func refresh() -> void:
	var stage: Dictionary = Config.STAGES[stage_index]
	var cricket: bool = not state.cricket.is_empty()
	var visit: Array = state.visit.map(func(d):
		if cricket:
			return "%s -%d" % [d.hit.label, d.points] if d.points else d.hit.label
		return "%s +%d" % [d.hit.label, d.points] if d.points != d.hit.value else d.hit.label)
	var rule := "close 15-20 and bull" if cricket else "double out" if state.double_out else "straight out"
	hud.render({
		"stage": "%d/%d %s" % [stage_index + 1, Config.STAGES.size(), stage.name]
			+ (" - " + Drinks.STATES[state.drunk] if Drinks.STATES.has(state.drunk) else ""),
		"score": "%d marks" % state.score if cricket else str(state.score),
		"darts": "%d darts - %s" % [state.darts_left, rule],
		"gold": gold, "owned": owned, "drink": drink, "visit": visit, "finish": _finish_info(),
		"heat": state.heat, "streak": state.streak, "house": state.house, "rules": state.mods, "build": build,
		"orders": state.orders,
		"challenge": Challenges.LIST.get(state.challenge, {}), "lent": state.lent,
	})
	_show_view()
	_show_finish()
	_show_tip()
	hud.set_muted(sfx.muted)
	var thrown: int = state.budget - state.darts_left
	var turn := maxi(1, ceili(thrown / 3.0) + (0 if state.visit.size() else 1))
	chalkboard.draw("%s - %d/%d" % [_mode_title().to_upper(), stage_index + 1, Config.STAGES.size()], state.score, turn,
		state.darts_left, state.double_out, state.cricket)
	match menu:
		"darts":
			hud.show_darts(gold, parts_owned, build, offers, started())
		"bar":
			if bar_blend >= 1.0:  # the words go up once the eye is on the board
				var corners: Array = bar.board_corners().map(camera.unproject_position)
				hud.show_bar(Rect2(corners[0], corners[1] - corners[0]), gold, drink, started(), drunk)
			else:
				hud.close_overlay()
		"pour":
			hud.close_overlay()
		"swap":
			hud.show_swap(_part(offered, 1), Loadout.fitted(owned, Loadout.slot_of(offered)).map(
				func(id): return _part(id, owned[id])))
		"":
			hud.close_overlay()


func _show_view() -> void:
	hud.set_view("" if view != "line" else spot)
	hud.flourish.visible = menu == ""
	hud.show_stall(prize_darts, gold >= Prizes.PRICE, started())
	hud.set_at_bar(menu in ["bar", "pour"])


func at_prizes() -> bool:
	return view == "line" and spot == "prizes"


## At the prize board, before the button is held: nothing shakes, and the mouse
## pointer picks out each prize so it can be read.
func browsing() -> bool:
	return at_prizes() and menu == "" and not thrower.holding


## Three more darts for the prize board.
func pay_for_darts() -> void:
	if not at_prizes() or menu != "" or started() or prize_darts > 0 or gold < Prizes.PRICE \
			or not flight.is_empty() or _after.is_valid():
		return
	gold -= Prizes.PRICE
	prize_darts = Prizes.DARTS
	sfx.play("buy")
	prepare_stage()  # Heavy Purse counts the gold held


func _show_screen(name: String, title: String, lines: Array, action: String) -> void:
	menu = name
	thrower.cancel()
	hud.set_prompt("")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_screen(title, lines, action)
	_show_tip()


## Space, or the panel's main button.
func leave_menu() -> void:
	if menu == "guide":
		_page += 1
		if _page < Guide.PAGES.size():
			hud.show_guide(_page)
		else:
			_close_guide()
	elif menu == "over":
		new_run()
	elif menu != "":
		close_menu()


func toggle_mute() -> void:
	hud.set_muted(sfx.toggle_mute())


func _prize_text(peg: int) -> Dictionary:
	if peg < 0:
		return {}
	if prizes[peg].mystery:
		return {"name": "Mystery balloon", "text": "Holds a rare part. Pop it to find out which.",
			"note": "Rare · hidden until popped"}
	var u := Prizes.upgrade(prizes[peg].id)
	var slot := Loadout.slot_of(u.id)
	var level: int = owned.get(u.id, 0)
	var kind: String = Loadout.NAMES[slot]
	var what := "you have room for it"
	if level > 0:
		what = "levels yours up to %d of %d" % [level + 1, u.max]
	elif not Loadout.fits(owned, u.id):
		var held := Loadout.fitted(owned, slot)
		what = "slot full: you would drop %s" % (Prizes.upgrade(held[0]).name if held.size() == 1 else "one charm")
	return {"name": u.name, "text": u.text, "note": "%s bonus · %s" % [kind, what]}


func _mode_title() -> String:
	return Config.MODES[modes[stage_index]].title


## A game has started once a dart has been thrown.
func started() -> bool:
	return state.darts_left < state.budget or not state.visit.is_empty()


## The station within reach, or "".
func nearest() -> String:
	var at := Vector2(player.position.x, player.position.z)
	for station in Tavern.STATIONS:
		# The cat is only offered to someone looking its way.
		if station == "cat" and Vector2(-sin(player.yaw), -cos(player.yaw)).dot((CAT - at).normalized()) < 0.7:
			continue
		if at.distance_to(Tavern.STATIONS[station][0]) < Tavern.STATIONS[station][1]:
			return station
	return ""


func interact() -> void:
	if view == "line":
		step_back()
	elif view == "roam":
		match nearest():
			"cat":
				if pub.pet(player.position):
					sfx.play("purr")
			"line", "prizes":
				spot = "prizes" if nearest() == "prizes" else "darts"
				view = "going"
				thrower.mods = _hand_here()
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			"darts", "bar":
				menu = nearest()
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				refresh()


func close_menu() -> void:
	offered = ""  # closing the question keeps what is fitted
	bar.clear()
	menu = ""
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if view == "roam" else Input.MOUSE_MODE_VISIBLE
	refresh()


func step_back() -> void:
	if view != "line" or not flight.is_empty() or _after.is_valid():
		return
	thrower.cancel()
	view = "returning"
	# Come back facing the board, just behind the line.
	if spot == "prizes":
		player.position = Vector3(PRIZE_AT.x - PRIZE_DISTANCE - 0.3, Player.EYE, PRIZE_AT.z)
		player.yaw = -PI / 2.0
	else:
		player.position = Vector3(0.0, Player.EYE, THROW_DISTANCE + 0.3)
		player.yaw = 0.0
	player.pitch = -0.02
	refresh()


## Where the eye is when throwing at the board in use.
func _line_at() -> Vector3:
	if spot == "prizes":
		return PRIZE_AT + prize_board.global_basis.z.normalized() * PRIZE_DISTANCE
	return board.to_global(Vector3(0.0, 0.0, THROW_DISTANCE))


func _place_camera() -> void:
	var t := smoothstep(0.0, 1.0, blend)
	var target: Node3D = prize_board if spot == "prizes" else board
	var line := _line_at()
	camera.position = player.position.lerp(line, t)
	camera.rotation = Vector3(player.pitch * (1.0 - t), lerp_angle(player.yaw, target.rotation.y, t), 0.0)
	# At the line, the same narrow view as the web version: about a metre of wall.
	var close := PRIZE_FOV if spot == "prizes" else rad_to_deg(2.0 * atan(0.98 / 2.0 / THROW_DISTANCE))
	camera.fov = lerpf(ROAM_FOV, close, t)
	# A little brighter while walking, moodier at the line.
	_environment.ambient_light_energy = lerpf(0.4, 0.25, blend)
	# Finer lines at the line, so the board's tiles stay readable.
	_retro.set_shader_parameter("jump", lerpf(0.018, 0.004, blend))
	_retro.set_shader_parameter("strength", lerpf(0.55, 0.75, blend))
	# The room swims once the drink is down; the prizes are thrown at sober.
	var haze := 0.0 if spot == "prizes" or menu in ["bar", "pour"] else float(Drinks.haze(state.drunk)) / 3.0
	_haze = move_toward(_haze, haze, 0.01)
	_retro.set_shader_parameter("haze", _haze)
	if bar_blend > 0.0:
		var lean := smoothstep(0.0, 1.0, bar_blend)
		var towards := _bar_look - _bar_eye
		camera.position = camera.position.lerp(_bar_eye, lean)
		camera.rotation = Vector3(
			lerpf(player.pitch, atan2(towards.y, Vector2(towards.x, towards.z).length()), lean),
			lerp_angle(player.yaw, atan2(-towards.x, -towards.z), lean), 0.0)
		camera.fov = lerpf(ROAM_FOV, BAR_FOV, lean)


## Lean in to the bar's menu or to whatever is being poured.
func _lean(delta: float) -> void:
	var there := menu in ["bar", "pour"]
	if there:
		var target: Array = bar.view_of(_pouring if menu == "pour" else "")
		var ease := 1.0 if bar_blend == 0.0 else 1.0 - exp(-delta * 7.0)
		_bar_eye = _bar_eye.lerp(target[0], ease)
		_bar_look = _bar_look.lerp(target[1], ease)
	var was := bar_blend
	bar_blend = move_toward(bar_blend, 1.0 if there else 0.0, delta / 0.45)
	if menu == "bar" and was < 1.0 and bar_blend >= 1.0:
		_place_camera()  # the words are laid over the board as it is now seen
		refresh()


func _move(delta: float) -> void:
	var prompt := ""
	if view == "roam" and menu == "":
		player.update(delta)
		var station := nearest()
		if station:
			prompt = "[E] " + PROMPTS[station]
	elif view == "going":
		blend = minf(1.0, blend + delta / 0.6)
		if blend == 1.0:
			view = "line"
			refresh()
			if spot == "darts" and not started():
				hud.callout("%s: %s" % [Config.STAGES[stage_index].name, _mode_title()], "mult")
	elif view == "returning":
		blend = maxf(0.0, blend - delta / 0.5)
		if blend == 0.0:
			view = "roam"
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			refresh()
	hud.set_prompt(prompt)
	_place_camera()


func _process(delta: float) -> void:
	_lean(delta)
	_move(delta)
	thrower.update(delta)
	_fly(delta)
	_time += delta
	tavern.animate(_time)
	details.animate(_time)
	pub.animate(_time, player.position)
	booth.set_open(spot == "prizes" and view in ["going", "line"])
	booth.animate(delta)
	village.visible = view != "line" or spot == "prizes"  # no windows in sight from the line
	if village.visible:
		village.animate(_time)
	hand.visible = view == "line"
	hand.update(delta, thrower.aim, Vector2.ZERO if browsing() else thrower.wobble, thrower.holding,
		prize_darts > 0 if spot == "prizes" else state.darts_left > 0)
	var under := Prizes.peg_at(prizes, thrower.aim.x, thrower.aim.y) if at_prizes() and menu == "" else -1
	hud.show_prize(_prize_text(under))
	if _after.is_valid():
		_wait -= delta
		if _wait <= 0.0:
			var next := _after
			_after = Callable()
			next.call()
	_reticle.queue_redraw()
	_show_pointer()


## At the line the crosshair is the aim, so the mouse pointer only shows in a
## menu, over a button, or while browsing the prizes.
func _show_pointer() -> void:
	if view != "line" and view != "going":
		return
	var wanted := Input.MOUSE_MODE_HIDDEN
	if menu != "" or browsing() or get_viewport().gui_get_hovered_control() is BaseButton:
		wanted = Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != wanted:
		Input.mouse_mode = wanted


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if view == "line":
			thrower.point_at(to_board(event.position))
		elif view == "roam" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			player.turn(event.relative)
	elif event is InputEventMouseButton:
		if view == "roam":
			if event.pressed and menu == "":
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			thrower.cancel()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and can_throw():
				thrower.point_at(to_board(event.position))
				thrower.press()
			elif not event.pressed and thrower.holding:
				launch(thrower.release())
	elif event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.keycode
		if key == KEY_H:
			toggle_guide()
		elif key == KEY_M:
			toggle_mute()
		elif key == KEY_N:
			new_run()
		elif menu != "":
			if key == KEY_SPACE:
				leave_menu()
			elif key in [KEY_E, KEY_ESCAPE] and menu == "guide":
				_close_guide()
			elif key in [KEY_E, KEY_ESCAPE] and menu not in ["title", "over"]:
				close_menu()
			elif menu == "swap" and key >= KEY_1 and key <= KEY_3:
				swap_part(key - KEY_1)
			elif menu == "bar" and key >= KEY_1 and key <= KEY_6:
				buy_drink(key - KEY_1)
			elif menu == "darts" and key >= KEY_1 and key <= KEY_9:
				pick_dart(key - KEY_1)
			elif menu == "darts" and key in [KEY_Z, KEY_X, KEY_C]:
				reroll_parts([KEY_Z, KEY_X, KEY_C].find(key))
		elif key == KEY_E:
			interact()
		elif key == KEY_B:
			pay_for_darts()
		elif key == KEY_F:
			hud.callout("Fire: " + tavern.next_fire(), "combo")
		elif key == KEY_G:
			hud.callout("Walls: " + tavern.next_walls(), "combo")
		elif key == KEY_C:
			hud.callout("Cat: " + pub.next_cat(), "combo")
		elif key == KEY_V:
			prize_board.style = (prize_board.style + 1) % Balloon.STYLES.size()
			prize_board.set_prizes(prizes)
			hud.callout("Balloons: " + Balloon.STYLES[prize_board.style], "combo")
		elif key == KEY_H:
			hud.callout("Hand: " + hand.next_hand(), "combo")
		elif key == KEY_Q:
			step_back()
		elif key == KEY_ESCAPE:
			if thrower.holding:
				thrower.cancel()
			elif view == "line":
				step_back()
			else:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## False in a menu, once the game is over, and while a dart is in the air or
## the board is about to be cleared.
func can_throw() -> bool:
	var ready: bool = prize_darts > 0 and not started() if spot == "prizes" else state.status == "playing"
	return view == "line" and menu == "" and ready and flight.is_empty() and not _after.is_valid()


## Fresh parts on the wall, for every row.
func _roll_offers() -> void:
	for slot in Upgrades.PART_SLOTS:
		offers[slot] = Upgrades.roll_parts(slot, parts_owned, offers.get(slot, []))


## Pay for three others in one row.
func reroll_parts(row: int) -> void:
	if menu != "darts" or started() or gold < Upgrades.REROLL:
		return
	gold -= Upgrades.REROLL
	var slot: String = Upgrades.PART_SLOTS[row]
	offers[slot] = Upgrades.roll_parts(slot, parts_owned, offers[slot])
	sfx.play("buy")
	prepare_stage()


## The `i`th part on the wall, counted row by row: bought if it is not yours, and
## fitted to your dart.
func pick_dart(i: int) -> void:
	var shown := []
	for slot in Upgrades.PART_SLOTS:
		shown.append_array(offers[slot])
	if started() or i >= shown.size():
		return
	var id: String = shown[i]
	var part: Dictionary = Upgrades.PARTS[id]
	if id not in parts_owned:
		if gold < part.price:
			return
		gold -= part.price
		parts_owned.append(id)
		sfx.play("buy")
	build[part.slot] = id
	prepare_stage()


## Step one row of your dart on to the next part you have for it.
func cycle_part(row: int) -> void:
	if started():
		return
	var slot: String = Upgrades.PART_SLOTS[row]
	var mine: Array = [Upgrades.PLAIN[slot]] + parts_owned.filter(func(id): return Upgrades.PARTS[id].slot == slot)
	var next: String = mine[(mine.find(build.get(slot, Upgrades.PLAIN[slot])) + 1) % mine.size()]
	if next == Upgrades.PLAIN[slot]:
		build.erase(slot)
	else:
		build[slot] = next
	prepare_stage()


## One glass a game.
func buy_drink(i: int) -> void:
	var ids := Drinks.DRINKS.keys()
	if menu != "bar" or started() or drink != "" or i >= ids.size() or gold < Drinks.DRINKS[ids[i]].price:
		return
	gold -= Drinks.DRINKS[ids[i]].price
	drink = ids[i]
	sfx.play("buy")
	menu = "pour"
	_pouring = drink
	bar.pour(drink)
	prepare_stage()
	if Drinks.STATES.has(state.drunk):
		hud.callout("%s. Steady now..." % Drinks.STATES[state.drunk], "bad")


## A drink lasts for the game, so the prize board is thrown at without it.
func _hand_here() -> Dictionary:
	if spot == "prizes":
		var mods := Upgrades.mods_for(owned, build)
		return {"sway": mods.sway, "scatter": mods.scatter, "hold_time": mods.hold_time}
	return Rules.hand_mods(state)


## `impact` is where the dart will land, in millimetres from the bull or the
## middle of the prize board.
func launch(impact: Vector2) -> void:
	if spot != "prizes":
		impact = Board.settle(impact, geometry)
	hand.flick()
	sfx.play("throw")
	var dart := Dart.create(build, owned)
	var target: Node3D = prize_board if spot == "prizes" else board
	var depth: float = prize_board.surface_z(prizes, impact.x, impact.y) if spot == "prizes" \
		else board.surface_z(impact.x, impact.y)
	# From the hand: a little right of and below the eye.
	var from := _line_at() + target.global_basis.orthonormalized() * Vector3(0.09, -0.14, -0.55)
	var to := target.to_global(Vector3(impact.x * 0.001, impact.y * 0.001, depth))  # where it goes in
	add_child(dart)
	dart.position = from
	flight = {"dart": dart, "from": from, "to": to, "impact": impact, "t": 0.0, "spot": spot, "turn": target.rotation.y}


func _on_arc(t: float) -> Vector3:
	var point: Vector3 = flight.from.lerp(flight.to, t)
	point.y += sin(t * PI) * 0.09
	return point


func _fly(delta: float) -> void:
	if flight.is_empty():
		return
	flight.t = minf(1.0, flight.t + delta / FLIGHT_TIME)
	var dart: Node3D = flight.dart
	dart.position = _on_arc(flight.t)
	if flight.t < 1.0:
		dart.look_at(_on_arc(minf(1.0, flight.t + 0.04)))
		return
	var impact: Vector2 = flight.impact
	var prize: bool = flight.spot == "prizes"
	# Rest at a slight angle so the barrel stays visible from the line.
	dart.basis = Basis(Vector3.UP, flight.turn) * Basis.from_euler(
		Vector3(-0.28 - randf() * 0.12, (randf() - 0.5) * 0.25 - impact.x / 900.0, 0.0))
	# The point sinks in along the dart, so that it is seen to enter exactly
	# where it is scored, whatever the angle it rests at.
	dart.position = flight.to - dart.basis.z * SINK
	flight = {}
	if prize:
		dart.scale = Vector3.ONE * 2.0  # so it can be seen down the hallway
		prize_stuck.append(dart)
		land_prize(impact)
	else:
		stuck.append(dart)
		land(impact)


func land(impact: Vector2) -> void:
	var hit := Board.score_at(impact.x, impact.y, geometry)
	var first_dart := not started()
	var result := Rules.throw_dart(state, hit)
	gold += result.gold
	sfx.play("thud")
	_hop_charms(result, first_dart)
	hud.show_sum([{"text": "Doesn’t count", "label": Challenges.LIST[state.challenge].name, "kind": "bad"}]
		if result.voided else Sum.parts_of(result))
	board.set_flash(state.flash)
	if state.flash:
		hud.callout("The spot is lit: x4", "combo")
	if result.event:
		var fanned := " Heat x%s" % str(Heat.EVENTS[result.event]).trim_suffix(".0") if state.mods.heat else ""
		hud.callout("%s!%s" % [result.event, fanned], "mult")
		sfx.play("ton")
	if result.flashed:
		hud.callout("Flash x4!", "mult")
		sfx.play("ton")
	for order in result.orders:
		hud.callout("%s +%dg" % [order.name, order.gold], "mult")
		sfx.play("buy")

	if result.bust:
		sfx.play("bust")
		hud.callout("Bust!", "bust")
		if result.mercy:
			hud.callout("Barkeep’s mercy", "mult")
	else:
		if state.cricket:
			var marks := "%d %s" % [result.points, "marks" if result.points > 1 else "mark"]
			hud.callout(marks if result.points else "No mark", "mult" if result.points else "")
		else:
			var shout := str(result.points) if hit.value else "Miss"
			if hit.ring == "treble":
				shout = "Treble %d" % hit.number
			elif hit.ring == "double":
				shout = "Double %d" % hit.number
			hud.callout(shout, "mult" if hit.mult > 1 else "")
		if hit.ring in ["treble", "bull"]:
			sfx.play("treble")
		for award in result.awards:
			if award.name != result.event + "!":  # 180 has been shouted already
				hud.callout(award.name, "mult")
	if result.hat_trick:
		hud.callout("Hat Trick! +1 dart", "mult")
	if result.bounty:
		hud.callout("Bounty! +3 darts", "mult")
	if result.awards or result.hat_trick:
		sfx.play("ton")
	if result.gold:
		hud.callout("+%d gold" % result.gold, "mult")

	if state.status == "won":
		gold += result.clear_gold
		sfx.play("win")
		# A nine-darter is let play out before moving on.
		var nine := Heat.is_nine_darter(state.mode, state.thrown, true)
		_later(3.3 if nine else 1.3, _stage_won.bind(result.clear_gold))
	elif state.status == "lost":
		_later(1.3, _game_over)
	elif result.visit_over:
		_later(1.2, _next_visit)
	_show_big_finish(result)
	thrower.mods = _hand_here()
	_find_hint()
	refresh()


## Play the show for what has just landed, or say what is on for the next dart.
func _show_big_finish(result: Dictionary) -> void:
	if Heat.is_nine_darter(state.mode, state.thrown, state.status == "won"):
		hud.flourish.celebrate("Nine Darter")
		return
	if result.event in ["Big Fish", "Shanghai"]:
		hud.flourish.celebrate(result.event)
		return
	var words := []
	if state.status == "playing" and not result.visit_over and state.darts_left > 0:
		var before: Array = state.visit.map(func(d): return d.hit)
		var open := Heat.on_for(before, state.mods)
		for event in open:
			# Only beds that still count under tonight's challenge.
			var beds: Array = open[event].filter(func(bed):
				return not state.challenge or Challenges.counted(state.challenge, bed, before, state.last_number) == bed)
			if beds:
				words.append("%s ON: %s" % [event.to_upper(),
					" or ".join(beds.slice(0, 2).map(func(bed): return Checkout.bed_name(bed)))])
	if state.status == "playing" and Heat.nine_is_on(state.mode, state.thrown, state.score):
		words.append("NINE DARTER ON: %d left, %d darts" % [state.score, 9 - state.thrown])
	hud.flourish.tease("     ".join(words))


func _hop_charms(result: Dictionary, first_dart: bool) -> void:
	if first_dart:
		charms.jump("headStart")
		charms.jump("spareDarts")
	if result.mercy:
		charms.jump("softLanding")
	if state.status == "won" and state.double_out and result.hit.mult == 3:
		charms.jump("masterKey")
	if result.gold > 0:
		charms.jump("coinPurse")
	if "Heavy Purse" in result.sources:
		charms.jump("heavyPurse")


func _later(seconds: float, what: Callable) -> void:
	_wait = seconds
	_after = what


func _next_visit() -> void:
	clear_darts()
	Rules.end_visit(state)
	board.set_flash({})
	hud.flourish.tease("NINE DARTER ON: %d left, %d darts" % [state.score, 9 - state.thrown]
		if Heat.nine_is_on(state.mode, state.thrown, state.score) else "")
	thrower.mods = _hand_here()
	_find_hint()
	refresh()


func _stage_won(clear_gold: int) -> void:
	if stage_index == Config.STAGES.size() - 1:
		_show_screen("over", "Champion of the coast!",
			["You cleared all five games.", "Gold left in your purse: %d." % gold], "New run")
		return
	stage_index += 1
	orders = Orders.roll_orders()
	drunk = state.drunk
	drink = ""
	_roll_offers()
	step_back()
	prepare_stage()
	hud.callout("Game won +%d gold" % clear_gold, "mult")
	hud.callout("Next: %s, %d darts%s" % [_mode_title(), state.budget, ", double out" if state.double_out else ""])
	if state.challenge:
		var rule: Dictionary = Challenges.LIST[state.challenge]
		hud.callout("%s: %s" % [rule.name, rule.text], "bad")


func _game_over() -> void:
	var unit := "marks" if state.cricket else "points"
	_show_screen("over", "Last orders!", ["Out of darts with %d %s to go." % [state.score, unit],
		"You reached game %d of %d." % [stage_index + 1, Config.STAGES.size()]], "Try again")


## A dart in the prize board: you keep what you hit.
func land_prize(impact: Vector2) -> void:
	sfx.play("thud")
	prize_darts -= 1
	var peg := Prizes.peg_at(prizes, impact.x, impact.y)
	var hidden: bool = peg >= 0 and prizes[peg].mystery
	var won := Prizes.throw_at(prizes, impact.x, impact.y)
	if won.id:
		var u := Prizes.upgrade(won.id)
		sfx.play("win")
		if hidden:
			hud.callout("The black balloon held %s!" % u.name, "mult")
		match Loadout.win(owned, won.id):
			"levelled":
				hud.callout("%s is now level %d!" % [u.name, owned[won.id]], "mult")
			"full":
				offered = won.id
				menu = "swap"
				thrower.cancel()
			_:
				hud.callout("You won %s!" % u.name, "mult")
	else:
		gold += won.gold
		hud.callout("No prize · +%d gold back" % won.gold, "")
	prize_board.set_prizes(prizes)
	if prize_darts == 0:
		_later(1.2, _restock)
	prepare_stage_keeping_the_stall()


func _part(id: String, level: int) -> Dictionary:
	var u := Prizes.upgrade(id)
	return {"id": id, "name": u.name, "text": u.text, "level": level, "max": u.max,
		"slot": Loadout.NAMES[Loadout.slot_of(id)]}


## Put the offered part where the `i`th fitted one of its kind was.
func swap_part(i: int) -> void:
	if menu != "swap":
		return
	var held := Loadout.fitted(owned, Loadout.slot_of(offered))
	if i >= held.size():
		return
	Loadout.swap(owned, held[i], offered)
	hud.callout("Fitted %s" % Prizes.upgrade(offered).name, "mult")
	sfx.play("buy")
	Prizes.refill(prizes, owned)
	prize_board.set_prizes(prizes)
	close_menu()
	prepare_stage_keeping_the_stall()


## New prizes go up on the empty pegs before the next set.
func _restock() -> void:
	_clear(prize_stuck)
	Prizes.refill(prizes, owned)
	prize_board.set_prizes(prizes)
	refresh()


## Screen position -> millimetres on the face of the board being thrown at.
func to_board(screen: Vector2) -> Vector2:
	var target: Node3D = prize_board if spot == "prizes" else board
	var origin := target.to_local(camera.project_ray_origin(screen))
	var direction := target.global_basis.inverse() * camera.project_ray_normal(screen)
	var face := 0.022 if spot == "prizes" else FACE_Z
	var point := origin + direction * ((face - origin.z) / direction.z)
	return Vector2(point.x, point.y) * 1000.0


func to_screen(mm: Vector2) -> Vector2:
	var target: Node3D = prize_board if spot == "prizes" else board
	var face := 0.022 if spot == "prizes" else FACE_Z
	return camera.unproject_position(target.to_global(Vector3(mm.x * 0.001, mm.y * 0.001, face)))


func _draw_reticle() -> void:
	if not can_throw() or browsing():
		return
	var at := to_screen(thrower.aim + thrower.wobble)
	var colour: Color = Hud.DANGER if thrower.tired() else Hud.GOLD if thrower.focused() else Hud.TEXT
	for arm in [Rect2(-1, -12, 2, 7), Rect2(-1, 5, 2, 7), Rect2(-12, -1, 7, 2), Rect2(5, -1, 7, 2), Rect2(-1, -1, 2, 2)]:
		_reticle.draw_rect(Rect2(at + arm.position, arm.size).grow(1.0), Hud.VOID)
		_reticle.draw_rect(Rect2(at + arm.position, arm.size), colour)
