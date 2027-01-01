## Walk the pub, step up to the line, play the five games, buy upgrades at the
## table and darts from the wall.
extends Node3D

const Config := preload("res://game/config.gd")
const Board := preload("res://game/board.gd")
const Rules := preload("res://game/rules.gd")
const Upgrades := preload("res://game/upgrades.gd")
const Checkout := preload("res://game/checkout.gd")
const Heat := preload("res://game/heat.gd")
const Orders := preload("res://game/orders.gd")
const Sum := preload("res://ui/sum.gd")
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
const FLIGHT_TIME := 0.42
const ROAM_FOV := 64.0
const CAT := Vector2(-2.08, 4.28)  # where it sleeps, as (x, z)
const PROMPTS := {"cat": "Pet the cat", "line": "Step up to the line", "upgrades": "Buy upgrades", "darts": "Look at the dart wall", "bar": "Order at the bar"}

var thrower := Thrower.new()
var stage_index := 0
var modes := []                # the type of each of the five games
var house := 0                 # tonight's flat bonus on every dart
var orders := []               # this game's gold orders
var hint := []                 # the finish on offer, as bed labels
var _hint_wanted := 0
var _hint_tasks := {}          # request number -> worker task
var owned := {}
var gold := 0
var state := {}
var geometry := {}
var offers := []
var reroll_cost := 3
var darts_owned := ["house"]
var equipped := "house"
var stuck: Array[Node3D] = []  # darts in the board this visit
var flight := {}               # the dart in the air, or empty
var menu := ""                 # "" | "title" | "over" | "upgrades" | "darts" | "bar"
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
	hud.buy_pressed.connect(buy)
	hud.reroll_pressed.connect(reroll)
	hud.dart_pressed.connect(pick_dart)
	hud.leave_pressed.connect(leave_menu)
	hud.mute_pressed.connect(toggle_mute)
	hud.restart_pressed.connect(new_run)
	new_run()
	_draw_dart_images()


## Small pictures of each dart for the dart wall, rendered once.
func _draw_dart_images() -> void:
	for id in Upgrades.DARTS:
		var viewport := SubViewport.new()
		viewport.own_world_3d = true
		viewport.transparent_bg = true
		viewport.size = Vector2i(95, 21)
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
		viewport.add_child(Dart.create(id))
		hud.dart_images[id] = viewport.get_texture()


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


func new_run() -> void:
	stage_index = 0
	modes = Config.roll_modes()
	house = Heat.roll_house_bonus()
	orders = Orders.roll_orders()
	owned = {}
	gold = 0
	offers = Upgrades.roll_shop(owned)
	reroll_cost = 3
	darts_owned = ["house"]
	equipped = "house"
	view = "roam"
	blend = 0.0
	player.reset()
	hud.clear_callouts()
	prepare_stage()
	_place_camera()
	_show_screen("title", "Last Orders: 501", [
		"Tonight: %s. Every dart gets +%d." % [", ".join(modes.map(func(m): return Config.MODES[m].title)), house],
		"Trebles, doubles and bulls build Heat, which multiplies your score. A miss puts it out.",
		"Walk with W A S D, look with the mouse, press E to use things.",
		"At the line: point to aim, hold to steady your hand, release to throw. Right-click cancels, E steps back.",
		"Upgrades and darts are on the right, the bar is on the left."], "Come in")


## Set up the game (also after buying, so upgrades apply before the first dart).
func prepare_stage() -> void:
	_after = Callable()
	if not flight.is_empty():
		flight.dart.queue_free()
		flight = {}
	clear_darts()
	# Buying something must not reroll the orders.
	state = Rules.new_stage(stage_index, owned, {"dart": equipped, "purse": gold,
		"mode": modes[stage_index], "house": house, "orders": Orders.fresh(orders)})
	geometry = Board.geometry(state.mods)
	board.set_geometry(geometry)
	hud.show_sum([])
	hand.set_dart(equipped)
	thrower.cancel()
	thrower.mods = Rules.hand_mods(state)
	_find_hint()
	refresh()


