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
	game._input(click)
	game.spawn = 100
	var hunter = game.hunters[1]
	hunter.position = Vector3(0, 1.25, 3)
	hunter.reset_physics_interpolation()
	for i in 6:
		await physics_frame
	game.cam.look_at(hunter.model.head.global_position)
	await capture("aim")
	game.fire()
	for i in 8:
		await physics_frame
	assert(game.session.kills == 1 and game.impacts.chips.size() > 0)
	await capture("impact")
	print("Rendered frames saved to ", ProjectSettings.globalize_path(OUTPUT))
	await unload_game()
	quit()
