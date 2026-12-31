extends RefCounted

const LIMIT := 120.0
const EXIT := Vector3(0, 0, 12.65)
const HOLD := 1.5
const BONUSES := [0, 350, 900, 1800]
const GROUP := 3

var enabled := true
var started := false
var remaining := LIMIT
var hold := 0.0
var cooldown := 4.0
var warning := 0.0
var shooter: CharacterBody3D
var outcome := ""
var shots := 0
var hits := 0
var hp := 100
var distance := 0.0


func tier(kills: int) -> int:
	return mini(floori(float(kills) / GROUP), BONUSES.size() - 1)


func on_shot():
	started = true
	shots += 1


func step(game, dt: float):
	var session = game.session
	var level = tier(session.kills)
	var point = game.player.position
	distance = Vector2(point.x, point.z - EXIT.z).length()
	hp = ceili(game.player.health.current)
	hits = game.hits
	if not started:
		return
	remaining = maxf(0, remaining - dt)
	if remaining <= 0 or hp <= 0:
		outcome = "SIGNAL TRACED" if hp > 0 else "KILLED IN ACTION"
	elif (
		level > 0
		and absf(point.x) <= 1.0
		and absf(point.z - EXIT.z) <= 1.0
		and game.player.is_on_floor()
	):
		hold += dt
		if hold >= HOLD:
			outcome = "EXTRACTED"
			session.score += BONUSES[level]
	else:
		hold = 0
	if outcome != "":
		session.finish(outcome == "EXTRACTED")
		game.hud.queue_redraw()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	_counterfire(game, dt, level)


func _visible(game, actor):
	if not is_instance_valid(actor) or actor.is_queued_for_deletion() or actor.flinch > 0:
		return false
	var origin = actor.global_position + Vector3.UP * 0.22
	return game._ray(origin, game.cam.global_position, actor).get("collider") == game.player


func _counterfire(game, dt, level):
	cooldown = maxf(0, cooldown - dt)
	if cooldown > 0:
		return
	if warning <= 0:
		var candidates = game.hunters.duplicate()
		candidates.shuffle()
		for actor in candidates:
			if _visible(game, actor):
				shooter = actor
				warning = 1.65 - 0.2 * level
				break
		if warning <= 0:
			cooldown = 0.25
		return
	if not _visible(game, shooter):
		warning = 0
		cooldown = 1.2
		return
	shooter.velocity = Vector3.ZERO
	var origin = shooter.global_position + Vector3.UP * 0.22
	var target = game.cam.global_position - Vector3.UP * 0.24
	shooter.look_at(Vector3(target.x, shooter.position.y, target.z))
	warning = maxf(0, warning - dt)
	if warning > 0:
		return
	var spread = 0.16 + origin.distance_to(target) * 0.003
	target += Vector3(randf_range(-spread, spread), randf_range(-spread, spread), 0)
	shooter.shoot(target)
	cooldown = randf_range(3.4, 5.2) - 0.5 * level


func snapshot(actors: Array):
	var index = actors.find(shooter) if is_instance_valid(shooter) else -1
	return {
		"started": started,
		"remaining": remaining,
		"hold": hold,
		"cooldown": cooldown,
		"shots": shots,
		"warning": warning if index >= 0 else 0.0,
		"shooter": index
	}


func restore(data, game):
	shots = data.get("shots", game.inventory.items[0].fired)
	started = data.get("started", shots > 0 or game.session.kills > 0)
	remaining = data.get("remaining", LIMIT)
	hold = data.get("hold", 0)
	cooldown = data.get("cooldown", 4)
	warning = data.get("warning", 0)
	if warning > 0:
		shooter = game.hunters[int(data.shooter)]
