# Run with --headless --fixed-fps 120 -s tests/drills.gd
extends "res://tests/support/game_test.gd"


func _initialize():
	run.call_deferred()


func run():
	for key in [KEY_T, KEY_L]:
		change_scene_to_file("res://main.tscn")
		await process_frame
		await process_frame
		var game = current_scene
		seed(818 + key)
		var event = InputEventKey.new()
		event.keycode = key
		event.pressed = true
		game._input(event)
		for tick in 1600:
			await physics_frame
			if game.session.mode == MatchState.Mode.COMPLETE:
				break
			if game.hunters.size() and game.weapon.bolt <= 0 and game.weapon.reload_time <= 0:
				var target = game.hunters[0]
				game.cam.look_at(target.position + target.velocity * game.target_distance / 760.0)
				game.fire()
		print("Drill ", key, " hits ", game.hits, " shots ", game.weapon.fired)
		if (
			game.session.mode != MatchState.Mode.COMPLETE
			or game.hits != 12
			or game.weapon.fired != 12
		):
			quit(1)
			return
		var saved = ProfileStore.new(game.session.profile.directory)
		assert(saved.records.has(game.session.key()) and saved.records[game.session.key()] > 0)
		await unload_game()
	quit()
