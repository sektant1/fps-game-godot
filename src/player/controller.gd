extends CharacterBody3D
signal slide_sparks(at: Vector3, normal: Vector3)
signal dive_landed(at: Vector3)
var profile: MovementProfile
var health: Health
var jump_buffer = 0.0
var grace = 0.0
var slide_time = 0.0
var slide_lock = 0.0
var slide_buffer = 0.0
var hitbox: CollisionShape3D
var sliding = false
var diving = false
var rebound = 0.0
var burst = Vector3.ZERO
var dash = 0.0
var landing = 0.0


func handle_action(e: InputEvent):
	if e.is_action_pressed("jump"):
		jump_buffer = 0.15
	if e.is_action_pressed("slide"):
		if is_on_floor():
			slide_buffer = 0.2
		else:
			diving = true
			dash = minf(dash, profile.dash_recovery)
	if e.is_action_pressed("dash") and dash <= 0:
		dash = profile.dash_recovery + profile.dash_duration
		burst = Vector3.ZERO
		diving = false


func set_slide(active):
	if sliding == active:
		return
	sliding = active
	# Keep feet fixed while lowering the actual target for enemy shots.
	hitbox.shape.size = Vector3(0.75, 1.16 if active else 1.8, 0.75)
	hitbox.position.y = -0.32 if active else 0.0
	if not active:
		slide_lock = 0.28


func step(dt: float, aiming: bool):
	dash = maxf(0, dash - dt)
	slide_time = maxf(0, slide_time - dt)
	slide_lock = maxf(0, slide_lock - dt)
	slide_buffer = maxf(0, slide_buffer - dt)
	jump_buffer = maxf(0, jump_buffer - dt)
	grace = maxf(0, grace - dt)
	rebound = maxf(0, rebound - dt)

	var axes = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move = basis * Vector3(axes.x, 0, axes.y)
	var flat = velocity * Vector3(1, 0, 1)
	var grounded = is_on_floor()
	if grounded:
		grace = 0.11
	var jumping = jump_buffer > 0 and grace > 0 and not diving
	if dash > profile.dash_recovery:
		set_slide(false)
		if burst == Vector3.ZERO:
			burst = move if move != Vector3.ZERO else -basis.z
		flat = burst * profile.dash_speed
		velocity.y = 0
	elif grounded:
		if slide_buffer > 0 and slide_lock <= 0 and not sliding and flat.length() >= 4.5:
			set_slide(true)
			slide_buffer = 0
			slide_time = profile.slide_duration
			flat = flat.normalized() * clampf(flat.length() + 3.0, 9.0, profile.max_carry)
		if sliding:
			var speed = flat.length()
			if slide_time <= 0 or speed < 3.5 or flat.normalized().dot(move) < -0.6:
				set_slide(false)
			else:
				flat = (flat + move * dt * 12).normalized() * (speed - dt * 8)
				if Engine.get_physics_frames() % 9 == 0:
					slide_sparks.emit(position - Vector3.UP * 0.82, Vector3.UP - flat.normalized())
		if not sliding and not jumping:
			var target = move * (profile.aim_speed if aiming else profile.run_speed)
			flat = flat.move_toward(target, dt * (58 if move == Vector3.ZERO else 44))
	else:
		set_slide(false)
		var room = maxf(0, profile.run_speed - flat.dot(move))
		flat = (flat + move * minf(room, dt * 16)).limit_length(profile.max_carry)
	if jumping:
		velocity.y = 11.5 if rebound > 0 else profile.jump_speed
		flat = flat.limit_length(profile.max_carry)
		jump_buffer = 0
		grace = 0
		rebound = 0
		set_slide(false)
		dash = minf(dash, profile.dash_recovery)
	velocity = flat + Vector3.UP * (-23 if diving else velocity.y - profile.gravity * dt)
	var fall = -velocity.y
	move_and_slide()
	if is_on_floor() and fall > 6:
		landing = minf(0.21, fall * 0.009)
		if diving:
			rebound = 0.23
			if Input.is_action_pressed("slide"):
				slide_buffer = 0.16
			dive_landed.emit(position)
	diving = false if is_on_floor() else diving
	position = position * Vector3.UP + (position * Vector3(1, 0, 1)).limit_length(119)
