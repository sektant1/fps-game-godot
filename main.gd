extends "res://src/render/geometry.gd"

const Air = preload("res://src/render/atmosphere.gd")
const Highrise = preload("res://src/world/highrise.gd")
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
var inventory = preload("res://src/combat/inventory.gd").new()
var panel = preload("res://src/ui/inventory_panel.gd").new()
var views := {}
var weapon: Weapon
var district = Highrise.new()
var rifle: Node3D
var hud = preload("res://src/ui/hud.gd").new()
var player = Controller.new()
var cam = Camera3D.new()
var body_camera = preload("res://src/render/body_camera.gd").new()
var hunters: Array[Hunter] = []
var shots = []
var spawn = 0.0
var sway = Vector2.ZERO
var stride = 0.0
var kick = 0.0
var kick_peak = 0.0
var shoulder_roll = 0.0
var foley = preload("res://src/player/foley.gd").new()
var rifle_report = AudioStreamPlayer.new()
var impact_sample: AudioStreamWAV
var action_sound = AudioStreamPlayer.new()
var effects = []
var trails = preload("res://src/render/shot_trails.gd").new()
var hits = 0
var target_distance = 0
var drift = 0.0
var swing = Vector3.ZERO
var spring_speed = Vector3.ZERO
var pace = 0.0
var crouch = 0.0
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


# The mesh is independent of the collision and ragdoll pivots.
func _outlaw(bot):
	var gear = preload("res://src/actors/resident.gd").build(Color("5c4f45"), 2, true, true)
	var torso = put(bot, Node3D.new(), Vector3.ZERO)
	var skull = put(torso, Node3D.new(), Vector3.UP * .84)
	var coat = gear.get_node("Coat")
	var head = coat.get_node("Head")
	head.reparent(skull, false)
	head.position = Vector3(0, -.026, -.052)
	head.rotation.y = PI
	head.scale = Vector3.ONE * 1.78
	box(skull, Vector3(0, -.005, -.303), Vector3(.24, .038, .012), RED, true)
	var legs = []
	var arms = []
	var shins = []
	for side in [-1, 1]:
		var key = "Left" if side < 0 else "Right"
		var leg = put(bot, Node3D.new(), Vector3(side * .17, -.27, 0))
		var shin = put(leg, Node3D.new(), Vector3.DOWN * .4)
		var arm = put(torso, Node3D.new(), Vector3(side * .39, .37, 0))
		legs.append(leg)
		shins.append(shin)
		arms.append(arm)
		var pants = gear.get_node(key)
		var boot = pants.get_node(key + "Shin")
		boot.reparent(shin, false)
		boot.position = Vector3.ZERO
		boot.rotation.y = PI
		boot.scale = Vector3(1.52, 1.27, 1.52)
		pants.reparent(leg, false)
		pants.position = Vector3.ZERO
		pants.scale = Vector3(1.58, 1.12, 1.56)
		coat.get_node(key + "Arm").free()
		var sleeve = gear.get_node(key + "Guard")
		sleeve.reparent(arm, false)
	coat.reparent(torso, false)
	coat.position = Vector3.UP * .053
	coat.rotation.y = PI
	coat.scale = Vector3(1.73, 1.65, 1.54)
	gear.free()
	var carbine = put(
		torso, preload("res://art/highrise/smg.glb").instantiate(), Vector3(-.055, .17, -.72)
	)
	carbine.scale = Vector3.ONE * .83
	carbine.get_node("Mag").position = Vector3(0, -.2, -.174)
	return {
		"carbine": carbine,
		"torso": torso,
		"thighs": legs,
		"head": skull,
		"arms": arms,
		"shins": shins
	}


