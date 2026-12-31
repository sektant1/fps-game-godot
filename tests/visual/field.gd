extends "res://tests/support/game_test.gd"

const OUTPUT = "res://build/field/"
var frame := 0


func _initialize():
	run.call_deferred()


func snap():
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	assert(image.save_jpg(OUTPUT + "%04d.jpg" % frame, .96) == OK)
	frame += 1


func run():
	var dir = ProjectSettings.globalize_path(OUTPUT)
	DirAccess.make_dir_recursive_absolute(dir)
	OS.set_environment("DEAD_AIR_TEST_DIR", dir.path_join("test-%d" % Time.get_ticks_usec()))
	change_scene_to_file("res://village.tscn")
	await scene_changed
	var hub = current_scene
	hub.set_process_input(false)
	for i in 90:
		var t = smoothstep(0, 89, i)
		hub.body.position = Vector3(-.63 * t, 1, 10.6 - t * 6.15)
		hub.camera.look_at(Vector3(-1.85, 1.4, 2.15))
		await snap()
	hub.menu = 1
	press(hub, "weapon_2")
	press(hub, "interact")
	await scene_changed
	var game = current_scene
	game.set_process_input(false)
	for actor in game.hunters.duplicate():
		game._remove_hunter(actor)
	var cache = game.district.caches[0]
	game.player.position = cache.global_position + Vector3(0, 0, 1.43)
	game.player.reset_physics_interpolation()
	game.cam.rotation.x = -.45
	for i in 180:
		match i:
			7:
				press(game, "interact")
			35:
				assert(game.session.raid.count() == 1)
				press(game, "fire")
			48:
				game.inventory.trigger = false
				press(game, "reload")
			102:
				assert(game.weapon.chambered)
				press(game, "pack_ammo")
			154:
				press(game, "inventory")
		await snap()
	press(game, "inventory")
	await unload_game()
	quit()