## The finish search can take most of a second, so it runs beside the game.
func _find_hint() -> void:
	hint = []
	_hint_wanted += 1
	if state.status != "playing":
		return
	var wanted := _hint_wanted
	var snapshot := state.duplicate(true)
	_hint_tasks[wanted] = WorkerThreadPool.add_task(func():
		var found := Checkout.suggest(snapshot).map(func(b): return b.label)
		_hint_found.call_deferred(wanted, found))


func _hint_found(wanted: int, found: Array) -> void:
	if _hint_tasks.has(wanted):
		WorkerThreadPool.wait_for_task_completion(_hint_tasks[wanted])
		_hint_tasks.erase(wanted)
	if wanted == _hint_wanted:  # otherwise another dart has gone since
		hint = found
		hud.set_hint(_hint_text())


func _hint_text() -> String:
	return "Finish: " + " ".join(hint) if hint else "Hold to aim, release to throw"


func _exit_tree() -> void:
	for task in _hint_tasks.values():
		WorkerThreadPool.wait_for_task_completion(task)
	_hint_tasks.clear()


func clear_darts() -> void:
	for dart in stuck:
		dart.queue_free()
	stuck.clear()


func refresh() -> void:
	var stage: Dictionary = Config.STAGES[stage_index]
	var cricket: bool = not state.cricket.is_empty()
	var visit: Array = state.visit.map(func(d):
		if cricket:
			return "%s -%d" % [d.hit.label, d.points] if d.points else d.hit.label
		return "%s +%d" % [d.hit.label, d.points] if d.points != d.hit.value else d.hit.label)
	var rule := "close 15-20 and bull" if cricket else "double out" if state.double_out else "straight out"
	hud.render({
		"stage": "%d/%d %s" % [stage_index + 1, Config.STAGES.size(), stage.name],
		"score": "%d marks" % state.score if cricket else str(state.score),
		"darts": "%d darts - %s" % [state.darts_left, rule],
		"gold": gold, "owned": owned, "visit": visit, "hint": _hint_text(),
		"heat": state.heat, "streak": state.streak, "house": state.house, "orders": state.orders,
	})
	hud.set_view(view == "line")
	hud.set_muted(sfx.muted)
	var thrown: int = state.budget - state.darts_left
	var turn := maxi(1, ceili(thrown / 3.0) + (0 if state.visit.size() else 1))
	chalkboard.draw("%s - %d/%d" % [_mode_title().to_upper(), stage_index + 1, Config.STAGES.size()], state.score, turn,
		state.darts_left, state.double_out, state.cricket)
	match menu:
		"upgrades":
			hud.show_shop(gold, offers, owned, reroll_cost, started())
		"darts":
			hud.show_darts(gold, darts_owned, equipped, started())
		"bar":
			hud.show_bar()
		"":
			hud.close_overlay()


func _show_screen(name: String, title: String, lines: Array, action: String) -> void:
	menu = name
	thrower.cancel()
	hud.set_prompt("")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_screen(title, lines, action)


## Space, or the panel's main button.
func leave_menu() -> void:
	if menu == "over":
		new_run()
	elif menu != "":
		close_menu()


func toggle_mute() -> void:
	hud.set_muted(sfx.toggle_mute())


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
			"line":
				view = "going"
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			"upgrades", "darts", "bar":
				menu = nearest()
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				refresh()


func close_menu() -> void:
	menu = ""
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if view == "roam" else Input.MOUSE_MODE_VISIBLE
	refresh()


func step_back() -> void:
	if view != "line" or not flight.is_empty() or _after.is_valid():
		return
	thrower.cancel()
	view = "returning"
	# Come back facing the board, just behind the line.
	player.position = Vector3(0.0, Player.EYE, THROW_DISTANCE + 0.3)
	player.yaw = 0.0
	player.pitch = -0.02
	refresh()


