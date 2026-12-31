extends Control
const Type = preload("res://src/ui/type.gd")
const RED = Color("ff503e")
const INK = Color("111125")
var type_display = FontVariation.new()
var type_readout = FontVariation.new()
var game: MatchState


func setup(session: MatchState):
	game = session
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	type_display.base_font = Type.TITLE
	type_readout.base_font = Type.BODY
	type_readout.spacing_glyph = 0
	type_readout.opentype_features = {
		TextServerManager.get_primary_interface().name_to_tag("tnum"): 1
	}


# Stencil master, in tenths of the cap height. Split bowls leave bridges.
func wordmark(origin, u, ink):
	var strokes = {
		"D": [[0, 0, 2, 10], [2, 0, 2, 2], [2, 8, 2, 2], [3.3, 1, 1.7, 8]],
		"E": [[0, 0, 2, 10], [2, 0, 3, 2], [2, 4, 2.3, 2], [2, 8, 3, 2]],
		"A": [[0, 1, 1.8, 9], [3.2, 1, 1.8, 9], [1, 0, 3, 2], [1.8, 5, 1.4, 1.7]],
		"I": [[0, 0, 2, 10]],
		"R": [[0, 0, 2, 10], [2, 0, 2, 1.9], [3.3, 1, 1.7, 3.6], [2, 4, 2, 1.6], [3, 5.6, 2, 4.4]]
	}
	for letter in "DEAD AIR":
		for rect in strokes.get(letter, []):
			draw_rect(
				Rect2(origin + Vector2(rect[0], rect[1]) * u, Vector2(rect[2], rect[3]) * u), ink
			)
		origin.x += u * (3 if letter in [" ", "I"] else 6)


func label_at(p, t, size, color = Type.PAPER):
	draw_string(
		type_display if size > 30 else type_readout,
		p,
		t,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		size + (2 if size < 20 else 0),
		color
	)


