extends "res://src/world/bazaar.gd"

const Home = preload("res://src/persistence/hideout.gd")
const SERVICES = ["STASH", "RAID BOARD", "TRAINING", "MARKET"]
var good := 0
var home
var body = preload("res://src/player/controller.gd").new()
var camera = Camera3D.new()
var overlay = Control.new()
var station := -1
var menu := -1
var kit := 2
var med := false
var message := ""
var foot = preload("res://src/player/foley.gd").new()
var stride := 0.0

var targets: Array = []
var pointer = Vector2.INF


func _ready():
	var folder = OS.get_environment("DEAD_AIR_TEST_DIR")
	home = Home.new(folder if not folder.is_empty() else "user://")
	message = home.notice
	seed(111)
	build(camera, Type.TITLE)
	populate(home.market)
	randomize()
	camera.fov = home.fov
	put(self, body, Vector3(0, 1, 10.6))
	body.profile = preload("res://data/profiles/movement.tres")
	body.hitbox = solid(body, Vector3(0.75, 1.8, 0.75))
	put(body, camera, Vector3.UP * 0.67)
	add_child(foot)
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_paint)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(dt):
	if menu >= 0:
		return
	tick(dt, body.position)
	body.interacting = true
	body.step(dt, false)
	stride += body.velocity.length() * dt * 1.65
	foot.walk(stride, body)
	camera.position.y = body.HEIGHTS[body.stance] - 1.13 + 0.014 * sin(stride * 2)
	station = -1
	for i in 3:
		if body.position.distance_to(cabins[i] + Vector3(0, 1, 2.8)) < 2.65:
			station = i
	for i in merchants.size():
		if body.position.distance_to(STALLS[i] + Vector3.UP) < 2.45:
			station = 3
			good = i
	overlay.queue_redraw()


func menu_scale():
	return minf(1, minf(overlay.size.x / 790, overlay.size.y / 610))


func _input(e):
	if menu >= 0 and e is InputEventMouse:
		pointer = (e.position - overlay.size / 2) / menu_scale()
		overlay.queue_redraw()
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			for target in targets:
				if target[0].has_point(pointer):
					var command = InputEventAction.new()
					command.action = target[1]
					command.pressed = true
					_input(command)
					break
		return
	if e.is_action_pressed("ui_cancel"):
		menu = 4 if menu < 0 else -1
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu >= 0 else Input.MOUSE_MODE_CAPTURED
		overlay.queue_redraw()
		return
	if menu < 0:
		if e is InputEventMouseMotion:
			body.rotate_y(-e.relative.x * 0.0018 * home.sensitivity)
			camera.rotation.x = clampf(
				camera.rotation.x - e.relative.y * 0.0018 * home.sensitivity, -1.45, 1.45
			)
		if e.is_action_pressed("interact") and station >= 0:
			menu = station
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			message = ""
			overlay.queue_redraw()
		elif e.is_action_pressed("jump"):
			body.handle_action(e)
		return
	if menu == 0 and e.is_action_pressed("interact"):
		message = "Pack upgraded" if home.upgrade() else "Upgrade unavailable"
	elif menu == 1:
		for i in 3:
			if e.is_action_pressed("weapon_%d" % (i + 1)):
				kit = i
				message = ""
		if e.is_action_pressed("medkit"):
			med = not med
			message = ""
		if e.is_action_pressed("interact"):
			if home.deploy(kit, med):
				get_tree().set_meta("deployment", home)
				get_tree().change_scene_to_file("res://main.tscn")
				return
			message = home.notice if home.notice else "Insufficient supplies"
	elif menu == 2 and e.is_action_pressed("interact"):
		get_tree().change_scene_to_file("res://main.tscn")
		return
	elif menu == 3:
		for i in home.market.open_count():
			if e.is_action_pressed("weapon_%d" % (i + 1)):
				good = i
				message = ""
		var buy = e.is_action_pressed("home")
		if buy or e.is_action_pressed("interact"):
			if home.trade(good, buy):
				message = "Purchased" if buy else "Sold to village"
				refresh_stock(home.market)
			else:
				message = home.notice if home.notice else "Check stock and available funds"
	elif menu == 4 and e.is_action_pressed("interact"):
		get_tree().quit()
	overlay.queue_redraw()


