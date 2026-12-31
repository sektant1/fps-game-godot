extends "res://tests/support/game_test.gd"


func _initialize():
	run.call_deferred()


func wait_ticks(n):
	for i in n:
		await physics_frame


func run():
	var folder = OS.get_environment("DEAD_AIR_TEST_DIR")
	if folder.is_empty():
		folder = ProjectSettings.globalize_path("user://test_profiles")
	OS.set_environment("DEAD_AIR_TEST_DIR", folder.path_join("valley-%d" % Time.get_ticks_usec()))
	change_scene_to_file("res://village.tscn")
	await scene_changed
	var hub = current_scene
	await wait_ticks(6)
	hub.body.position = Vector3(-3.6, 1, 6.6)
	await wait_ticks(5)
	assert(hub.station == 3)
	press(hub, "interact")
	press(hub, "interact")
	assert(hub.home.stock[0] == 4)
	press(hub, "ui_cancel")
	hub.body.position = Vector3(0, 1, -4.8)
	await wait_ticks(5)
	assert(hub.station == 1)
	press(hub, "interact")
	press(hub, "weapon_2")
	press(hub, "interact")
	await scene_changed
	var game = current_scene
	await wait_ticks(7)
	assert(game.session.raid and game.inventory.active == 1)
	var raid = game.session.raid
	assert(raid.home.stock[0] == 1)
	var case = game.district.caches[0]
	game.player.position = case.global_position + Vector3(0, 0, 1.25)
	await wait_ticks(6)
	assert(raid.nearest == case)
	press(game, "interact")
	assert(raid.count() == 1)
	var bag = game.inventory
	var rounds = case.get_meta("rounds")
	assert(bag.loose[&"nine_mm"] == rounds)
	press(game, "fire_mode")
	assert(not game.weapon.full_auto)
	press(game, "fire")
	await wait_ticks(26)
	assert(game.weapon.ammo == 23)
	press(game, "reload")
	await wait_ticks(45)
	var pause = game.weapon.reload_time
	press(game, "weapon_3")
	await wait_ticks(15)
	assert(bag.items[1].reload_time == pause)
	press(game, "weapon_2")
	await wait_ticks(154)
	assert(game.weapon.ammo == 25 and game.weapon.spares == [22, 24])
	press(game, "drop_weapon")
	assert(bag.active == 2)
	press(game, "pick_weapon")
	assert(game.weapon.spares == [22, 24])
	press(game, "pack_ammo")
	await wait_ticks(100)
	assert(bag.loose[&"nine_mm"] == rounds - 2 and game.weapon.spares == [24, 24])
	assert(not bag.packing)
	press(game, "weapon_3")
	press(game, "fire")
	press(game, "reload")
	await wait_ticks(180)
	press(game, "pack_ammo")
	await wait_ticks(65)
	press(game, "pack_ammo")
	assert(not bag.packing and bag.loose[&"nine_mm"] == rounds - 3)
	assert(game.weapon.spares == [11, 12])
	assert(is_equal_approx(case.get_meta("hinge").rotation.x, -1.8))
	game.player.position = game.district.exit + Vector3.UP
	await wait_ticks(390)
	assert(game.session.mode == MatchState.Mode.COMPLETE)
	press(game, "fire")
	await scene_changed
	hub = current_scene
	assert(hub.home.wins == 1 and hub.home.market.state.days == 1)
	assert(hub.home.stock[0] == 4 + raid.cargo[0])
	assert(hub.home.market.state.sales == 3)
	print("Trade, deploy, loot, extract, village reload OK")
	await unload_game()
	quit()
