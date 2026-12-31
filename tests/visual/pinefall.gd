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
	var folder = OS.get_environment("DEAD_AIR_TEST_DIR")
	if folder.is_empty():
		folder = ProjectSettings.globalize_path("user://test_profiles")
	OS.set_environment("DEAD_AIR_TEST_DIR", folder.path_join("valley-%d" % Time.get_ticks_usec()))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	change_scene_to_file("res://village.tscn")
	await scene_changed
	var hub = current_scene
	hub.set_process_input(false)
	await capture("pinefall")
	var visitor = hub.walkers[0]
	for i in 90:
		await physics_frame
		if i % 18 == 0:
			hub.camera.look_at(visitor.global_position + Vector3.UP * 1.14)
			await capture("stride%d" % i)
	hub.camera.rotation = Vector3.ZERO
	hub.body.position = Vector3(-3.6, 1, 7.1)
	for i in 8:
		await physics_frame
	await capture("trader")
	press(hub, "interact")
	await capture("ledger")
	press(hub, "ui_cancel")
	hub.body.position = Vector3(0, 1, -4.8)
	for i in 5:
		await physics_frame
	press(hub, "interact")
	await capture("board")
	var click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = hub.overlay.size / 2 + Vector2(36, 4) * hub.menu_scale()
	hub._input(click)
	assert(hub.kit == 1)
	press(hub, "interact")
	await scene_changed
	var game = current_scene
	for i in 12:
		await physics_frame
	await capture("depot")
	press(game, "inventory")
	await capture("gear")
	press(game, "inventory")
	var target = game.hunters[0]
	var camera = Camera3D.new()
	game.add_child(camera)
	camera.environment = game.cam.environment
	camera.current = true
	camera.fov = 48
	for i in 3:
		camera.position = target.position + target.basis * Vector3((i - 1) * 1.56, .42, -3)
		camera.look_at(target.position)
		await capture("guard%d" % i)
	camera.free()
	game.cam.current = true
	var site = game.district.cabins[0]
	game.player.position = site + Vector3(0, 1, 1.1)
	game.cam.rotation.x = -0.34
	for i in 6:
		await physics_frame
	await capture("supply")
	var home = game.session.raid.home
	assert(home.resolve(false, [0, 0, 0], false, false))
	for day in 4:
		assert(home.deploy(2, false))
		assert(home.resolve(false, [0, 0, 0], false, false))
	change_scene_to_file("res://village.tscn")
	await scene_changed
	hub = current_scene
	assert(hub.merchants.size() == 1)
	await capture("outpost")
	for day in 7:
		assert(home.deploy(2, false))
		assert(home.resolve(true, [4, 0, 0], true, false))
		for unit in 4:
			assert(home.trade(0, false))
	change_scene_to_file("res://village.tscn")
	await scene_changed
	hub = current_scene
	assert(hub.merchants.size() == 3)
	await capture("crossroads")
	hub.body.position = Vector3(-3.6, 1, 6.7)
	for i in 6:
		await physics_frame
	press(hub, "interact")
	await capture("caravan")
	await unload_game()
	quit()
