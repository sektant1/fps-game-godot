extends "res://tests/support/game_test.gd"


func _initialize():
	run.call_deferred()


func ticks(count):
	for i in count:
		await physics_frame


func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var game = current_scene
	var op = game.session.operation
	press(game, "fire")
	await ticks(24)
	assert(not op.started and op.remaining == op.LIMIT)
	press(game, "fire")
	await ticks(500)
	assert(op.started and op.warning > 0)
	press(game, "inventory")
	var frozen = op.remaining
	await ticks(6)
	assert(op.remaining == frozen)
	press(game, "inventory")
	game.player.position.x = 3.8
	await ticks(6)
	assert(op.warning == 0)
	game.player.position.x = 0
	await ticks(165)
	assert(op.warning > 0)
	op.warning = 0.01
	await ticks(3)
	assert(not game.shots.is_empty())
	await ticks(55)
	for i in 3:
		game.session.award(false, false, false, 1)
	assert(op.tier(3) == 1 and op.tier(6) == 2 and op.tier(9) == 3)
	var base = game.session.score
	Input.action_press("move_back")
	for i in 240:
		await physics_frame
		if op.distance < 0.6:
			break
	Input.action_release("move_back")
	await ticks(220)
	assert(game.session.mode == MatchState.Mode.COMPLETE and game.session.score == base + 350)
	press(game, "fire")
	await scene_changed
	game = current_scene
	press(game, "fire")
	press(game, "fire")
	game.session.operation.remaining = 0.01
	await ticks(5)
	assert(game.session.mode == MatchState.Mode.DEFEAT)
	assert(game.session.operation.outcome == "SIGNAL TRACED")
	await unload_game()
	print("Recon, cover, counterfire, evacuation, replay and timeout OK")
	quit()
