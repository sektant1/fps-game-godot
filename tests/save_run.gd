extends "res://tests/support/game_test.gd"


func _initialize():
	run.call_deferred()


func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var game = current_scene
	seed(123)
	press(game, "fire")
	for tick in 20:
		await physics_frame
	game.district.panes[3].clear_pane()
	game.player.health.damage(20)
	game.hunters[0].health.damage(10)
	game.session.score = 250
	press(game, "fire")
	press(game, "reload")
	game.restore_tracer(Vector3(0, 1, 4), Vector3.ZERO, 1.2)
	var bullet = game.rounds[0]
	bullet.penetrate(game.hunters[0].get_rid(), "arms")
	press(game, "ui_cancel")
	press(game, "save_run")
	assert(game.session.profile.notice == "RUN SAVED")
	var saved_position = game.player.position
	var saved_reload = game.weapon.reload_time
	var remaining = game.session.operation.remaining
	press(game, "menu")
	await scene_changed
	game = current_scene
	var bad = game.session.saved_run.duplicate(true)
	assert(not bad.is_empty())
	bad.rounds[0].crossed = [999]
	assert(not RunSnapshot.restore(bad, game))
	assert(game.hunters.is_empty() and game.session.mode == MatchState.Mode.MENU)
	game.session.saved_run.broken_panes.append(0)
	press(game, "resume_run")
	assert(game.session.mode == MatchState.Mode.PLAYING and game.session.score == 250)
	assert(
		(
			game.session.operation.started
			and is_equal_approx(game.session.operation.remaining, remaining)
		)
	)
	assert(
		game.player.health.current == 80 and game.player.position.is_equal_approx(saved_position)
	)
	assert(game.hunters.size() == 3 and game.hunters[0].health.current == 90)
	assert(game.district.broken_panes() == [3])
	assert(game.shots.size() == 1 and game.rounds.size() == 1)
	assert(game.hunters[0].get_rid() in game.rounds[0].query.exclude)
	assert(game.weapon.ammo == 5 and is_equal_approx(game.weapon.reload_time, saved_reload))
	await physics_frame
	await physics_frame
	assert(game.weapon.reload_time < saved_reload)
	print("Combat save, invalid snapshot rejection, restore and resume OK")
	await unload_game()
	quit()
