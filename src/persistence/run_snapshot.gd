class_name RunSnapshot
extends RefCounted

# Only gameplay fields listed here may cross the JSON boundary.
const PLAYER_FIELDS = [
	"dash", "grace", "jump_buffer", "rebound", "slide_buffer", "slide_lock", "slide_time"
]
const Highrise = preload("res://src/world/highrise.gd")
const PROJECTILE = preload("res://src/combat/projectile.gd")


static func _pack(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


static func _vector(data: Array) -> Vector3:
	return Vector3(data[0], data[1], data[2])


static func capture(game) -> Dictionary:
	var p = game.player
	var weapon = game.inventory.items[0]
	var data = {
		"version": 1,
		"operation": game.session.operation.snapshot(game.hunters),
		"loadout": _pack_inventory(game.inventory),
		"highrise": game.district is Highrise,
		"broken_panes":
		(
			# Save ID zero belonged to the former player window.
			game.district.broken_panes().map(func(i): return i + 1)
			if game.district is Highrise
			else []
		),
		"profile": game.session.record_prefix,
		"ammo_id": str(game.inventory.items[0].definition.ammunition.id),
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
		"stance": p.stance,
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
				"ammo_id": str(bullet.ammunition.id),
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
	var spec = game.inventory.items[0].definition
	for key in PLAYER_FIELDS:
		if not _number(data.get(key), 0, 3600):
			return false
	for key in ["score", "kills", "fired", "hits"]:
		if not _whole(data.get(key), 1000000000000):
			return false
	return (
		_vectors(data, ["position", "velocity", "burst"])
		and _whole(data.get("stance", 0), 2)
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
		or not data.get("highrise", false) is bool
		or data.get("profile") != game.session.record_prefix
		or data.get("ammo_id") != str(game.inventory.items[0].definition.ammunition.id)
	):
		return false
	var panes = data.get("broken_panes", [])
	var pane_count: int = game.district.panes.size() if game.district is Highrise else 0
	if not panes is Array or panes.size() > pane_count + 1:
		return false
	for index in panes:
		if not data.get("highrise", false) or not _whole(index, pane_count):
			return false
	if not _valid_player(data, game) or not _valid_inventory(data, game.inventory):
		return false
	for key in ["hunters", "shots", "rounds"]:
		if not data.get(key) is Array or data[key].size() > 512:
			return false
		for item in data[key]:
			if not item is Dictionary:
				return false
	return _valid_actors(data, game) and _valid_operation(data, game.session.operation)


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
		var ammo = _ammo(r, game.inventory)
		if not ammo or not _valid_round(r, data, ammo.lifetime):
			return false
	return true


# Apply only to a fresh session, after validating the entire document.
static func restore(data: Dictionary, game) -> bool:
	if game.session.mode != MatchState.Mode.MENU or not valid(data, game):
		return false
	var p = game.player
	if not data.get("highrise", false):
		game.use_district()
	else:
		for index in data.get("broken_panes", []):
			if index > 0:
				game.district.panes[int(index) - 1].clear_pane()
	p.position = _vector(data.position)
	p.rotation.y = data.yaw
	p.velocity = _vector(data.velocity)
	p.burst = _vector(data.burst)
	p.health.current = data.health
	p.set_stance(int(data.get("stance", 0)))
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
	if data.has("loadout"):
		_restore_inventory(data.loadout, game.inventory)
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
			_vector(r.position), _vector(r.velocity), p.get_rid(), _ammo(r, game.inventory)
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
	game.session.operation.restore(data.get("operation", {}), game)
	return true


static func _ammo(r, bag):
	for item in bag.items:
		var ammo = item.definition.ammunition
		if not r.has("ammo_id") or str(ammo.id) == r.ammo_id:
			return ammo
	return null


# Version 1 already stores the primary's action in the top-level fields.
static func _pack_inventory(bag):
	var result = {"slots": bag.slots.duplicate(), "active": bag.active, "items": []}
	for i in bag.items.size():
		var weapon = bag.items[i]
		var state = {"id": str(weapon.definition.id)}
		if i > 0:
			state.merge(
				{
					"ammo": weapon.ammo,
					"fired": weapon.fired,
					"bolt": weapon.bolt,
					"reload": weapon.reload_time,
					"buffered": weapon.buffered
				}
			)
		if i in bag.dropped:
			state.point = _pack(bag.dropped[i].global_position)
		result.items.append(state)
	return result


static func _valid_inventory(data, bag):
	if not data.has("loadout"):
		return true
	var loadout = data.loadout
	if (
		not loadout is Dictionary
		or not loadout.get("items") is Array
		or not loadout.get("slots") is Array
	):
		return false
	var count = bag.items.size()
	if loadout.items.size() != count or loadout.slots.size() != count:
		return false
	var slots: Array[int] = []
	for id in loadout.slots:
		if not _whole(id, count - 1) and id != -1:
			return false
		slots.append(int(id))
	var active = loadout.get("active")
	if active not in loadout.slots or (active == -1 and loadout.slots.max() >= 0):
		return false
	for i in count:
		var state = loadout.items[i]
		var spec = bag.items[i].definition
		if not state is Dictionary or state.get("id") != str(spec.id):
			return false
		if slots.count(i) != int(not state.has("point")):
			return false
		if state.has("point") and not _vectors(state, ["point"]):
			return false
		if i > 0 and not _valid_action(state, spec):
			return false
	return true


static func _valid_action(state, spec):
	return (
		_whole(state.get("ammo"), spec.capacity)
		and _whole(state.get("fired"), 1000000000000)
		and _number(state.get("bolt"), 0, spec.cycle_seconds)
		and _number(state.get("reload"), 0, spec.reload_seconds + spec.cycle_seconds)
		and (state.ammo > 0 or state.reload > 0)
		and state.get("buffered") is bool
	)


static func _restore_inventory(loadout, bag):
	for i in bag.items.size():
		bag.slots[i] = int(loadout.slots[i])
		var state = loadout.items[i]
		if state.has("point"):
			bag.place(i, _vector(state.point))
		if i > 0:
			var item = bag.items[i]
			item.ammo = int(state.ammo)
			item.fired = int(state.fired)
			item.bolt = state.bolt
			item.reload_time = state.reload
			item.buffered = state.buffered
	bag.equip(int(loadout.active))
	bag.refresh()


static func _valid_operation(data, op):
	if not data.has("operation"):
		return true
	var state = data.operation
	return (
		state is Dictionary
		and _flags(state, ["started"])
		and _number(state.get("remaining"), 0, op.LIMIT)
		and _number(state.get("hold"), 0, op.HOLD)
		and _number(state.get("cooldown"), 0, 10)
		and _number(state.get("warning"), 0, 2)
		and _whole(state.get("shots"), 1000000000000)
		and (state.warning == 0 or _whole(state.get("shooter"), data.hunters.size() - 1))
	)
