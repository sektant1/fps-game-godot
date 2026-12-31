extends "res://tests/support/game_test.gd"


func _initialize():
	run.call_deferred()


func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var game = current_scene
	press(game, "fire")
	await physics_frame
	await physics_frame
	var target = game.hunters[0]
	var start = game.cam.global_position
	var dir = start.direction_to(target.model.head.global_position)
	var ammo = game.weapon_data.ammunition
	var bullet = game.Projectile.new(start, dir * ammo.muzzle_speed, game.player.get_rid(), ammo)
	game.rounds.append(bullet)
	game.flight(0.008)
	assert(game.district.broken_panes().is_empty())
	assert(bullet.position.z < 5 and game.hits == 0)
	assert(bullet.query.exclude.size() == 1)
	game.flight(0.055)
	var broken = game.district.broken_panes()
	assert(game.hits == 1 and broken.size() == 1)
	var pane = game.district.panes[broken[0]]
	assert(pane.position.z < -20 and pane.pieces.size() > 40 and pane.collision_layer == 0)
	var second = game.Projectile.new(start, dir * ammo.muzzle_speed, game.player.get_rid(), ammo)
	game.rounds.append(second)
	game.flight(0.045)
	assert(second.query.exclude.size() == 1 and game.district.broken_panes() == broken)
	for tick in 180:
		await physics_frame
	assert(pane.pieces.is_empty() and not pane.surface.visible)
	print("Window fracture, penetration and cleanup OK")
	await unload_game()
	quit()
