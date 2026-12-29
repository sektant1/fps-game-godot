extends "res://src/render/geometry.gd"

const Projectile = preload("res://src/combat/projectile.gd")
const Timing = preload("res://src/combat/timing.gd")
const Controller = preload("res://src/player/controller.gd")
const Hunter = preload("res://src/actors/hunter.gd")
const Ragdoll = preload("res://src/actors/ragdoll.gd")
const HunterScene = preload("res://scenes/hunter.tscn")
@export var weapon_data: WeaponDefinition
@export var movement: MovementProfile
@export var encounter: EncounterProfile
var session := MatchState.new()
var motion := ViewMotion.new()
var weapon: Weapon
var district = preload("res://src/world/district.gd").new()
var rifle: Node3D
var hud = preload("res://src/ui/hud.gd").new()
var player = Controller.new()
var cam = Camera3D.new()
var hunters: Array[Hunter] = []
var shots = []
var spawn = 0.0
var sway = Vector2.ZERO
var stride = 0.0
var kick = 0.0
var kick_peak = 0.0
var shoulder_roll = 0.0
var rifle_report = AudioStreamPlayer.new()
var impact_sample: AudioStreamWAV
var action_sound = AudioStreamPlayer.new()
var effects = []
var trails = []
var hits = 0
var target_distance = 0
var drift = 0.0
var swing = Vector3.ZERO
var spring_speed = Vector3.ZERO
var pace = 0.0
var crouch = 0.0
var view_speed = 0.0
var impacts = preload("res://src/render/impact_effects.gd").new()
var rounds: Array[Projectile] = []


func _sparks(at, normal, tint, n, speed):
	var spray = CPUParticles3D.new()
	spray.emitting = false
	spray.one_shot = true
	spray.amount = n
	spray.lifetime = 0.36
	spray.explosiveness = 1
	spray.direction = normal
	spray.spread = 68
	spray.gravity = Vector3.DOWN * 12
	spray.initial_velocity_min = speed * 0.36
	spray.initial_velocity_max = speed
	spray.scale_amount_min = 0.42
	spray.scale_amount_max = 1.4
	spray.particle_flag_align_y = true
	var mesh = BoxMesh.new()
	mesh.size = Vector3(0.023, 0.21, 0.023)
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = mat
	spray.mesh = mesh
	var ramp = Gradient.new()
	ramp.colors = PackedColorArray([Color.WHITE, tint, Color(tint, 0)])
	ramp.offsets = PackedFloat32Array([0, 0.18, 1])
	spray.color_ramp = ramp
	put(self, spray, at)
	spray.finished.connect(spray.queue_free)
	spray.emitting = true


func _streak(a, b):
	var beam = box(self, (a + b) / 2, Vector3(0.026, 0.026, a.distance_to(b)), GOLD, true)
	beam.look_at(b)
	trails.append([beam, 0.095])


