extends "res://tests/support/game_test.gd"


func _initialize():
	run.call_deferred()


func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var game = current_scene
	seed(123)
	press(game, "ui_right")
	press(game, "ui_up")
	var expected_fov = game.session.profile.fov
	var expected_sensitivity = game.session.profile.sensitivity
	press(game, "fire")
	assert(game.hunters.size() == 3 and game.weapon.fired == 0)
	for tick in 24:
		await physics_frame
	assert(game.player.is_on_floor())
	press(game, "crouch")
	assert(game.player.stance == 1 and game.player.hitbox.shape.size.y < 1.2)
	press(game, "prone")
	assert(game.player.stance == 2 and game.player.hitbox.shape.size.y < 0.6)
	press(game, "prone")
	Input.action_press("lean_left")
	for i in 28:
		await physics_frame
	assert(game.player.lean < -0.8)
	Input.action_release("lean_left")
	Input.action_press("sprint")
	# Leave room to accelerate before reaching the window.
	game.player.position.z = 10
	Input.action_press("move_forward")
	for tick in 24:
		await physics_frame
	assert(game.player.velocity.z < -6)
	press(game, "slide")
	await physics_frame
	await physics_frame
	assert(game.player.sliding and game.player.hitbox.shape.size.y < 1.2)
	press(game, "jump")
	await physics_frame
	await physics_frame
	assert(game.player.velocity.y > 0 and not game.player.sliding)
	Input.action_release("move_forward")
	Input.action_release("sprint")
	press(game, "dash")
	assert(game.player.dash > 0.84)
	press(game, "fire")
	press(game, "fire")
	assert(game.weapon.ammo == 5 and game.weapon.fired == 1)
	press(game, "reload")
	assert(game.weapon.reload_time > game.weapon.bolt)
	press(game, "ui_cancel")
	assert(paused and not game.player.can_process())
	var clock = game.session.elapsed
	var position = game.player.position
	var remaining = game.weapon.reload_time
	for tick in 12:
		await process_frame
	assert(
		(
			game.session.elapsed == clock
			and game.player.position == position
			and game.weapon.reload_time == remaining
		)
	)
	press(game, "fire")
	assert(not paused and game.weapon.fired == 1)
	for tick in 310:
		await physics_frame
	assert(game.weapon.ammo == 6 and game.weapon.reload_time == 0)
	press(game, "ui_cancel")
	press(game, "menu")
	await scene_changed
	assert(not paused and current_scene.session.mode == MatchState.Mode.MENU)
	assert(current_scene.session.profile.fov == expected_fov)
	assert(is_equal_approx(current_scene.session.profile.sensitivity, expected_sensitivity))
	print("Input, movement, cooldown, reload, pause and menu OK")
	await unload_game()
	quit()
