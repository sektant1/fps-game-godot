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
	game.set_process_input(false)
	press(game, "fire")
	for key in ["weapon_2", "weapon_3"]:
		press(game, key)
		await capture(key)
		Input.action_press("aim")
		for i in 22:
			await process_frame
			if i in [6, 12, 21]:
				await capture(key + str(i))
		Input.action_release("aim")
		press(game, "fire")
		press(game, "reload")
		for i in 50:
			await process_frame
			if i in [5, 29, 49]:
				await capture(key + "reload" + str(i))
	press(game, "inventory")
	await capture("inventory")
	press(game, "inventory")
	await unload_game()
	quit()
