class_name RunSnapshot
extends RefCounted

# Only gameplay fields listed here may cross the JSON boundary.
const PLAYER_FIELDS = [
	"dash", "grace", "jump_buffer", "rebound", "slide_buffer", "slide_lock", "slide_time"
]
const PROJECTILE = preload("res://src/combat/projectile.gd")


static func _pack(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


static func _vector(data: Array) -> Vector3:
	return Vector3(data[0], data[1], data[2])


static func capture(game) -> Dictionary:
	var p = game.player
	var weapon = game.weapon
	var data = {
		"version": 1,
		"profile": game.session.record_prefix,
		"ammo_id": str(game.weapon_data.ammunition.id),
		"elapsed": game.session.elapsed,
		"score": game.session.score,
		"kills": game.session.kills,
		"spawn": game.spawn,
		"hits": game.hits,
		"health": p.health.current,
		"position": _pack(p.position),
		"velocity": _pack(p.velocity),
		"burst": _pack(p.burst),
		"yaw": p.rotation.y,
		"pitch": game.cam.rotation.x - game.kick,
		"sliding": p.sliding,
		"diving": p.diving,
		"ammo": weapon.ammo,
		"fired": weapon.fired,
		"bolt": weapon.bolt,
		"reload": weapon.reload_time,
		"buffered": weapon.buffered,
		"hunters": [],
		"shots": [],
		"rounds": []
	}
	for key in PLAYER_FIELDS:
		data[key] = p.get(key)
	for h in game.hunters:
		data.hunters.append(
			{
				"position": _pack(h.position),
				"velocity": _pack(h.velocity),
				"yaw": h.rotation.y,
				"health": h.health.current,
				"cd": h.cd,
				"lock": _pack(h.lock),
				"side": h.side,
				"phase": h.phase,
				"flinch": h.flinch,
				"left": h.model.arms[0].visible,
				"right": h.model.arms[1].visible
			}
		)
	for shot in game.shots:
		data.shots.append(
			{
				"position": _pack(shot[0].position),
				"rotation": _pack(shot[0].rotation),
				"ttl": shot[1]
			}
		)
	for bullet in game.rounds:
		var crossed = []
		for i in game.hunters.size():
			if game.hunters[i].get_rid() in bullet.query.exclude:
				crossed.append(i)
		data.rounds.append(
			{
				"position": _pack(bullet.position),
				"velocity": _pack(bullet.velocity),
				"life": bullet.life,
				"count": bullet.count,
				"crossed": crossed,
				"quick": bullet.quick,
				"air": bullet.air,
				"slide": bullet.slide,
				"scoped": bullet.scoped
			}
		)
	return data


static func _number(value: Variant, low: float, high: float) -> bool:
	return (
		typeof(value) in [TYPE_FLOAT, TYPE_INT]
		and is_finite(value)
		and value >= low
		and value <= high
	)


static func _whole(value: Variant, maximum: int) -> bool:
	return _number(value, 0, maximum) and value == floor(value)


static func _vectors(data: Dictionary, names: Array) -> bool:
	for key in names:
		var value = data.get(key)
		if not value is Array or value.size() != 3:
			return false
		for axis in value:
			if not _number(axis, -10000, 10000):
				return false
	return true


static func _flags(data: Dictionary, names: Array) -> bool:
	for key in names:
		if not data.get(key) is bool:
			return false
	return true


static func _valid_player(data: Dictionary, game) -> bool:
	var spec = game.weapon_data
	for key in PLAYER_FIELDS:
		if not _number(data.get(key), 0, 3600):
			return false
	for key in ["score", "kills", "fired", "hits"]:
		if not _whole(data.get(key), 1000000000000):
			return false
	return (
		_vectors(data, ["position", "velocity", "burst"])
		and _flags(data, ["sliding", "diving", "buffered"])
		and _number(data.get("elapsed"), 0, 1e9)
		and _number(data.get("spawn"), 0, 3600)
		and _number(data.get("yaw"), -10000, 10000)
		and _number(data.get("pitch"), -1.5, 1.5)
		and _number(data.get("health"), 0.000001, game.encounter.player_health)
		and _number(data.get("bolt"), 0, spec.cycle_seconds)
		and _number(data.get("reload"), 0, spec.reload_seconds + spec.cycle_seconds)
		and _whole(data.get("ammo"), spec.capacity)
		and (data.ammo > 0 or data.reload > 0)
	)


static func _valid_hunter(h: Dictionary, limit: float) -> bool:
	return (
		_vectors(h, ["position", "velocity", "lock"])
		and _flags(h, ["left", "right"])
		and _number(h.get("health"), 0.000001, limit)
		and _number(h.get("cd"), 0, 3600)
		and _number(h.get("phase"), 0, 1e12)
		and _number(h.get("yaw"), -10000, 10000)
		and _number(h.get("flinch"), 0, 0.36)
		and (h.get("side") == -1 or h.get("side") == 1)
		and (h.left or h.right)
	)


static func _valid_round(r: Dictionary, data: Dictionary, lifetime: float) -> bool:
	if not r.get("crossed") is Array or r.crossed.size() > data.hunters.size():
		return false
	for index in r.crossed:
		if not _whole(index, data.hunters.size() - 1):
			return false
	return (
		_vectors(r, ["position", "velocity"])
		and _flags(r, ["quick", "air", "slide", "scoped"])
		and _number(r.get("life"), 0, lifetime)
		and _whole(r.get("count"), 1000)
	)


static func valid(data: Dictionary, game) -> bool:
	if (
		data.get("version") != 1
		or data.get("profile") != game.session.record_prefix
		or data.get("ammo_id") != str(game.weapon_data.ammunition.id)
	):
		return false
	if not _valid_player(data, game):
		return false
	for key in ["hunters", "shots", "rounds"]:
		if not data.get(key) is Array or data[key].size() > 512:
			return false
		for item in data[key]:
			if not item is Dictionary:
				return false
	return _valid_actors(data, game)


static func _valid_actors(data: Dictionary, game) -> bool:
	if data.hunters.size() > game.encounter.max_hunters:
		return false
	for h in data.hunters:
		if not _valid_hunter(h, game.encounter.hunter_health):
			return false
	for shot in data.shots:
		if not _vectors(shot, ["position", "rotation"]) or not _number(shot.get("ttl"), 0, 2):
			return false
	for r in data.rounds:
		if not _valid_round(r, data, game.weapon_data.ammunition.lifetime):
			return false
	return true


# Apply only to a fresh session, after validating the entire document.
static func restore(data: Dictionary, game) -> bool:
	if game.session.mode != MatchState.Mode.MENU or not valid(data, game):
		return false
	var p = game.player
	p.position = _vector(data.position)
	p.rotation.y = data.yaw
	p.velocity = _vector(data.velocity)
	p.burst = _vector(data.burst)
	p.health.current = data.health
	p.set_slide(data.sliding)
	p.diving = data.diving
	for key in PLAYER_FIELDS:
		p.set(key, data[key])
	p.reset_physics_interpolation()
	game.cam.rotation.x = data.pitch
	game.session.elapsed = data.elapsed
	game.session.kills = int(data.kills)
	game.session.score = int(data.score)
	game.spawn = data.spawn
	game.hits = int(data.hits)
	game.weapon.ammo = int(data.ammo)
	game.weapon.fired = int(data.fired)
	game.weapon.reload_time = data.reload
	game.weapon.bolt = data.bolt
	game.weapon.buffered = data.buffered
	for h in data.hunters:
		game.hunt(_vector(h.position))
		var actor = game.hunters.back()
		actor.rotation.y = h.yaw
		actor.velocity = _vector(h.velocity)
		actor.health.current = h.health
		actor.cd = h.cd
		actor.phase = h.phase
		actor.side = int(h.side)
		actor.flinch = h.flinch
		actor.lock = _vector(h.lock)
		for i in 2:
			if not [h.left, h.right][i]:
				actor.model.arms[i].visible = false
				for zone in actor.zones:
					if zone.part == actor.model.arms[i]:
						zone.shape.disabled = true
		actor.animate(0)
		actor.reset_physics_interpolation()
	for shot in data.shots:
		game.restore_tracer(_vector(shot.position), _vector(shot.rotation), shot.ttl)
	for r in data.rounds:
		var bullet = PROJECTILE.new(
			_vector(r.position), _vector(r.velocity), p.get_rid(), game.weapon_data.ammunition
		)
		bullet.life = r.life
		bullet.count = int(r.count)
		bullet.quick = r.quick
		bullet.air = r.air
		bullet.slide = r.slide
		bullet.scoped = r.scoped
		var excluded = bullet.query.exclude
		for index in r.crossed:
			excluded.append(game.hunters[int(index)].get_rid())
		bullet.query.exclude = excluded
		game.rounds.append(bullet)
	return true