func _outlaw(bot):
	var coat = Color("492439")
	var torso = put(bot, Node3D.new(), Vector3.ZERO)
	drum(torso, Vector3(0, 0.19, 0), 0.46, 0.29, 0.82, coat, false, 8)
	drum(torso, Vector3(0, -0.33, 0.06), 0.29, 0.52, 0.57, coat, false, 8)
	drum(torso, Vector3(0, 0.5, 0), 0.34, 0.54, 0.26, VERMILION)
	var skull = put(torso, Node3D.new(), Vector3.UP * 0.84)
	oval(skull, Vector3(0, 0.0, 0), Vector3(0.57, 0.69, 0.61), INK)
	drum(skull, Vector3(0, 0.036, 0), 0.299, 0.299, 0.085, Color("b68550"))
	drum(skull, Vector3(0, 0.2, 0), 0.58, 0.49, 0.062, INK)
	drum(skull, Vector3(0, 0.33, 0), 0.226, 0.34, 0.266, INK)
	drum(skull, Vector3(0, 0.26, 0), 0.32, 0.33, 0.049, VERMILION)
	var legs = []
	var arms = []
	var shins = []
	for side in [-1, 1]:
		var leg = put(bot, Node3D.new(), Vector3(side * 0.197, -0.27, 0))
		legs.append(leg)
		drum(leg, Vector3(0, -0.2, 0), 0.166, 0.13, 0.42, INK, false, 7)
		var shin = put(leg, Node3D.new(), Vector3.DOWN * 0.4)
		shins.append(shin)
		drum(shin, Vector3(0, -0.23, 0), 0.13, 0.097, 0.48, INK, false, 7)
		oval(shin, Vector3(0, -0.47, -0.075), Vector3(0.271, 0.25, 0.48), INK)
		var arm = put(torso, Node3D.new(), Vector3(side * 0.41, 0.41, 0))
		arms.append(arm)
		bar(arm, Vector3.ZERO, Vector3(-side * 0.03, -0.29, -0.47), 0.138, coat)
		tube(arm, Vector3(-side * 0.03, -0.28, -0.65), 0.083, 0.63, INK)
		tube(arm, Vector3(-side * 0.03, -0.28, -0.96), 0.073, 0.08, CARBON)
	return {"torso": torso, "thighs": legs, "head": skull, "arms": arms, "shins": shins}


func _process(dt: float) -> void:
	if session.mode != MatchState.Mode.PLAYING and session.mode != MatchState.Mode.MENU:
		return
	var previous_zoom = session.zoom
	_pose(minf(dt, 0.05))
	if (
		session.mode == MatchState.Mode.PLAYING
		and (previous_zoom != session.zoom or session.hit > 0 or session.hurt > 0)
	):
		hud.queue_redraw()


func _fragment(p, vel, color, size, life):
	var part = box(self, p, size, color, true)
	effects.append([part, vel, life])


