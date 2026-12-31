extends "res://tests/support/game_test.gd"


func _initialize():
	run.call_deferred()


func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var game = current_scene
	var bag = game.inventory
	press(game, "fire")
	for i in 18:
		await physics_frame
	press(game, "weapon_2")
	assert(bag.active == 1 and game.weapon_data.automatic)
	press(game, "fire")
	for i in 30:
		await physics_frame
	assert(game.weapon.ammo == 21)
	press(game, "inventory")
	assert(paused and not bag.trigger)
	var click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = game.panel.size / 2 + game.panel.row(0).get_center() * game.panel.factor()
	game._input(click)
	click.position = game.panel.size / 2 + game.panel.row(1).get_center() * game.panel.factor()
	click.pressed = false
	game._input(click)
	assert(bag.slots == [1, 0, 2] and bag.active == 1)
	press(game, "next_weapon")
	assert(bag.active == 0)
	press(game, "previous_weapon")
	assert(bag.active == 1)
	press(game, "weapon_3")
	assert(bag.active == 2)
	press(game, "drop_weapon")
	assert(bag.active == 1 and bag.nearby == 2)
	press(game, "pick_weapon")
	assert(bag.active == 2)
	press(game, "ui_cancel")
	assert(not paused)
	press(game, "fire")
	for i in 26:
		await physics_frame
	assert(game.weapon.ammo == 11)
	press(game, "weapon_2")
	press(game, "drop_weapon")
	press(game, "weapon_1")
	press(game, "fire")
	press(game, "reload")
	press(game, "ui_cancel")
	press(game, "save_run")
	assert(game.session.profile.notice == "RUN SAVED")
	press(game, "menu")
	await scene_changed
	game = current_scene
	bag = game.inventory
	var bad = game.session.saved_run.duplicate(true)
	bad.loadout.slots = [1, 1, 2]
	assert(not RunSnapshot.valid(bad, game))
	press(game, "resume_run")
	assert(bag.active == 1 and bag.slots == [1, -1, 2] and bag.nearby == 0)
	assert(game.weapon.ammo == 20 and game.weapon.reload_time > 0)
	assert(game.rounds.back().ammunition.id == &"nine_mm")
	press(game, "pick_weapon")
	for i in 3:
		press(game, "drop_weapon")
	assert(bag.active == -1 and not game.rifle.visible)
	press(game, "fire")
	assert(bag.items[1].ammo == 20)
	press(game, "pick_weapon")
	assert(bag.active >= 0 and game.rifle.visible)
	await unload_game()
	quit()