func _place_camera() -> void:
	var t := smoothstep(0.0, 1.0, blend)
	camera.position = player.position.lerp(Vector3(0.0, BULL_HEIGHT, THROW_DISTANCE), t)
	camera.rotation = Vector3(player.pitch * (1.0 - t), wrapf(player.yaw, -PI, PI) * (1.0 - t), 0.0)
	# At the line, the same narrow view as the web version: about a metre of wall.
	camera.fov = lerpf(ROAM_FOV, rad_to_deg(2.0 * atan(0.98 / 2.0 / THROW_DISTANCE)), t)
	# A little brighter while walking, moodier at the line.
	_environment.ambient_light_energy = lerpf(0.4, 0.25, blend)
	# Finer lines at the line, so the board's tiles stay readable.
	_retro.set_shader_parameter("jump", lerpf(0.018, 0.004, blend))
	_retro.set_shader_parameter("strength", lerpf(0.55, 0.75, blend))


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
			if not started():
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
	_move(delta)
	thrower.update(delta)
	_fly(delta)
	_time += delta
	tavern.animate(_time)
	details.animate(_time)
	pub.animate(_time, player.position)
	village.visible = view != "line"  # no windows in sight from the line
	if village.visible:
		village.animate(_time)
	hand.visible = view == "line"
	hand.update(delta, thrower.aim, thrower.wobble, thrower.holding, state.darts_left > 0)
	if _after.is_valid():
		_wait -= delta
		if _wait <= 0.0:
			var next := _after
			_after = Callable()
			next.call()
	_reticle.queue_redraw()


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
		if key == KEY_M:
			toggle_mute()
		elif key == KEY_N:
			new_run()
		elif menu != "":
			if key == KEY_SPACE:
				leave_menu()
			elif key in [KEY_E, KEY_ESCAPE] and menu not in ["title", "over"]:
				close_menu()
			elif menu == "upgrades" and key == KEY_R:
				reroll()
			elif menu == "upgrades" and key >= KEY_1 and key <= KEY_3:
				buy(key - KEY_1)
			elif menu == "darts" and key >= KEY_1 and key <= KEY_7:
				pick_dart(key - KEY_1)
		elif key == KEY_E:
			interact()
		elif key == KEY_F:
			hud.callout("Fire: " + tavern.next_fire(), "combo")
		elif key == KEY_G:
			hud.callout("Walls: " + tavern.next_walls(), "combo")
		elif key == KEY_C:
			hud.callout("Cat: " + pub.next_cat(), "combo")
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
	return view == "line" and menu == "" and state.status == "playing" and flight.is_empty() and not _after.is_valid()


func buy(i: int) -> void:
	if started() or i >= offers.size() or offers[i].is_empty() or gold < offers[i].cost:
		return
	gold -= offers[i].cost
	owned[offers[i].id] = owned.get(offers[i].id, 0) + 1
	offers[i] = {}
	sfx.play("buy")
	prepare_stage()


func reroll() -> void:
	if started() or gold < reroll_cost:
		return
	gold -= reroll_cost
	reroll_cost += 2
	offers = Upgrades.roll_shop(owned)
	prepare_stage()


## Buy the dart if it is not yours yet, and take it in hand.
func pick_dart(i: int) -> void:
	var ids := Upgrades.DARTS.keys()
	if started() or i >= ids.size():
		return
	var id: String = ids[i]
	if id not in darts_owned:
		if gold < Upgrades.DARTS[id].price:
			return
		gold -= Upgrades.DARTS[id].price
		darts_owned.append(id)
		sfx.play("buy")
	equipped = id
	prepare_stage()