func _process(dt: float) -> void:
	panel.sync()
	if panel.open:
		return
	if session.mode != MatchState.Mode.PLAYING and session.mode != MatchState.Mode.MENU:
		return
	_pose(minf(dt, 0.05))
	if session.mode == MatchState.Mode.PLAYING and (session.hit > 0 or session.hurt > 0):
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
	var target = Vector3(
		-sway.x, -player.velocity.y * 0.003 + sway.y, player.velocity.dot(player.basis.x) * 0.006
	)
	# Keep the weapon spring stable when a frame spans multiple physics ticks.
	var steps = maxi(1, ceili(dt * 120))
	var step_dt = dt / steps
	for i in steps:
		spring_speed += ((target - swing) * 310 - 30 * spring_speed) * step_dt
		swing += spring_speed * step_dt
	stride += dt * speed * lerpf(1.95, 1.31, run)
	foley.walk(stride, player)
	sway = sway.lerp(Vector2.ZERO, 1 - exp(-13 * dt))
	player.landing *= exp(-10 * dt)
	# Remove the previous offset before applying the next recoil sample.
	var pitch = clampf(cam.rotation.x - kick, -1.48, 1.48)
	var age = weapon.animation_time if inventory.active >= 0 else Timing.CYCLE
	var shock = Timing.envelope(age, 0, 0.013, 0.024, 0.089)
	var vibration = sin(age * 114.0) * exp(-age * 23.0)
	var free_view = 1.0 - session.zoom
	var breath = sin(session.elapsed * 1.63)
	var step_roll = sin(stride) * run
	var climb = Timing.envelope(age, 0, 0.041, 0.059, 0.318)
	var settle = Timing.envelope(age, 0.228, 0.333, 0.346, 0.46)
	kick = clampf(
		kick_peak * (0.13 * shock + 0.86 * climb - 0.074 * settle + vibration * 0.095),
		-1.48 - pitch,
		1.48 - pitch
	)
	if not session.practice:
		kick = clampf(
			(
				kick
				+ (weapon.climb if inventory.active >= 0 else 0.0)
				+ session.zoom * 0.00115 * sin(session.elapsed * 1.63)
			),
			-1.48 - pitch,
			1.48 - pitch
		)
	cam.rotation.x = pitch + kick
	var lateral = sin(weapon.fired * 2.4)
	cam.rotation.y = lateral * kick_peak * (0.12 * climb - 0.06 * settle)
	cam.position.z = 0.019 * shock + 0.005 * vibration
	cam.position.x = player.lean * 0.41 + 0.026 * step_roll * free_view
	session.zoom = move_toward(
		session.zoom, 1 if weapon.aim > 0 else 0, dt * (3.55 if weapon.aim > 0 else 4.0)
	)
	crouch = lerpf(crouch, float(player.sliding), 1 - exp(-15 * dt))
	var slide = crouch
	var lean = clampf(player.velocity.dot(player.basis.x) / 16, -1, 1)
	shoulder_roll = lerpf(
		shoulder_roll,
		(
			(
				(
					-0.035 * lean
					- 0.036 * slide
					+ 0.011 * step_roll
					+ 0.08 * swing.x
					+ 0.002 * breath
				)
				* free_view
			)
			- 0.135 * player.lean
		),
		1 - exp(-12 * dt)
	)
	cam.rotation.z = shoulder_roll + lateral * kick_peak * (0.29 * shock - 0.08 * settle)
	cam.position.y = lerpf(
		cam.position.y,
		(
			0.67
			- maxf(0.64 * slide, 1.8 - player.HEIGHTS[player.stance])
			- player.landing
			+ (0.022 * sin(stride * 2) * run + 0.005 * breath) * free_view
		),
		1 - exp(-24 * dt)
	)
	cam.fov = session.profile.fov
	body_camera.update_lens(session, shock, age)
	motion.packing = move_toward(motion.packing, float(inventory.packing), dt * 4.6)
	motion.elapsed = session.elapsed
	motion.zoom = session.zoom
	motion.crouch = crouch
	motion.stride = stride
	motion.swing = swing
	motion.dashing = player.dash > movement.dash_recovery or player.sprinting
	motion.diving = player.diving
	motion.landing = player.landing
	motion.playing = session.mode == MatchState.Mode.PLAYING
	if inventory.active >= 0:
		rifle.animate_weapon(dt, run, slide, motion)
	if inventory.active >= 0 and rifle.has_method("support_on"):
		rifle.support_on(district.bench if district is Highrise else null, dt)
	trails.draw_frame(cam, dt)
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