func _draw():
	var v = size
	var c = v / 2
	if game.hit > 0:
		for i in 4:
			var axis = Vector2.RIGHT.rotated(PI * 0.25 + i * PI / 2)
			var tint = RED if game.kill_confirmed else Color.WHITE
			tint.a = smoothstep(0, 0.12, game.hit)
			draw_line(c + axis * 7, c + axis * 13, tint, 1.6)
	if game.hurt > 0:
		draw_rect(Rect2(Vector2.ZERO, v), Color(0.38, 0.04, 0.02, game.hurt * 0.67))
	if game.mode == MatchState.Mode.PLAYING:
		if game.raid:
			_raid()
		elif game.operation.enabled:
			_operation()
		return
	draw_rect(Rect2(Vector2.ZERO, v), Color(0.016, 0.024, 0.027, 0.39))
	for i in 64:
		draw_rect(
			Rect2(i * 13, 0, 13, v.y), Color(0.018, 0.023, 0.022, 0.85 * (1 - smoothstep(8, 64, i)))
		)
	var accent = Type.MINT
	if game.mode in [MatchState.Mode.PAUSED, MatchState.Mode.MENU]:
		Type.panel(self, Rect2(702, 282, 548, 350))
	var paper = Type.PAPER
	label_at(
		Vector2(74, 158),
		"BN–09     /     88.7   MHz                          TX     06",
		17,
		accent
	)
	if game.mode == MatchState.Mode.MENU:
		wordmark(Vector2(76, 195), 12.0, paper)
	else:
		var titles = {
			MatchState.Mode.PAUSED: "PAUSED",
			MatchState.Mode.COMPLETE: "TIME" if game.practice else "EXTRACTED",
			MatchState.Mode.DEFEAT: "OFF AIR"
		}
		label_at(Vector2(72, 300), titles[game.mode], 108, paper)
	for i in 67:
		draw_rect(
			Rect2(76 + i * 8, 342, 1, 13 if i % 6 == 0 else 5),
			accent if i == 24 else Color("77776e")
		)
	if game.mode in [MatchState.Mode.COMPLETE, MatchState.Mode.DEFEAT]:
		label_at(
			Vector2(76, 412),
			(
				"%05.1f s      /      %02d KIA      /      %06d PTS"
				% [game.elapsed, game.kills, game.score]
			),
			21,
			paper
		)
		if game.operation.enabled:
			var op = game.operation
			var accuracy = roundi(100.0 * op.hits / maxi(1, op.shots))
			label_at(
				Vector2(76, 451),
				"%s    /    %d SHOTS    /    %d%% HIT" % [op.outcome, op.shots, accuracy],
				16,
				paper
			)
		if game.raid:
			label_at(Vector2(76, 452), game.raid.result, 17, paper)
		label_at(
			Vector2(76, 500),
			"[ LMB ]    RETURN TO VILLAGE" if game.raid else "[ LMB ]    RETURN TO MENU",
			19,
			accent
		)
	else:
		label_at(
			Vector2(76, 424),
			(
				"[ LMB ]    DEPLOY   /   HIGHRISE"
				if game.mode == MatchState.Mode.MENU
				else "[ LMB ]    RESUME"
			),
			22,
			paper
		)
		if game.mode == MatchState.Mode.PAUSED:
			label_at(
				Vector2(76, 476),
				"[ M ]       ABANDON RAID" if game.raid else "[ M ]       EXIT TO MENU",
				18,
				accent
			)
			label_at(Vector2(728, 327), "FIELD CONTROLS", 23, paper)
			var hints = [
				"WASD   MOVE      SHIFT   SPRINT",
				"Q / E   LEAN      CTRL / C   CROUCH",
				"Z   PRONE      SPACE   JUMP",
				"RMB   AIM      LMB   FIRE",
				"R   RELOAD      I   INSPECT",
				"F   LIGHT      L   LASER",
				"ALT   DASH      X   SLIDE / DIVE",
				"TAB   INVENTORY      1–3   EQUIP",
				"G   DROP      V   PICK UP"
			]
			for i in hints.size():
				label_at(Vector2(728, 368 + 32 * i), hints[i], 16, paper)
		else:
			label_at(Vector2(728, 327), "HIGHRISE   /   NIGHT SHIFT", 23, paper)
			for i in 4:
				var lines = [
					"Scout until your first shot.",
					"Clear 3 targets to unlock the rear exit.",
					"Stay for 6 or 9 to raise the payout.",
					"Extract before the 120 s trace ends."
				]
				label_at(Vector2(728, 372 + i * 32), lines[i], 15, paper)
			label_at(Vector2(76, 480), "[ T ]    QUICK DRAW       [ L ]    DRIFT", 17, Type.QUIET)

	if game.mode in [MatchState.Mode.MENU, MatchState.Mode.PAUSED]:
		label_at(
			Vector2(76, 548),
			(
				"[ ← → ]    SENS  %.1fx       [ ↑ ↓ ]    FOV  %d°"
				% [game.profile.sensitivity, game.profile.fov]
			),
			16,
			paper
		)
		if game.mode == MatchState.Mode.MENU:
			var records = game.profile.records
			var prefix = game.record_prefix
			var quick = records.get(prefix + "quick", 0) / 1000.0
			var drift = records.get(prefix + "drift", 0) / 1000.0
			var best = records.get(prefix + "combat", 0)
			if quick or drift or best:
				var q = "%.2fs" % quick if quick else "--"
				var d = "%.2fs" % drift if drift else "--"
				label_at(
					Vector2(76, 605),
					"BEST   %06d PTS    /    T  %s    /    L  %s" % [best, q, d],
					16,
					accent
				)
	else:
		label_at(Vector2(76, 548), game.record_text(), 17, paper)
	if game.mode == MatchState.Mode.MENU:
		label_at(Vector2(728, 552), "[ B ]    RETURN TO PINEFALL", 17, paper)
	if game.raid and game.mode == MatchState.Mode.PAUSED:
		label_at(
			Vector2(76, 605),
			game.raid.result if game.raid.result else "Abandoning forfeits cargo and kit.",
			16,
			accent
		)
	elif game.mode == MatchState.Mode.PAUSED and not game.practice:
		label_at(Vector2(76, 605), "[ F5 ]    SAVE RUN", 17, paper)
	elif game.mode == MatchState.Mode.MENU and not game.saved_run.is_empty():
		label_at(
			Vector2(76, 378),
			"[ F9 ]    CONTINUE    /    %06d PTS" % game.saved_run.score,
			16,
			paper
		)
	if game.profile.notice != "":
		label_at(Vector2(76, 660), game.profile.notice, 15, RED)