## `impact` is where the dart will land, in millimetres from the bull.
func launch(impact: Vector2) -> void:
	hand.flick()
	sfx.play("throw")
	var dart := Dart.create(equipped)
	var from := Vector3(0.09, BULL_HEIGHT - 0.14, THROW_DISTANCE - 0.55)
	var to := Vector3(impact.x * 0.001, BULL_HEIGHT + impact.y * 0.001,
		board.surface_z(impact.x, impact.y) - 0.004)  # the point sinks in a little
	add_child(dart)
	dart.position = from
	flight = {"dart": dart, "from": from, "to": to, "impact": impact, "t": 0.0}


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
	flight = {}
	# Rest at a slight angle so the barrel stays visible from the line.
	dart.rotation = Vector3(-0.28 - randf() * 0.12, (randf() - 0.5) * 0.25 - impact.x / 900.0, 0.0)
	stuck.append(dart)
	land(impact)


func land(impact: Vector2) -> void:
	var hit := Board.score_at(impact.x, impact.y, geometry)
	var result := Rules.throw_dart(state, hit)
	gold += result.gold
	sfx.play("thud")
	hud.show_sum(Sum.parts_of(result))
	board.set_flash(state.flash)
	if state.flash:
		hud.callout("The spot is lit: x4", "combo")
	if result.event:
		hud.callout("%s! Heat x%s" % [result.event, str(Heat.EVENTS[result.event]).trim_suffix(".0")], "mult")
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
		_later(1.3, _stage_won.bind(result.clear_gold))
	elif state.status == "lost":
		_later(1.3, _game_over)
	elif result.visit_over:
		_later(1.2, _next_visit)
	thrower.mods = Rules.hand_mods(state)
	_find_hint()
	refresh()


func _later(seconds: float, what: Callable) -> void:
	_wait = seconds
	_after = what


func _next_visit() -> void:
	clear_darts()
	Rules.end_visit(state)
	board.set_flash({})
	thrower.mods = Rules.hand_mods(state)
	_find_hint()
	refresh()


func _stage_won(clear_gold: int) -> void:
	if stage_index == Config.STAGES.size() - 1:
		_show_screen("over", "Champion of the coast!",
			["You cleared all five games.", "Gold left in your purse: %d." % gold], "New run")
		return
	stage_index += 1
	orders = Orders.roll_orders()
	offers = Upgrades.roll_shop(owned)
	reroll_cost = 3
	step_back()
	prepare_stage()
	hud.callout("Game won +%d gold" % clear_gold, "mult")
	hud.callout("Next: %s, %d darts%s" % [_mode_title(), state.budget, ", double out" if state.double_out else ""])


func _game_over() -> void:
	var unit := "marks" if state.cricket else "points"
	_show_screen("over", "Last orders!", ["Out of darts with %d %s to go." % [state.score, unit],
		"You reached game %d of %d." % [stage_index + 1, Config.STAGES.size()]], "Try again")


## Screen position -> millimetres on the face of the board.
func to_board(screen: Vector2) -> Vector2:
	var origin := camera.project_ray_origin(screen)
	var direction := camera.project_ray_normal(screen)
	var point := origin + direction * ((FACE_Z - origin.z) / direction.z)
	return Vector2(point.x, point.y - BULL_HEIGHT) * 1000.0


func to_screen(mm: Vector2) -> Vector2:
	return camera.unproject_position(Vector3(mm.x * 0.001, BULL_HEIGHT + mm.y * 0.001, FACE_Z))


func _draw_reticle() -> void:
	if not can_throw():
		return
	var at := to_screen(thrower.aim + thrower.wobble)
	var colour: Color = Hud.DANGER if thrower.tired() else Hud.GOLD if thrower.focused() else Hud.TEXT
	for arm in [Rect2(-1, -12, 2, 7), Rect2(-1, 5, 2, 7), Rect2(-12, -1, 7, 2), Rect2(5, -1, 7, 2), Rect2(-1, -1, 2, 2)]:
		_reticle.draw_rect(Rect2(at + arm.position, arm.size).grow(1.0), Hud.VOID)
		_reticle.draw_rect(Rect2(at + arm.position, arm.size), colour)