func _pose(dt):
	var speed = Vector2(player.velocity.x, player.velocity.z).length()
	pace = lerpf(
		pace,
		minf(speed / movement.run_speed, 1) if player.is_on_floor() and not player.sliding else 0.0,
		1 - exp(-11 * dt)
	)
	var run = pace
	view_speed = lerpf(view_speed, speed, 1 - exp(-9 * dt))
	var target = Vector3(
		-sway.x, -player.velocity.y * 0.003 + sway.y, player.velocity.dot(player.basis.x) * 0.006
	)
	# Keep the weapon spring stable when a frame spans multiple physics ticks.
	var steps = maxi(1, ceili(dt * 120))
	var step_dt = dt / steps
	for i in steps:
		spring_speed += ((target - swing) * 310 - 30 * spring_speed) * step_dt
		swing += spring_speed * step_dt
	stride += dt * speed * 1.27
	sway = sway.lerp(Vector2.ZERO, 1 - exp(-13 * dt))
	player.landing *= exp(-10 * dt)
	# Remove the previous offset before applying the next recoil sample.
	var pitch = clampf(cam.rotation.x - kick, -1.48, 1.48)
	var age = weapon.animation_time
	var shock = Timing.envelope(age, 0, 0.02, 0.034, 0.122)
	var climb = Timing.envelope(age, 0, 0.041, 0.059, 0.318)
	var settle = Timing.envelope(age, 0.228, 0.333, 0.346, 0.46)
	kick = clampf(kick_peak * (0.16 * shock + climb - 0.085 * settle), -1.48 - pitch, 1.48 - pitch)
	if not session.practice:
		kick = clampf(
			kick + session.zoom * 0.00115 * sin(session.elapsed * 1.63), -1.48 - pitch, 1.48 - pitch
		)
	cam.rotation.x = pitch + kick
	var lateral = 1 if weapon.fired % 2 else -1
	cam.rotation.y = lateral * kick_peak * (0.12 * climb - 0.06 * settle)
	cam.position.z = 0.023 * shock
	session.zoom = move_toward(
		session.zoom, 1 if weapon.aim > 0 else 0, dt * (4.0 if weapon.aim > 0 else 5.1)
	)
	crouch = lerpf(crouch, float(player.sliding), 1 - exp(-15 * dt))
	var slide = crouch
	var lean = clampf(player.velocity.dot(player.basis.x) / 16, -1, 1)
	shoulder_roll = lerpf(
		shoulder_roll, (-0.022 * lean - 0.036 * slide) * (1 - session.zoom), 1 - exp(-12 * dt)
	)
	cam.rotation.z = shoulder_roll + lateral * kick_peak * (0.29 * shock - 0.08 * settle)
	cam.position.y = lerpf(
		cam.position.y,
		0.67 - 0.64 * slide - player.landing + 0.014 * sin(stride * 2) * run * (1 - session.zoom),
		1 - exp(-24 * dt)
	)
	cam.fov = (
		lerpf(
			session.profile.fov + clampf(view_speed - movement.run_speed, 0, 9) * 0.42,
			weapon_data.scoped_fov,
			smoothstep(0.16, 1, session.zoom)
		)
		+ shock * (0.85 - 0.62 * session.zoom)
	)
	rifle.visible = session.zoom < 0.86
	motion.elapsed = session.elapsed
	motion.zoom = session.zoom
	motion.crouch = crouch
	motion.stride = stride
	motion.swing = swing
	motion.dashing = player.dash > movement.dash_recovery
	motion.diving = player.diving
	motion.landing = player.landing
	motion.playing = session.mode == MatchState.Mode.PLAYING
	rifle.animate_weapon(dt, run, slide, motion)
	for i in range(trails.size() - 1, -1, -1):
		var trail = trails[i]
		trail[1] -= dt
		if trail[1] <= 0:
			trail[0].queue_free()
			trails.remove_at(i)
		else:
			trail[0].scale = Vector3(trail[1] * 9, trail[1] * 9, 1)
	for i in range(effects.size() - 1, -1, -1):
		var fx = effects[i]
		fx[0].position += fx[1] * dt
		fx[0].rotation += Vector3(11, 7, 4) * dt
		fx[1].y -= 18 * dt
		fx[2] -= dt
		fx[0].scale = Vector3.ONE * clampf(fx[2] * 9, 0.01, 1)
		if fx[2] <= 0:
			fx[0].queue_free()
			effects.remove_at(i)


func _metal_click():
	var sound = AudioStreamWAV.new()
	sound.mix_rate = 24000
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	var data = PackedByteArray()
	data.resize(4800)
	var noise = RandomNumberGenerator.new()
	noise.seed = 612
	for i in 2400:
		var t = i / 24000.0
		var tick = noise.randf_range(-1, 1) * exp(-280 * t)
		var ring = sin(TAU * 1173 * t) + 0.6 * sin(TAU * 2467 * t)
		var body = sin(TAU * 364 * t) * exp(-86 * t)
		data.encode_s16(i * 2, int(11200 * (tick + 0.27 * ring * exp(-61 * t) + body)))
	sound.data = data
	return sound


func _play_action(pitch: float):
	action_sound.pitch_scale = pitch
	action_sound.play()


func _transient(impact):
	var rng = RandomNumberGenerator.new()
	rng.seed = 887
	var sample = AudioStreamWAV.new()
	sample.mix_rate = 24000
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	var pcm = PackedByteArray()
	var frames = 4800 if impact else 16800
	pcm.resize(frames * 2)
	var low = 0.0
	var phase = 0.0
	for i in frames:
		var t = i / 24000.0
		var noise = rng.randf_range(-1, 1)
		low += 0.142 * (noise - low)
		phase += TAU * (58 + 142 * exp(-55 * t)) / 24000.0
		var pressure = sin(phase) * 0.71 + low * 2.2
		var wave = (
			pressure * exp(-t * (30 if impact else 15)) + noise * exp(-t * (110 if impact else 62))
		)
		if not impact:
			wave += low * 0.94 * exp(-6 * t)
			for delay in [1704, 3168, 5088]:
				if i >= delay:
					wave += pcm.decode_s16((i - delay) * 2) / 155000.0
		pcm.encode_s16(i * 2, int(tanh(wave) * 28400 * (1 - smoothstep(frames - 600, frames, i))))
	sample.data = pcm
	return sample