func adjust_settings(event: InputEvent) -> bool:
	var horizontal = (
		int(event.is_action_pressed("ui_right")) - int(event.is_action_pressed("ui_left"))
	)
	var vertical = int(event.is_action_pressed("ui_up")) - int(event.is_action_pressed("ui_down"))
	if horizontal == 0 and vertical == 0:
		return false
	game.profile.sensitivity = clampf(
		snappedf(game.profile.sensitivity + 0.1 * horizontal, 0.1), 0.1, 4
	)
	game.profile.fov = clampi(game.profile.fov + vertical, 65, 100)
	game.profile.save_settings()
	queue_redraw()
	return true


func _operation():
	var op = game.operation
	var tier = op.tier(game.kills)
	var cyan = Type.MINT
	var clock = ceili(op.remaining)
	var time = "%02d:%02d" % [floori(clock / 60.0), clock % 60] if op.started else "RECON"
	var tint = RED if clock <= 20 else cyan
	var status = "CLEAR   %d / 3     •     REAR EXIT LOCKED" % game.kills
	if tier > 0:
		status = "EVAC   %.1f m     /     +%d PTS" % [op.distance, op.BONUSES[tier]]
		if tier < 3:
			status += "    •    %d / %d" % [game.kills, (tier + 1) * op.GROUP]
	draw_rect(Rect2(20, 20, 406, 76), Color("071006dc"))
	draw_rect(Rect2(20, 20, 3, 76), tint)
	label_at(Vector2(38, 49), time, 18, tint)
	label_at(Vector2(154, 49), "HP %03d   /   %06d PTS" % [op.hp, game.score], 15)
	label_at(Vector2(38, 78), status, 14)
	if op.hold > 0:
		draw_rect(Rect2(20, 94, 406 * op.hold / op.HOLD, 4), cyan)
		label_at(size / 2 + Vector2(-70, 72), "EXTRACTING", 17, cyan)
	elif op.warning > 0 and is_instance_valid(op.shooter):
		var cam = get_viewport().get_camera_3d()
		var pos = cam.unproject_position(op.shooter.global_position)
		var side = (
			"LEFT" if pos.x < size.x * 0.42 else ("RIGHT" if pos.x > size.x * 0.58 else "CENTER")
		)
		if cam.is_position_behind(op.shooter.global_position):
			side = "REAR"
		draw_rect(Rect2(size.x / 2 - 158, 28, 316, 37), Color("360e10dc"))
		label_at(
			Vector2(size.x / 2 - 142, 53),
			"EXPOSED   /   " + side + "   •   COVER",
			15,
			Color("ff907a")
		)


func _raid():
	var raid = game.raid
	var secs = ceili(raid.clock)
	Type.panel(self, Rect2(24, 23, 307, 101))
	draw_rect(Rect2(24, 23, 3, 101), Type.MINT)
	draw_string(
		Type.TITLE, Vector2(41, 53), "RAIL DEPOT", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Type.PAPER
	)
	var clock_text = "%02d:%02d" % [floori(secs / 60.0), secs % 60]
	draw_string(
		Type.DATA,
		Vector2(251, 53),
		clock_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		18,
		Type.MINT if secs > 30 else RED
	)
	var values = (
		"HP %d    PACK %d/%d    MED %d"
		% [raid.hp, raid.count(), raid.capacity, int(raid.med) + raid.cargo[2]]
	)
	draw_string(Type.DATA, Vector2(41, 80), values, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Type.QUIET)
	var goal = (
		"Press E near a gold case to loot"
		if raid.count() == 0
		else "Evacuation    ·    %.0f m    ·    %s" % [raid.distance, raid.bearing.capitalize()]
	)
	label_at(Vector2(41, 107), goal, 16)
	var text = raid.prompt if raid.prompt else (raid.notice if raid.fade > 0 else "")
	if text:
		draw_rect(Rect2(size / 2 + Vector2(-146, 56), Vector2(292, 42)), Color("071006df"))
		label_at(size / 2 + Vector2(-125, 83), text, 17, Color("ffcb78"))