func _impact_sound():
	var rng = RandomNumberGenerator.new()
	rng.seed = 887
	var sample = AudioStreamWAV.new()
	sample.mix_rate = 24000
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	var pcm = PackedByteArray()
	var frames = 4800
	pcm.resize(frames * 2)
	var low = 0.0
	var phase = 0.0
	for i in frames:
		var t = i / 24000.0
		var noise = rng.randf_range(-1, 1)
		low += 0.142 * (noise - low)
		phase += TAU * (58 + 142 * exp(-55 * t)) / 24000.0
		var pressure = sin(phase) * 0.71 + low * 2.2
		var wave = pressure * exp(-t * 30) + noise * exp(-t * 110)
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
	add_child(inventory)
	inventory.setup(weapon_data, player)
	inventory.selected.connect(_equip)
	for item in inventory.items:
		item.discharged.connect(_launch)
		item.action_clicked.connect(_play_action)
		item.ejected.connect(_eject_case)
	weapon = inventory.items[0]
	add_child(trails)
	trails.smoke.set_shader_parameter("wind", Highrise.WIND)
	add_child(impacts)
	impacts.setup(player)
	add_child(foley)
	add_child(rifle_report)
	add_child(action_sound)
	action_sound.stream = _metal_click()
	action_sound.volume_db = -13
	action_sound.max_polyphony = 3
	rifle_report.bus = &"Master"
	rifle_report.stream = foley.report()
	rifle_report.max_polyphony = 2
	rifle_report.volume_db = -5
	impact_sample = _impact_sound()
	add_child(body_camera)
	add_child(hud)
	var folder = OS.get_environment("DEAD_AIR_TEST_DIR")
	if get_tree().get_script() == null:
		folder = "user://"
	elif folder.is_empty():
		folder = "user://test_profiles"
	session.profile = ProfileStore.new(folder)
	session.record_prefix = "%s/%s/" % [encounter.id, weapon_data.id]
	hud.setup(session)
	Input.use_accumulated_input = false
	var deployment = (
		get_tree().get_meta("deployment", null) if get_tree().has_meta("deployment") else null
	)
	if deployment:
		get_tree().remove_meta("deployment")
		district.free()
		district = preload("res://src/world/valley.gd").new()
		district.raid = true
		session.raid = preload("res://src/combat/raid.gd").new()
		randomize()
	else:
		seed(818)
	add_child(district)
	district.build(cam, hud.type_display)
	if not deployment:
		session.saved_run = session.profile.load_run(self)
	put(self, player, Vector3(0, 1, 7.46))
	player.hitbox = solid(player, Vector3(0.75, 1.8, 0.75))
	player.slide_sparks.connect(func(at, normal): _sparks(at, normal, GOLD, 2, 2))
	player.dive_landed.connect(_on_dive_landed)
	put(player, cam, Vector3.UP * 0.67)
	body_camera.setup(cam, self)
	cam.fov = session.profile.fov
	player.collision_mask |= 2
	cam.rotation.x = -0.31
	district.add_rain(player)
	add_child(panel)
	panel.setup(inventory, session)
	_equip(0)
	if deployment:
		session.raid.start(self, deployment)
	_pose(0.016)
	player.reset_physics_interpolation()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	randomize()


func _equip(id: int):
	session.zoom = 0
	kick_peak = 0
	if rifle:
		rifle.hide()
		rifle.lamp.light_energy = 0
		if rifle.optic:
			rifle.optic.focus(0)
	if id < 0:
		return
	weapon = inventory.items[id]
	weapon_data = weapon.definition
	if not views.has(id):
		var view = weapon_data.view_scene.instantiate()
		put(cam, view, Vector3.ZERO)
		view.build(cam, hud.type_display, weapon)
		views[id] = view
	rifle = views[id]
	motion.packing = 0
	motion.zoom = 0
	rifle.animate_weapon(0.0, pace, 0.0, motion)
	rifle.show()


func use_district():
	session.operation.enabled = false
	trails.smoke.set_shader_parameter("wind", Vector3.ZERO)
	district.free()
	district = preload("res://src/world/district.gd").new()
	add_child(district)
	district.build(cam, hud.type_display)
	cam.rotation.x = 0
	player.collision_mask = 1


func hunt(p: Vector3):
	var hunter = HunterScene.instantiate()
	put(self, hunter, p)
	hunter.setup(_outlaw(hunter), encounter)
	hunter.damaged.connect(_strike.bind(hunter))
	hunter.fired.connect(_enemy_fire)
	hunters.append(hunter)


func restore_tracer(point: Vector3, angles: Vector3, ttl: float) -> void:
	var tracer = put(self, Node3D.new(), point)
	tracer.rotation = angles
	shots.append([tracer, ttl])


