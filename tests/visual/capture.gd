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
	await capture("bolt")
	print("Rendered frames saved to ", ProjectSettings.globalize_path(OUTPUT))
	await unload_game()
	quit()
