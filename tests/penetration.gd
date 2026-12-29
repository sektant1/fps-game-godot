extends "res://tests/support/game_test.gd"

const RIFLE = preload("res://data/weapons/k6.tres")
const Projectile = preload("res://src/combat/projectile.gd")


func _initialize():
	run.call_deferred()


func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var game = current_scene
	seed(818)
	game.hunt(Vector3(0, 1.25, 4))
	game.hunt(Vector3(0, 1.25, 2))
	await physics_frame
	await physics_frame
	var bullet = Projectile.new(
		Vector3(0, 1.4, 6),
		Vector3.FORWARD * RIFLE.ammunition.muzzle_speed,
		game.player.get_rid(),
		game.weapon_data.ammunition
	)
	game.rounds.append(bullet)
	game.flight(1.0 / 120)
	assert(game.hits == 1 and bullet.count == 2)
	assert(game.session.kills == 1 and game.hunters.size() == 1)
	assert(game.hunters[0].health.current > 35 and game.hunters[0].health.current < 45)
	assert(bullet.query.exclude.size() == 3)
	assert(bullet.velocity.length() < RIFLE.ammunition.muzzle_speed * 0.47)
	assert(bullet.position.z < 2)
	for i in 60:
		game.flight(1.0 / 120)
	assert(game.rounds.is_empty())
	print("Penetration, damage, exclusions and expiry OK")
	await unload_game()
	quit()