func _enemy_fire(muzzle: Vector3, target: Vector3):
	Air.puff(self, muzzle, muzzle.direction_to(target), Color(.61, .65, .71, .46), .69, .5)
	var flare = put(self, MeshInstance3D.new(), muzzle)
	flare.mesh = QuadMesh.new()
	flare.mesh.size = Vector2.ONE * .47
	flare.material_override = material("muzzle")
	flare.material_override.set_shader_parameter("energy", 1.0)
	flare.look_at(cam.global_position)
	var fade = flare.create_tween()
	fade.tween_method(
		func(power): flare.material_override.set_shader_parameter("energy", power), 1., 0., .068
	)
	fade.tween_callback(flare.queue_free)
	var light = put(self, OmniLight3D.new(), muzzle)
	light.light_color = GOLD
	light.omni_range = 3.6
	light.light_energy = 4.8
	var pulse = light.create_tween()
	pulse.tween_property(light, "light_energy", 0., .09)
	pulse.tween_callback(light.queue_free)
	var tracer = put(self, Node3D.new(), muzzle)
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
	if session.raid:
		if session.mode == MatchState.Mode.PAUSED:
			if session.raid.result != "":
				if e.is_action_pressed("interact"):
					get_tree().paused = false
					session.mode = MatchState.Mode.PLAYING
					session.raid.finish(
						self,
						session.raid.hold >= 3 and session.raid.hp > 0 and session.raid.clock > 0
					)
			elif e.is_action_pressed("menu"):
				get_tree().paused = false
				session.mode = MatchState.Mode.PLAYING
				session.raid.finish(self, false)
				hud.queue_redraw()
			elif e.is_action_pressed("fire"):
				_resume()
		elif e.is_action_pressed("fire"):
			get_tree().change_scene_to_file("res://village.tscn")
		return
	if session.mode == MatchState.Mode.MENU and e.is_action_pressed("home"):
		get_tree().change_scene_to_file("res://village.tscn")
		return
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
		player.position.z = 8.0
		player.reset_physics_interpolation()
		use_district()
		for cover in get_tree().get_nodes_in_group("range_cover"):
			cover.position.x = 7.0 * signf(cover.position.x)
			cover.reset_physics_interpolation()
		_resume()
	elif e.is_action_pressed("fire"):
		for i in mini(3, encounter.max_hunters):
			_spawn_patrol()
		spawn = 0.45
		_resume()


func _input(e: InputEvent) -> void:
	if session.mode != MatchState.Mode.PLAYING:
		_menu_input(e)
		return
	if e.is_action_released("fire"):
		inventory.trigger = false
	if panel.handle(e):
		return
	if e.is_action_pressed("ui_cancel"):
		inventory.trigger = false
		session.mode = MatchState.Mode.PAUSED
		get_tree().paused = true
		hud.queue_redraw()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if session.raid:
		inventory.ammo_action(e)
		session.raid.interact(self, e)
	if e.is_action_pressed("flashlight"):
		body_camera.torch.visible = not body_camera.torch.visible
	if e.is_action_pressed("laser"):
		body_camera.laser = not body_camera.laser
	if e is InputEventMouseMotion:
		sway = (sway + e.relative * 0.00055).limit_length(0.052)
		var sens = (
			0.0018
			* session.profile.sensitivity
			* lerpf(1.0, 0.29, smoothstep(0.52, 1.0, session.zoom))
		)
		player.rotate_y(-e.relative.x * sens)
		cam.rotation.x = clamp(cam.rotation.x - e.relative.y * sens, -1.48, 1.48)
	if e.is_action_pressed("fire"):
		inventory.trigger = inventory.active >= 0
		fire()
	if e.is_action_pressed("reload") and inventory.active >= 0:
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
	if inventory.active >= 0 and not panel.open:
		weapon.fire()


func _aim_direction() -> Vector3:
	var lag := Vector2(swing.x, swing.y).limit_length(0.038) * (1.0 - session.zoom)
	if session.practice:
		lag = Vector2.ZERO
	return (cam.global_basis * Vector3(lag.x, lag.y, -1)).normalized()


func _launch() -> void:
	if district is Highrise:
		session.operation.on_shot()
	var dir = _aim_direction()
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
	if not scoped and rifle.has_method("muzzle_position"):
		bullet.trail_start = rifle.muzzle_position()
	var vapor = Air.puff(
		self,
		rifle.muzzle_position(),
		dir,
		Color(.64, .68, .73, .21),
		.41 if weapon_data.bolt_action else .26,
		.47
	)
	vapor.layers = 1 << 8
	rounds.append(bullet)
	kick_peak = lerpf(weapon_data.hip_kick, weapon_data.aimed_kick, session.zoom)
	rifle_report.pitch_scale = weapon_data.report_pitch + 0.016 * sin(weapon.fired * 2.4)
	rifle_report.play()


func flight(dt: float) -> void:
	if rounds.is_empty():
		return
	var space = get_world_3d().direct_space_state
	for i in range(rounds.size() - 1, -1, -1):
		var bullet = rounds[i]
		bullet.remaining = minf(dt, bullet.ammunition.lifetime - bullet.life)
		bullet.life += bullet.remaining
		while bullet.remaining > 0.000001:
			var wind := (
				Highrise.WIND if district is Highrise and bullet.position.z < 6.34 else Vector3.ZERO
			)
			var result = bullet.advance(space, wind)
			var end = bullet.position
			trails.record(bullet.trail_start, end, bullet.scoped, bullet.get_instance_id())
			bullet.trail_start = end
			if result.is_empty():
				continue
			if result.collider is Highrise.Pane:
				if bullet.cross_window(result.collider, result.normal):
					continue
				bullet.life = bullet.ammunition.lifetime
				break
			var h = result.collider as Hunter
			if h == null:
				_surface_hit(result, end)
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


