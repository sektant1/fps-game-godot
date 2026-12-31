extends "res://tests/support/game_test.gd"


func _initialize():
	run.call_deferred()


func run():
	change_scene_to_file("res://main.tscn")
	await process_frame
	await process_frame
	var game = current_scene
	game.use_district()
	seed(818)
	game.session.mode = MatchState.Mode.PLAYING
	game.spawn = 100
	for index in 6:
		var origin = Vector3((index % 3 - 1) * 1.6, 1.25, 2)
		game.hunt(origin)
		var h = game.hunters.back()
		await physics_frame
		await physics_frame
		var point = h.zones[index].shape.global_position
		hit_at(game, point)
		if index >= 4:
			assert(game.session.kills == index and h.health.current > 0 and h.flinch > 0)
			assert(h.zones[index].shape.disabled)
			assert(h.model.arms[1 - (index - 4)].visible)
			await physics_frame
			var torso = h.zones[1].shape.global_position
			hit_at(game, torso)
		assert(game.session.kills == index + 1)
		assert(h.model.head.visible == (index != 0))
		assert(h.model.shins[0].visible == (index != 2))
		assert(h.model.shins[1].visible == (index != 3))
		assert(h.model.torso.visible)
		assert(h.model.arms[0].visible == (index != 4))
		assert(h.model.arms[1].visible == (index != 5))
		var root_node = get_nodes_in_group("ragdolls").back()
		assert(root_node.get_child_count() == (15 if index == 1 else 13))
	for tick in 200:
		await physics_frame
		for doll in get_nodes_in_group("ragdolls"):
			for node in doll.get_children():
				if node is RigidBody3D:
					assert(node.global_position.is_finite())
					assert(
						node.global_position.distance_to(doll.get_child(0).global_position) < 2.2
					)
	assert(game.impacts.drops.is_empty())
	assert(game.impacts.stain_count > 0)
	print("Localized impacts OK, stains ", game.impacts.stain_count)
	for tick in 440:
		await physics_frame
	assert(get_nodes_in_group("ragdolls").is_empty())
	assert(game.impacts.chips.is_empty())
	await unload_game()
	quit()


func hit_at(game, point: Vector3):
	var bullet = game.Projectile.new(
		point + Vector3.BACK * 2,
		Vector3.FORWARD * 790,
		game.player.get_rid(),
		game.weapon_data.ammunition
	)
	bullet.scoped = true
	game.rounds.append(bullet)
	game.flight(0.008)
	assert(not game.impacts.chips.is_empty())
	assert(not game.impacts.drops.is_empty())