func _ready() -> void:
	# Only the session needs to receive resume/menu input while paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	child_entered_tree.connect(func(child): child.process_mode = Node.PROCESS_MODE_PAUSABLE)
	if not (
		weapon_data
		and movement
		and encounter
		and weapon_data.valid()
		and movement.valid()
		and encounter.valid()
	):
		push_error("Invalid gameplay resources on main.tscn")
		get_tree().quit(1)
		return
	player.profile = movement
	player.health = Health.new(encounter.player_health)
	weapon = Weapon.new(weapon_data)
	weapon.discharged.connect(_launch)
	weapon.action_clicked.connect(_play_action)
	weapon.ejected.connect(_eject_case)
	rifle = weapon_data.view_scene.instantiate()
	add_child(impacts)
	impacts.setup(player)
	add_child(rifle_report)
	add_child(action_sound)
	action_sound.stream = _metal_click()
	action_sound.volume_db = -15
	rifle_report.bus = &"Master"
	rifle_report.stream = _transient(false)
	rifle_report.max_polyphony = 2
	rifle_report.volume_db = -5
	impact_sample = _transient(true)
	add_child(hud)
	var folder = OS.get_environment("DEAD_AIR_TEST_DIR")
	if get_tree().get_script() == null:
		folder = "user://"
	elif folder.is_empty():
		folder = "user://test_profiles"
	session.profile = ProfileStore.new(folder)
	session.record_prefix = "%s/%s/" % [encounter.id, weapon_data.id]
	session.saved_run = session.profile.load_run(self)
	hud.setup(session)
	Input.use_accumulated_input = false
	seed(818)
	add_child(district)
	district.build(cam, hud.type_display)
	put(self, player, Vector3(0, 1, 8))
	player.hitbox = solid(player, Vector3(0.75, 1.8, 0.75))
	player.slide_sparks.connect(func(at, normal): _sparks(at, normal, GOLD, 2, 2))
	player.dive_landed.connect(_on_dive_landed)
	put(player, cam, Vector3.UP * 0.67)
	cam.fov = session.profile.fov
	district.add_rain(player)
	put(cam, rifle, Vector3.ZERO)
	rifle.build(cam, hud.type_display, weapon)
	_pose(0.016)
	player.reset_physics_interpolation()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	randomize()


func hunt(p: Vector3):
	var hunter = HunterScene.instantiate()
	put(self, hunter, p)
	hunter.setup(_outlaw(hunter), encounter)
	hunter.damaged.connect(_strike.bind(hunter))
	hunter.fired.connect(_enemy_fire)
	hunters.append(hunter)


func restore_tracer(point: Vector3, angles: Vector3, ttl: float) -> void:
	var tracer = box(self, point, Vector3(0.018, 0.018, 0.45), GOLD, true)
	tracer.rotation = angles
	shots.append([tracer, ttl])


func _enemy_fire(muzzle: Vector3, target: Vector3):
	var tracer = box(self, muzzle, Vector3(0.018, 0.018, 0.45), GOLD, true)
	tracer.look_at(target)
	shots.append([tracer, 2.0])


func _ray(a, b, ignore):
	return get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(
			a, b, 1, [ignore.get_rid()] if ignore is CollisionObject3D else []
		)
	)


