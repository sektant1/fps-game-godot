extends CharacterBody3D
signal slide_sparks(at: Vector3, normal: Vector3)
signal dive_landed(at: Vector3)
const HEIGHTS = [1.8, 1.16, 0.56]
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
var stance := 0
var sprinting := false
var interacting := false
var lean := 0.0


func set_stance(value: int):
	stance = value
	_update_height()


func _update_height():
	var height: float = HEIGHTS[1 if sliding else stance]
	hitbox.shape.size = Vector3(0.75, height, 0.75)
	hitbox.position.y = (height - HEIGHTS[0]) * 0.5


func _lean(dt: float):
	var target := (
		Input.get_axis("lean_left", "lean_right")
		if not sprinting and not sliding and not interacting
		else 0.0
	)
	lean = lerpf(lean, target, 1.0 - exp(-12.0 * dt))
	if absf(lean) < 0.001:
		lean = 0.0
		return
	var eye: Vector3 = global_position + Vector3.UP * (HEIGHTS[stance] - 1.13)
	var offset := global_basis.x * lean * 0.41
	var ray := PhysicsRayQueryParameters3D.create(eye, eye + offset, 1, [get_rid()])
	var wall := get_world_3d().direct_space_state.intersect_ray(ray)
	if wall:
		lean = signf(lean) * maxf(0.0, eye.distance_to(wall.position) - 0.065) / 0.41


func handle_action(e: InputEvent):
	if e.is_action_pressed("crouch") or e.is_action_pressed("prone"):
		var requested := 1 if e.is_action_pressed("crouch") else 2
		set_slide(false)
		set_stance(0 if requested == stance else requested)
	if e.is_action_pressed("jump"):
		if stance:
			set_stance(0)
			return
		jump_buffer = 0.15
	if e.is_action_pressed("slide"):
		set_stance(0)
		if is_on_floor():
			slide_buffer = 0.2
		else:
			diving = true
			dash = minf(dash, profile.dash_recovery)
	if e.is_action_pressed("dash") and dash <= 0:
		set_stance(0)
		dash = profile.dash_recovery + profile.dash_duration
		burst = Vector3.ZERO
		diving = false


func set_slide(active):
	if sliding == active:
		return
	sliding = active
	# Keep feet fixed while lowering the actual target for enemy shots.
	_update_height()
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
	sprinting = (
		Input.is_action_pressed("sprint")
		and axes.y < 0
		and not aiming
		and stance == 0
		and not sliding
		and grounded
	)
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
			var pace := (
				profile.run_speed if sprinting else profile.aim_speed * (0.65 if aiming else 1.0)
			)
			var target = move * pace * [1.0, 0.51, 0.22][stance]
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
	_lean(dt)
	if is_on_floor() and fall > 6:
		landing = minf(0.21, fall * 0.009)
		if diving:
			rebound = 0.23
			if Input.is_action_pressed("slide"):
				slide_buffer = 0.16
			dive_landed.emit(position)
	diving = false if is_on_floor() else diving
	position = position * Vector3.UP + (position * Vector3(1, 0, 1)).limit_length(119)
