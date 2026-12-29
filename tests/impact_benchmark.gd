# Run with --headless --fixed-fps 120 -s tests/impact_benchmark.gd
extends SceneTree


func _initialize():
	run.call_deferred()


func run():
	change_scene_to_file("res://main.tscn")
	await process_frame
	await process_frame
	var game = current_scene
	game.set_process(false)
	game.set_physics_process(false)
	seed(818)
	game.hunt(Vector3(0, 1.25, 2))
	var h = game.hunters[0]
	await physics_frame
	var baseline = get_node_count()
	var peak = 0
	var samples = []
	var times = []
	for tick in 720:
		await physics_frame
		var start = Time.get_ticks_usec()
		if tick % 40 == 0:
			for i in 3:
				var point = Vector3(i - 1, 1.5, 2)
				game.impacts.blood_spray(point, Vector3.FORWARD, 1, true, h)
				game.break_impact(h, 1, point, Vector3.FORWARD, 1, false)
		game.impacts.step(1.0 / 120)
		if tick == 0:
			assert(game.impacts.spray.visible_instance_count == 84)
			assert(game.impacts.debris.visible_instance_count == 42)
		var cost = Time.get_ticks_usec() - start
		if tick % 40 == 0:
			times.append(cost)
		samples.append(cost)
		peak = maxi(peak, get_node_count() - baseline)
	assert(peak <= 64)
	samples.sort()
	times.sort()
	print(
		"Impact CPU us median=",
		samples[360],
		" p95=",
		samples[684],
		" burst median=",
		times[9],
		" peak extra nodes=",
		peak
	)
	quit()