func line(x, y, t, points = 19, tint = Type.PAPER, font = Type.BODY):
	if font == Type.TITLE:
		t = t.to_upper()
		overlay.draw_string_outline(
			font, Vector2(x, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 3, Color(Type.MINT, .09)
		)
	overlay.draw_string(font, Vector2(x, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, points, tint)


func data(x, y, t, tint = Type.QUIET):
	line(x, y, t, 14, tint, Type.DATA)


func keycap(x, y, text, caption, active = true):
	var w = maxi(26, text.length() * 10 + 10)
	var color = Type.MINT if active else Type.QUIET
	if menu >= 0:
		var actions = {
			"1": "weapon_1",
			"2": "weapon_2",
			"3": "weapon_3",
			"E": "interact",
			"ESC": "ui_cancel",
			"H": "medkit",
			"B": "home"
		}
		var width = Type.BODY.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var hit = Rect2(x - 4, y - 23, w + width + 20, 34)
		if text.is_valid_int():
			hit = Rect2(-344, y - 32, 688, 54)
		targets.append([hit, actions[text]])
		if hit.has_point(pointer):
			overlay.draw_rect(hit, Color(Type.MINT, .11))
			overlay.draw_rect(hit, Type.MINT, false)
			color = Type.MINT
	overlay.draw_rect(Rect2(x, y - 19, w, 26), color, active)
	data(x + 8, y, text, Type.PANEL if active else color)
	line(x + w + 10, y + 1, caption, 18, Type.PAPER if active else Type.QUIET)


func strip(y, selected):
	var tint = Type.MINT if selected else Type.QUIET
	overlay.draw_rect(Rect2(-344, y, 688, 54), Color(tint, .13 if selected else .047))
	if selected:
		overlay.draw_rect(Rect2(-344, y, 3, 54), Type.MINT)


func _paint():
	targets.clear()
	var center = overlay.size / 2
	var market = home.market
	var s = market.state
	if menu < 0:
		overlay.draw_circle(center, 2, Type.PAPER)
		overlay.draw_rect(Rect2(24, 23, 278, 73), Type.PANEL)
		overlay.draw_rect(Rect2(24, 23, 3, 73), Type.MINT)
		line(41, 53, "Pinefall", 23, Type.PAPER, Type.TITLE)
		data(140, 52, market.STAGES[market.stage()].to_upper(), Type.MINT)
		data(
			41,
			80,
			(
				"DAY %02d    %d GUEST%s    %d CR"
				% [s.days + 1, s.visitors, "S" if s.visitors != 1 else "", s.wallet]
			)
		)
		var y = overlay.size.y - 46
		if station >= 0:
			overlay.draw_rect(Rect2(center.x - 122, y - 30, 244, 48), Type.PANEL)
			keycap(center.x - 101, y, "E", "Open " + SERVICES[station].to_lower())
		else:
			overlay.draw_rect(Rect2(center.x - 216, y - 30, 432, 48), Type.PANEL)
			keycap(center.x - 193, y, "WASD", "Move", false)
			keycap(center.x - 45, y, "E", "Interact")
			keycap(center.x + 87, y, "ESC", "Pause", false)
		return
	overlay.draw_rect(Rect2(Vector2.ZERO, overlay.size), Color("03090399"))
	var scale_ui = menu_scale()
	overlay.draw_set_transform(center, 0, Vector2.ONE * scale_ui)
	Type.panel(overlay, Rect2(-378, -282, 756, 564))
	data(-344, -243, "PINEFALL    /    DAY %02d" % (s.days + 1), Type.MINT)
	line(
		-345,
		-198,
		["Personal stash", "Rail Depot", "Practice range", "Village market", "Paused"][menu],
		36,
		Type.PAPER,
		Type.TITLE
	)
	keycap(229, -234, "ESC", "Back", false)
	overlay.draw_rect(Rect2(-344, -175, 688, 1), Color("395937"))
	if menu == 0:
		data(-344, -138, "RAIDS   %d      EXTRACTED   %d" % [home.raids, home.wins])
		for i in 3:
			strip(-115 + i * 59, false)
			line(-325, -81 + i * 59, home.GOODS[i], 19)
			data(278, -82 + i * 59, "%03d" % home.stock[i], Type.MINT)
		line(-344, 109, "Rucksack   ·   %d slots" % (4 + 2 * home.pack), 21, Type.PAPER, Type.TITLE)
		line(-344, 141, "Extracted supplies are stored here automatically.")
		if home.pack < 3:
			keycap(-344, 206, "E", "Add two slots for %d circuits" % (home.pack + 2))
		else:
			data(-344, 206, "FULLY UPGRADED", Type.MINT)
	elif menu == 1:
		line(-344, -135, "Loot a marked case, then hold the green exit for three seconds.")
		data(-344, -96, "LOADOUT")
		data(194, -96, "SCRAP   %d OWNED" % home.stock[0])
		for i in 3:
			var y = -81 + i * 59
			strip(y, kit == i)
			Type.weapon_icon(
				overlay, Vector2(-116, y + 12), i, Type.MINT if kit == i else Type.QUIET
			)
			keycap(-326, y + 32, str(i + 1), home.KIT_NAMES[i], kit == i)
			data(22, y + 32, ["BOLT ACTION", "AUTOMATIC", "SIDEARM"][i])
			data(242, y + 32, "%d scrap" % home.COST[i] if i < 2 else "Free", GOLD)
		keycap(-344, 133, "H", "Medicine   ·   " + ("Packed" if med else "Leave at home"), med)
		data(212, 133, "%d AVAILABLE" % home.stock[2])
		line(-344, 172, "Pistol included. Death or abandonment forfeits your kit.", 16, Type.QUIET)
		keycap(-344, 214, "E", "Deploy")
	elif menu == 2:
		line(-344, -112, "Highrise, quick draw and long-range drills", 23)
		line(-344, -68, "Training uses separate equipment and saves.")
		keycap(-344, 203, "E", "Enter training")
	elif menu == 3:
		ledger(market)
	else:
		keycap(-344, -115, "E", "Quit game")
	if message:
		line(-344, 258, message, 16, GOLD)


func ledger(market):
	var s = market.state
	data(-344, -139, "REP  %d / 11   (%+d)" % [s.rep, s.rep - s.previous_rep])
	data(-86, -139, "TILL   %d CR" % s.till)
	data(146, -139, "WALLET   %d CR" % s.wallet, Type.MINT)
	for column in [[-326, "TRADER"], [-127, "RANK"], [24, "GOODS"], [170, "STOCK"], [271, "YOURS"]]:
		data(column[0], -96, column[1])
	for i in 3:
		var y = -81 + i * 59
		strip(y, i == good)
		if i >= market.open_count():
			line(-326, y + 33, market.NAMES[i], 17, Type.QUIET)
			line(-127, y + 33, "Closed until reputation %d" % (3 * i), 16, Type.QUIET)
			continue
		keycap(-326, y + 32, str(i + 1), market.NAMES[i], i == good)
		line(-127, y + 33, market.RANKS[market.rank(i)], 16)
		line(24, y + 33, home.GOODS[i])
		data(180, y + 32, str(s.goods[i]), Type.PAPER)
		data(285, y + 32, str(home.stock[i]), Type.MINT)
	keycap(-344, 130, "E", "Sell for %d cr" % market.price(good, false))
	keycap(-115, 130, "B", "Buy for %d cr" % market.price(good, true))
	overlay.draw_rect(Rect2(-344, 157, 688, 1), Color("395937"))
	line(
		-344,
		189,
		(
			"Caravan   ·   Visitors  %d      Sales  %d      Unserved  %d"
			% [s.visitors, s.sales, s.short]
		),
		17
	)
	data(
		-344,
		220,
		(
			"EXPORTS +%d    LOCAL +%d    WAGES −%d    UPKEEP −%d    HOMES %d"
			% [s.income, s.local_sales, s.payroll, s.expenses, s.households]
		)
	)