func _surface_hit(result, at):
	var normal = result.normal
	var kind = result.collider.get_meta("surface", "stone")
	var color = Color("b38759") if kind == "wood" else Color("878380")
	var chip = Vector3(.016, .021, .106) if kind == "wood" else Vector3(.036, .026, .043)
	if kind == "steel":
		_sparks(at, normal, GOLD, 14, 8)
	elif kind == "soil":
		color = Color("756248")
		chip = Vector3(.026, .017, .02)
	Air.puff(
		self, at + normal * .034, normal, Color(color, .26 if kind == "steel" else .64), 1.24, .69
	)
	for i in 2 if kind == "steel" else 6:
		var velocity = (
			normal * randf_range(1.1, 3.6) + Vector3(randf_range(-2, 2), 1.6, randf_range(-2, 2))
		)
		_fragment(at, velocity, color, chip, .32)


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
	get_tree().create_timer(point.distance_to(cam.global_position) / 343.0, false).timeout.connect(
		strike_audio.play
	)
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
	if not district is Highrise and not session.raid:
		player.health.heal(encounter.heal_per_kill)
	h.collision_layer = 0
	if district is Highrise:
		spawn = encounter.spawn_interval
	_remove_hunter(h)


func _remove_hunter(h):
	hunters.erase(h)
	h.queue_free()


func _physics_process(dt: float) -> void:
	if panel.open or session.mode != MatchState.Mode.PLAYING:
		return
	session.elapsed += dt
	if (session.hit > 0 and session.hit <= dt) or (session.hurt > 0 and session.hurt <= dt):
		hud.queue_redraw()
	session.hit = maxf(0, session.hit - dt)
	session.hurt = maxf(0, session.hurt - dt)
	spawn = maxf(0, spawn - dt)
	inventory.step(dt)
	for hunter in hunters:
		hunter.animate(dt)
	flight(dt)
	impacts.step(dt)
	body_camera.update_laser(cam, player, _aim_direction())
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


func _spawn_patrol():
	for point in Highrise.ROUTES:
		var center: Vector3 = point + Vector3.UP * 1.25
		if hunters.any(func(h): return h.lock == center):
			continue
		hunt(center)
		var actor = hunters.back()
		actor.lock = center
		actor.cd = randf_range(0.0, 1.1)
		if session.kills > 0:
			actor.position.x -= actor.side * (13.0 if point.y == Highrise.STREET else 6.9)
			actor.cd = 0.0
			actor.reset_physics_interpolation()
		return


func _tick_encounter(dt: float) -> void:
	if session.raid:
		for actor in hunters:
			actor.pursue(dt, session.elapsed, player, cam.global_position)
		_advance_tracers(dt)
		session.raid.step(self, dt)
		return
	if district is Highrise:
		if spawn <= 0 and hunters.size() < mini(encounter.max_hunters, Highrise.ROUTES.size()):
			_spawn_patrol()
			spawn = 0.65
		var op = session.operation
		for hunter in hunters:
			if op.warning <= 0 or hunter != op.shooter:
				hunter.patrol(dt, op.started)
		_advance_tracers(dt)
		op.step(self, dt)
		district.update_exit(session.kills >= op.GROUP)
		hud.queue_redraw()
		return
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
		var speed = 360.0 if district is Highrise or session.raid else encounter.shot_speed
		var dest = obj.position - obj.basis.z * dt * speed
		var result = _ray(obj.position, dest, obj)
		if district is Highrise:
			var pane_hit = get_world_3d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(
					obj.position, result.get("position", dest), Highrise.Pane.LAYER
				)
			)
			if pane_hit:
				pane_hit.collider.fracture(pane_hit.position, -obj.basis.z * speed)
		shot[1] -= dt
		trails.record(obj.position, result.get("position", dest), false, obj.get_instance_id())
		obj.position = dest
		if result or shot[1] <= 0:
			if result.get("collider") == player and player.dash <= movement.dash_recovery:
				player.health.damage(encounter.shot_damage)
				session.hurt = 0.32
				if player.health.current == 0 and not district is Highrise and not session.raid:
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
	foley.track_case(brass)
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
