extends "res://tests/support/game_test.gd"


func _initialize():
	run.call_deferred()


func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var game = current_scene
	press(game, "fire")
	for i in 510:
		await physics_frame
	assert(game.hunters.size() == 9)
	assert(game.rifle.planted == 1.0)
	for leg in game.rifle.struts:
		var foot = game.district.bench.to_local(leg.to_global(Vector3.DOWN * 0.42))
		assert(absf(foot.y) < 0.001 and absf(foot.x) < 1.285 and absf(foot.z) < 0.225)
	for h in game.hunters:
		var head = h.model.head.global_position
		var eye = game.cam.global_position
		var muzzle = eye - Vector3.UP * game.weapon_data.sight_height
		for origin in [eye, muzzle]:
			var hit = game._ray(origin, head, game.player)
			if hit.get("collider") != h:
				print("Blocked ", h.lock, " at ", hit.get("position"))
				quit(1)
				return
	assert(game.hunters.any(func(h): return h.velocity.length() > 0))
	Input.action_press("move_forward")
	for i in 90:
		await physics_frame
	Input.action_release("move_forward")
	assert(game.player.position.z > 6.4 and game.player.is_on_floor())
	Input.action_press("move_back")
	for i in 90:
		await physics_frame
	Input.action_release("move_back")
	assert(game.rifle.planted == 0.0)
	print("Highrise bipod, patrols, sightlines and window collision OK")
	await unload_game()
	quit()