func _resume():
	get_tree().paused = false
	session.mode = MatchState.Mode.PLAYING
	hud.queue_redraw()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _menu_input(e: InputEvent):
	if session.mode in [MatchState.Mode.MENU, MatchState.Mode.PAUSED] and hud.adjust_settings(e):
		return
	if session.mode == MatchState.Mode.PAUSED:
		if not session.practice and e.is_action_pressed("save_run"):
			session.profile.save_run(self)
			hud.queue_redraw()
		elif e.is_action_pressed("menu"):
			get_tree().paused = false
			get_tree().reload_current_scene()
		elif e.is_action_pressed("fire"):
			_resume()
		return
	if session.mode != MatchState.Mode.MENU:
		if e.is_action_pressed("fire"):
			get_tree().reload_current_scene()
		return
	if e.is_action_pressed("resume_run"):
		if RunSnapshot.restore(session.saved_run, self):
			_resume()
	elif e.is_action_pressed("drill") or e.is_action_pressed("range"):
		session.long_range = e.is_action_pressed("range")
		session.practice = true
		for cover in get_tree().get_nodes_in_group("range_cover"):
			cover.position.x = 7.0 * signf(cover.position.x)
			cover.reset_physics_interpolation()
		_resume()
	elif e.is_action_pressed("fire"):
		for x in [-4, 0, 4].slice(0, encounter.max_hunters):
			hunt(Vector3(x, 1.25, -22 - abs(x) * 3))
		_resume()


func _input(e: InputEvent) -> void:
	if session.mode != MatchState.Mode.PLAYING:
		_menu_input(e)
		return
	if e.is_action_pressed("ui_cancel"):
		session.mode = MatchState.Mode.PAUSED
		get_tree().paused = true
		hud.queue_redraw()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if e is InputEventMouseMotion:
		sway = (sway + e.relative * 0.00055).limit_length(0.052)
		var sens = (
			0.0018
			* session.profile.sensitivity
			* tan(deg_to_rad(cam.fov) * 0.5)
			/ tan(deg_to_rad(session.profile.fov) * 0.5)
		)
		player.rotate_y(-e.relative.x * sens)
		cam.rotation.x = clamp(cam.rotation.x - e.relative.y * sens, -1.48, 1.48)
	if e.is_action_pressed("fire"):
		fire()
	if e.is_action_pressed("reload"):
		weapon.reload()
	if not session.practice:
		player.handle_action(e)


func _on_dive_landed(at: Vector3):
	_sparks(at - Vector3.UP * 0.83, Vector3.UP, ICE, 24, 6)
	for i in 20:
		_fragment(
			at - Vector3.UP * 0.8,
			Vector3(9, 2, 0).rotated(Vector3.UP, i * TAU / 20),
			ICE,
			Vector3.ONE * 0.075,
			0.24
		)


func fire() -> void:
	weapon.fire()


func _launch() -> void:
	var dir = -cam.global_basis.z
	var scoped = Input.is_action_pressed("aim")
	if not session.practice:
		var cone = weapon_data.spread(
			session.zoom, player.velocity.length() / movement.run_speed, not player.is_on_floor()
		)
		var disk = Vector2.from_angle(randf() * TAU) * sqrt(randf()) * cone
		dir += cam.global_basis * Vector3(disk.x, disk.y, 0)
	var origin = cam.global_position - cam.global_basis.y * weapon_data.sight_height
	var velocity = weapon_data.launch(dir, cam.global_basis.y) + player.velocity
	var bullet = Projectile.new(origin, velocity, player.get_rid(), weapon_data.ammunition)
	bullet.quick = scoped and weapon.aim < 0.34
	bullet.scoped = scoped
	bullet.slide = player.sliding
	bullet.air = not player.is_on_floor() and abs(player.velocity.y) > 2
	bullet.trail_start = cam.to_global(Vector3(0.19, -0.15, -0.85))
	rounds.append(bullet)
	kick_peak = lerpf(weapon_data.hip_kick, weapon_data.aimed_kick, session.zoom)
	rifle_report.pitch_scale = 1.0 + 0.016 * sin(weapon.fired * 2.4)
	rifle_report.play()


