extends SceneTree


func _initialize():
	run.call_deferred()


func run():
	var scene = load("res://main.tscn")
	var start = Time.get_ticks_usec()
	var game = scene.instantiate()
	root.add_child(game)
	for i in 9:
		game.hunt(Vector3(i * 2 - 8, 1.25, -12))
	check_scene(game, "Highrise", Time.get_ticks_usec() - start, 1000)
	start = Time.get_ticks_usec()
	game.use_district()
	check_scene(game, "District", Time.get_ticks_usec() - start, 2500)
	game.queue_free()
	await process_frame
	quit()


func check_scene(game, scene_name, elapsed, minimum):
	var meshes = {}
	var materials = {}
	var objects = game.find_children("*", "MeshInstance3D", true, false)
	for node in objects:
		meshes[node.mesh] = true
		materials[node.material_override] = true
	print(
		scene_name,
		" build us=",
		elapsed,
		" instances=",
		objects.size(),
		" meshes=",
		meshes.size(),
		" materials=",
		materials.size()
	)
	# Regression guard for accidental per-object resource allocation.
	assert(objects.size() > minimum)
	assert(meshes.size() < 600)
	assert(materials.size() < 160)
