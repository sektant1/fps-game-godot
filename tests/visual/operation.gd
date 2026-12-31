extends "res://tests/support/game_test.gd"

const OUTPUT = "res://build/screenshots/"


func _initialize():
	run.call_deferred()


func capture(filename: String):
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	assert(image != null and not image.is_empty())
	assert(image.save_png(OUTPUT + filename + ".png") == OK)


func run():
	assert(DisplayServer.get_name() != "headless")
	assert(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT)) == OK)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var game = current_scene
	await capture("menu")
	seed(818)
	var click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	game.set_process_input(false)
	game._input(click)
	game.spawn = 100
	var hunter = game.hunters[0]
	hunter.cd = 2.0
	await capture("highrise")
	for i in 62:
		await physics_frame
	await capture("bench")
	var normal_fov = game.cam.fov
	Input.action_press("aim")
	var target = hunter.position
	target.y = game.player.position.y
	game.player.look_at(target)
	for i in 48:
		await physics_frame
		assert(game.cam.fov == normal_fov)
	assert(game.rifle.visible and game.rifle.optic.sight.fov < normal_fov)
	assert(game.rifle.optic.render_target_update_mode == SubViewport.UPDATE_ALWAYS)
	game.cam.look_at(hunter.model.head.global_position)
	await capture("aim")
	assert(game.rifle.planted == 1.0)
	for leg in game.rifle.struts:
		assert(absf(leg.to_global(Vector3.DOWN * 0.42).y - game.district.bench.position.y) < 0.001)
	game.fire()
	for i in 14:
		await physics_frame
	assert(game.session.kills == 1 and game.impacts.chips.size() > 0)
	assert(game.district.broken_panes().size() == 1)
	await capture("impact")
	Input.action_release("aim")
	for i in 44:
		await physics_frame
		assert(game.cam.fov == normal_fov)
	assert(game.rifle.optic.render_target_update_mode == SubViewport.UPDATE_DISABLED)
	for i in 2:
		for j in 65:
			await physics_frame
		hunter = game.hunters[0]
		Input.action_press("aim")
		target = hunter.position
		target.y = game.player.position.y
		game.player.look_at(target)
		for j in 46:
			await physics_frame
		game.cam.look_at(
			(
				hunter.model.head.global_position
				+ (
					Vector3.RIGHT
					* game.cam.global_position.distance_to(hunter.position)
					/ 790.0
					* hunter.velocity.x
				)
			)
		)
		game.fire()
		for j in 24:
			await physics_frame
		Input.action_release("aim")
		print("Confirmed ", game.session.kills)
	assert(game.session.kills >= 3)
	for j in 360:
		await physics_frame
		if game.session.operation.warning > 0:
			break
	assert(game.session.operation.warning > 0)
	await capture("exposed")
	game.player.rotation.y = PI
	game.cam.rotation.x = -0.085
	for i in 28:
		await physics_frame
	await capture("evac")
	Input.action_press("move_forward")
	for i in 240:
		await physics_frame
		if game.session.operation.distance < 0.6:
			break
	Input.action_release("move_forward")
	for i in 220:
		await physics_frame
	assert(game.session.mode == MatchState.Mode.COMPLETE)
	await capture("debrief")
	await unload_game()
	quit()