func flight(dt: float) -> void:
	if rounds.is_empty():
		return
	var space = get_world_3d().direct_space_state
	for i in range(rounds.size() - 1, -1, -1):
		var bullet = rounds[i]
		bullet.life += dt
		bullet.remaining = dt
		while bullet.remaining > 0.000001:
			var result = bullet.advance(space)
			var end = bullet.position
			if not bullet.scoped and bullet.trail_start.distance_to(end) > 0.05:
				_streak(bullet.trail_start, end)
			bullet.trail_start = end
			if result.is_empty():
				break
			var h = result.collider as Hunter
			if h == null:
				_sparks(end, result.normal, GOLD, 16, 8)
				for shard in 5:
					_fragment(
						end,
						result.normal * 3 + Vector3(randf_range(-2, 2), 2, randf_range(-2, 2)),
						CARBON,
						Vector3.ONE * 0.062,
						0.27
					)
				bullet.life = bullet.ammunition.lifetime
				break
			bullet.count += 1
			if bullet.count == 1:
				hits += 1
			var zone = h.zones[result.shape].name
			var event = DamageEvent.new(bullet.ammunition, zone, result.shape, end, bullet.velocity)
			h.receive(event, session.practice)
			if event.lethal:
				_award(h, bullet, zone == "head")
			else:
				session.kill_confirmed = false
				session.hit = 0.18
			if session.practice or not bullet.penetrate(h.get_rid(), zone):
				bullet.life = bullet.ammunition.lifetime
				break
		if bullet.life >= bullet.ammunition.lifetime:
			rounds.remove_at(i)


func _strike(event: DamageEvent, h: Hunter):
	var head = event.zone == "head"
	var point = event.point
	var direction = event.velocity.normalized()
	var force = event.force
	var strike_audio = put(self, AudioStreamPlayer3D.new(), point)
	strike_audio.stream = impact_sample
	strike_audio.unit_size = 12
	strike_audio.volume_db = -4
	strike_audio.pitch_scale = 1.4 if head else 0.91
	strike_audio.finished.connect(strike_audio.queue_free)
	strike_audio.play()
	impacts.blood_spray(point, direction, force, head, h)
	break_impact(h, event.shape_index, point, direction, force, event.shattered)
	if not event.lethal:
		return
	var doll = Ragdoll.new()
	add_child(doll)
	doll.setup(
		h.model, h.velocity, point, direction, force, player, 1.3 if session.practice else 5.0
	)


func _award(h, bullet, head):
	session.award(bullet.quick, head, bullet.air or bullet.slide, bullet.count)
	player.health.heal(encounter.heal_per_kill)
	h.collision_layer = 0
	_remove_hunter(h)


func _remove_hunter(h):
	hunters.erase(h)
	h.queue_free()


func _physics_process(dt: float) -> void:
	if session.mode != MatchState.Mode.PLAYING:
		return
	session.elapsed += dt
	if (session.hit > 0 and session.hit <= dt) or (session.hurt > 0 and session.hurt <= dt):
		hud.queue_redraw()
	session.hit = maxf(0, session.hit - dt)
	session.hurt = maxf(0, session.hurt - dt)
	spawn = maxf(0, spawn - dt)
	weapon.step(dt, Input.is_action_pressed("aim"))
	for hunter in hunters:
		hunter.animate(dt)
	flight(dt)
	impacts.step(dt)
	if session.practice:
		_tick_drill(dt)
	else:
		player.step(dt, weapon.aim > 0)
		_tick_encounter(dt)


func _tick_drill(dt: float) -> void:
	if session.kills >= encounter.target_count:
		session.finish()
		hud.queue_redraw()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif hunters.is_empty():
		if session.long_range:
			target_distance = encounter.distances[session.kills % encounter.distances.size()]
			drift = randf_range(-2.8, 2.8)
			hunt(Vector3(sin(drift) * 4, 1.25, 8 - target_distance))
			hunters[0].velocity.x = cos(drift) * 4.88
		else:
			hunt(Vector3(randf_range(-5, 5), randf_range(1.3, 5), randf_range(-26, -3)))
	elif session.long_range:
		drift += dt * 1.22
		hunters[0].position.x = sin(drift) * 4
		hunters[0].velocity.x = cos(drift) * 4.88


