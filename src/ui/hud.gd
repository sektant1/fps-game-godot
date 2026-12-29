extends Control
const RED = Color("ff503e")
const INK = Color("111125")
var type_display = FontVariation.new()
var type_readout = FontVariation.new()
var game: MatchState


func setup(session: MatchState):
	game = session
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	type_display.base_font = ThemeDB.fallback_font
	type_display.variation_transform = Transform2D(Vector2(0.73, 0), Vector2(0, 1), Vector2.ZERO)
	type_display.variation_embolden = 1.1
	type_readout.base_font = ThemeDB.fallback_font
	type_readout.spacing_glyph = 2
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


func label_at(p, t, size, color = Color.WHITE):
	draw_string(
		type_display if size > 30 else type_readout,
		p,
		t,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		size,
		color
	)


func _draw():
	var v = size
	var c = v / 2
	if game.zoom > 0.48:
		var mask = smoothstep(0.48, 0.86, game.zoom)
		draw_arc(c, 840, 0, TAU, 160, Color(0.025, 0.022, 0.06, mask), 1100)
		draw_circle(c, 285, Color(0.25, 0.9, 0.84, 0.45 * mask), false, 1.4)
	if game.zoom >= 0.86:
		draw_circle(c, 290, INK, false, 6)
		for i in 4:
			var d = Vector2.RIGHT.rotated(i * PI / 2)
			draw_line(c + d * 3, c + d * 288, INK, 1.5)
			for j in range(1, 9):
				var p = c + d * j * 15.59
				draw_line(p - d.orthogonal() * 4, p + d.orthogonal() * 4, INK, 2)
		draw_circle(c, 2, RED)
	if game.hit > 0:
		for i in 4:
			var axis = Vector2.RIGHT.rotated(PI * 0.25 + i * PI / 2)
			var tint = RED if game.kill_confirmed else Color.WHITE
			tint.a = smoothstep(0, 0.12, game.hit)
			draw_line(c + axis * 7, c + axis * 13, tint, 1.6)
	if game.hurt > 0:
		draw_rect(Rect2(Vector2.ZERO, v), Color(0.38, 0.04, 0.02, game.hurt * 0.67))
	if game.mode == MatchState.Mode.PLAYING:
		return
	draw_rect(Rect2(Vector2.ZERO, v), Color(0.016, 0.024, 0.027, 0.39))
	for i in 64:
		draw_rect(
			Rect2(i * 13, 0, 13, v.y), Color(0.018, 0.023, 0.022, 0.85 * (1 - smoothstep(8, 64, i)))
		)
	var rust = Color("d27747")
	var paper = Color("d7d4c4")
	label_at(
		Vector2(74, 158), "BN–09     /     88.7   MHz                          TX     06", 17, rust
	)
	if game.mode == MatchState.Mode.MENU:
		wordmark(Vector2(76, 195), 12.0, paper)
	else:
		var titles = {
			MatchState.Mode.PAUSED: "PAUSED",
			MatchState.Mode.COMPLETE: "TIME",
			MatchState.Mode.DEFEAT: "OFF AIR"
		}
		label_at(Vector2(72, 300), titles[game.mode], 108, paper)
	for i in 67:
		draw_rect(
			Rect2(76 + i * 8, 342, 1, 13 if i % 6 == 0 else 5), rust if i == 24 else Color("77776e")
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
		label_at(Vector2(76, 480), "[ LMB ]    RESET", 19, rust)
	else:
		label_at(
			Vector2(76, 424),
			"[ LMB ]    DEPLOY" if game.mode == MatchState.Mode.MENU else "[ LMB ]    RESUME",
			22,
			paper
		)
		if game.mode == MatchState.Mode.PAUSED:
			label_at(Vector2(76, 476), "[ M ]       EXIT TO MENU", 18, rust)
		else:
			label_at(
				Vector2(76, 480), "[ T ]    QUICK DRAW       [ L ]    DRIFT", 17, Color("a7a89e")
			)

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
					rust
				)
	else:
		label_at(Vector2(76, 548), game.record_text(), 17, paper)
	if game.mode == MatchState.Mode.PAUSED and not game.practice:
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
