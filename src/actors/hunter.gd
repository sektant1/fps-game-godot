extends CharacterBody3D

signal damaged(event: DamageEvent)
signal fired(muzzle: Vector3, target: Vector3)

var model: Dictionary
var zones: Array[Dictionary] = []
var health: Health
var profile: EncounterProfile
var flinch := 0.0
var phase := randf() * TAU
var cd: float
var lock := Vector3.ZERO
var side: int = [-1, 1].pick_random()


func receive(event: DamageEvent, training: bool):
	if health.current <= 0:
		return
	event.apply(health, training)
	if not event.lethal:
		flinch = 0.36
		cd = maxf(cd, profile.reaction_seconds + 0.4)
	damaged.emit(event)


func setup(parts: Dictionary, settings: EncounterProfile):
	profile = settings
	health = Health.new(profile.hunter_health)
	cd = maxf(profile.reaction_seconds + 0.1, randf_range(1.4, 3.0))
	model = parts
	add_zone("head", model.head, Vector3.UP * 0.04, Vector3(0.56, 0.58, 0.56))
	add_zone("torso", model.torso, Vector3.UP * 0.065, Vector3(0.86, 1.13, 0.64))
	for shin in model.shins:
		add_zone("legs", shin, Vector3.DOWN * 0.24, Vector3(0.29, 0.66, 0.34))
	for arm in model.arms:
		add_zone("arms", arm, Vector3(0, -0.15, -0.25), Vector3(0.25, 0.26, 0.56), -0.55)
	sync_zones()


func add_zone(zone: StringName, part: Node3D, offset: Vector3, size: Vector3, pitch := 0.0):
	var shape_node = CollisionShape3D.new()
	shape_node.shape = BoxShape3D.new()
	shape_node.shape.size = size
	add_child(shape_node)
	zones.append(
		{
			"name": zone,
			"part": part,
			"shape": shape_node,
			"offset": Transform3D(Basis(Vector3.RIGHT, pitch), offset)
		}
	)


func sync_zones():
	for zone in zones:
		zone.shape.global_transform = zone.part.global_transform * zone.offset


func animate(dt: float):
	phase += dt * velocity.length() * 2.6
	var walk = clampf(velocity.length() * 0.22, 0, 1)
	model.torso.position.y = 0.062 * absf(sin(phase)) * walk
	for i in 2:
		model.shins[i].rotation.x = 0.54 * maxf(0, cos(phase) * (1 if i == 0 else -1)) * walk
	var recoil = sin(PI * flinch / 0.36)
	model.torso.rotation.x = -0.31 * recoil - 0.09 * walk
	model.torso.rotation.z = side * (0.17 * recoil + 0.045 * sin(phase) * walk)
	model.torso.rotation.y = 0.17 * cos(phase) * walk
	model.thighs[0].rotation.x = 0.69 * sin(phase) * walk
	model.thighs[1].rotation.x = -0.69 * sin(phase) * walk
	sync_zones()


func pursue(dt: float, elapsed: float, player: CharacterBody3D, aim_point: Vector3):
	flinch = maxf(0, flinch - dt)
	var delta = player.position - position
	delta.y = 0
	var d = delta.length()
	var dir = delta.normalized()
	var eye = position + Vector3.UP * 0.5
	var sees = (
		(
			get_world_3d()
			. direct_space_state
			. intersect_ray(PhysicsRayQueryParameters3D.create(eye, aim_point, 1, [get_rid()]))
			. get("collider")
		)
		== player
	)
	if d > 0.001:
		look_at(position + dir)
	velocity = (
		(
			dir * (1 if d > 13 or not sees else -0.24)
			+ dir.cross(Vector3.UP) * side * (0.44 if sees else 0.65)
		)
		* min(6, 3.4 + elapsed * 0.025)
	)
	if health.current < health.maximum:
		velocity *= 0.57
	if cd < profile.reaction_seconds or flinch > 0.22:
		velocity = Vector3.ZERO
	move_and_slide()
	if not sees or d > 54:
		cd = max(profile.reaction_seconds + 0.25, cd)
		return
	var prev = cd
	cd -= dt
	if prev >= profile.reaction_seconds and cd < profile.reaction_seconds:
		lock = aim_point
	if cd <= 0:
		var arm = model.arms[0] if model.arms[0].visible else model.arms[1]
		var muzzle = arm.to_global(Vector3(0, -0.28, -1.04))
		fired.emit(muzzle, lock)
		cd = (
			randf_range(profile.min_interval, profile.max_interval)
			+ (0.65 if health.current < health.maximum else 0.0)
		)