func _tick_encounter(dt: float) -> void:
	if spawn <= 0 and hunters.size() < min(encounter.max_hunters, 3 + int(session.elapsed / 18)):
		var p = (
			player.position
			+ Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(24, 46)
		)
		p.y = 1.25
		if p.length() < 122 and not _ray(p + Vector3.UP * 20, p - Vector3.UP, player):
			hunt(p)
			spawn = encounter.spawn_interval
	for i in range(hunters.size() - 1, -1, -1):
		var hunter = hunters[i]
		if hunter.position.distance_squared_to(player.position) > 85 * 85:
			_remove_hunter(hunter)
		else:
			hunter.pursue(dt, session.elapsed, player, cam.global_position)
	_advance_tracers(dt)


func _advance_tracers(dt: float):
	for i in range(shots.size() - 1, -1, -1):
		var shot = shots[i]
		var obj = shot[0]
		var dest = obj.position - obj.basis.z * dt * encounter.shot_speed
		var result = _ray(obj.position, dest, obj)
		shot[1] -= dt
		obj.position = dest
		if result or shot[1] <= 0:
			if result.get("collider") == player and player.dash <= movement.dash_recovery:
				player.health.damage(encounter.shot_damage)
				session.hurt = 0.32
				if player.health.current == 0:
					session.finish()
					hud.queue_redraw()
					Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			obj.queue_free()
			shots.remove_at(i)


func _eject_case():
	var brass = put(self, RigidBody3D.new(), rifle.to_global(Vector3(0.09, 0.025, -0.154)))
	brass.mass = 0.012
	brass.continuous_cd = true
	brass.physics_material_override = PhysicsMaterial.new()
	brass.physics_material_override.bounce = 0.42
	brass.add_collision_exception_with(player)
	solid(brass, Vector3(0.009, 0.009, 0.028))
	tube(brass, Vector3.ZERO, 0.0045, 0.028, Color("ad8446"))
	tube(brass, Vector3(0, 0, -0.015), 0.003, 0.004, Color("b58042"))
	brass.linear_velocity = player.velocity + cam.global_basis * Vector3(1.82, 1.56, -1.35)
	brass.angular_velocity = Vector3(13, 18, -4)
	brass.collision_layer = 2
	get_tree().create_timer(2.6, false).timeout.connect(brass.queue_free)


func break_impact(h, index, point, direction, force, shattered):
	var torso = h.model.torso
	var part = h.zones[index].part
	var zone = h.zones[index].name
	var arm_hit = zone == "arms"
	var center = point
	var wound_parent = part
	var wound = point + direction * 0.08
	if shattered:
		center = part.global_position
		part.visible = false
		h.zones[index].shape.disabled = true
		wound_parent = torso
		if zone == "head":
			wound = torso.to_global(Vector3.UP * 0.60)
		elif arm_hit:
			wound = part.global_position
			center = part.to_global(Vector3(0, -0.15, -0.25))
		else:
			wound_parent = part.get_parent()
			wound = part.global_position
			center = part.to_global(Vector3.DOWN * 0.25)
	else:
		# Bring the contact inside the rounded model behind the box collider.
		var local = part.to_local(point)
		var radius = 0.30 if zone == "head" else (0.40 if zone == "torso" else 0.14)
		var radial = Vector2(local.x, local.z).normalized() * radius
		if not arm_hit:
			wound = part.to_global(Vector3(radial.x, local.y, radial.y))
	var size = 0.30 if shattered else 0.15 * force
	oval(
		wound_parent,
		wound_parent.to_local(wound),
		Vector3(size, size * 0.68, size),
		Color("670810")
	)
	var extent = Vector3(0.28, 0.32, 0.28) if zone == "head" else Vector3(0.13, 0.26, 0.13)
	if arm_hit:
		extent = Vector3(0.13, 0.16, 0.26)
	impacts.fragments(
		center, extent if shattered else Vector3.ONE * 0.07, h.velocity, direction, force, shattered
	)
