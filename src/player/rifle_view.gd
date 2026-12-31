extends "res://src/render/geometry.gd"
const Timing = preload("res://src/combat/timing.gd")
const HIDE = Color("282b27")
const SEAM = Color("191b1b")
const SKIN = Color("343631")
const DENIM = Color("2e342e")
var optic: SubViewport
var lens: MeshInstance3D
var handle: Node3D
var magazine: Node3D
var glove: Node3D
var sleeve: Node3D
var flash: Node3D
var flame := ShaderMaterial.new()
var lamp: OmniLight3D
var support_digits = []
var firing_digits = []
var firing_palm: Node3D
var firing_sleeve: Node3D
var dash_pose = 0.0
var dive_pose = 0.0
var struts: Array[Node3D] = []
var witness_holes: Array[MeshInstance3D] = []
var planted := 1.0
var feet := [Vector3.INF, Vector3.INF]
var weapon: Weapon
var inspection = 0.0
var trigger_pivot: Node3D


func build(cam: Camera3D, _font: Font, action: Weapon):
	if action.definition.bolt_action:
		optic = preload("res://src/render/rifle_optic.gd").new()
		lens = MeshInstance3D.new()
	handle = Node3D.new()
	magazine = Node3D.new()
	glove = Node3D.new()
	sleeve = Node3D.new()
	flash = Node3D.new()
	lamp = OmniLight3D.new()
	firing_palm = Node3D.new()
	firing_sleeve = Node3D.new()
	trigger_pivot = Node3D.new()
	weapon = action
	gunsmith()
	rig(cam)
	if optic:
		add_child(optic)
		optic.setup(cam, self, lens, weapon.definition.scoped_fov)


func muzzle_position() -> Vector3:
	return flash.global_position


func finished_model():
	var model = weapon.definition.world_model.instantiate()
	add_child(model)
	var finishes := {}
	for part in model.get_children():
		for i in part.mesh.get_surface_count():
			var base = part.mesh.surface_get_material(i)
			if not finishes.has(base):
				var finish = material("highrise/finish")
				finish.set_shader_parameter("tint", base.albedo_color)
				finish.set_shader_parameter("metal", base.metallic)
				finish.set_shader_parameter("rough", base.roughness)
				finishes[base] = finish
			part.set_surface_override_material(i, finishes[base])
	return model


func gunsmith():
	var model = finished_model()
	for pair in [
		[handle, model.get_node("Bolt")],
		[magazine, model.get_node("Magazine")],
		[trigger_pivot, model.get_node("Trigger")]
	]:
		add_child(pair[0])
		pair[1].reparent(pair[0], false)
	trigger_pivot.position = Vector3(0, -0.125, 0.075)
	for i in weapon.definition.capacity:
		var y := -0.059 + 0.13 * (i + 0.5) / weapon.definition.capacity
		var port = tube(magazine, Vector3(-0.05, y, 0.061), 0.0075, 0.006, Color("101215"))
		port.rotation = Vector3(0, PI / 2, 0)
		var brass = tube(magazine, Vector3(-0.053, y, 0.061), 0.0048, 0.001, Color("bf985d"))
		brass.rotation = port.rotation
		witness_holes.append(brass)
	var stamp := Label3D.new()
	stamp.text = "AW   7.62   /   08471"
	stamp.font_size = 60
	stamp.pixel_size = 0.000265
	stamp.outline_size = 0
	stamp.modulate = Color("a3a3a1")
	stamp.rotation.y = -PI / 2
	put(self, stamp, Vector3(-0.0568, 0.029, -0.125))
	var leg = model.get_node("Strut")
	struts.append(leg)
	struts.append(leg.duplicate())
	model.add_child(struts[1])
	var glass := QuadMesh.new()
	glass.size = Vector2(0.106, 0.106)
	lens.mesh = glass
	put(self, lens, Vector3(0, 0.145, 0.2335))


func support_on(bench: Node3D, dt: float):
	if struts.is_empty():
		return
	var pivot := to_global(Vector3(0, -0.12, -0.765))
	var supported := is_instance_valid(bench) and inspection < 0.05 and dash_pose < 0.2
	if supported:
		var local := bench.to_local(pivot)
		supported = (
			absf(local.x) < 1.02 and absf(local.z) < 0.38 and local.y > 0.06 and local.y < 0.69
		)
	planted = move_toward(planted, float(supported), dt * 6.0)
	for i in 2:
		var side := i * 2 - 1
		var leg := struts[i]
		leg.position = Vector3(side * 0.078, -0.12, -0.765)
		var folded := Vector3(0, -0.027, -0.419)
		var goal := folded
		if is_instance_valid(bench):
			var foot := bench.to_local(leg.global_position)
			foot.y = 0.0
			foot.x += side * 0.126
			foot.z = clampf(foot.z + 0.043, -0.169, 0.169)
			if not feet[i].is_finite() or planted < 1.0:
				feet[i] = foot
			else:
				# Preserve contact through breathing and recoil, slide on larger pans.
				var travel: Vector3 = foot - feet[i]
				feet[i] += (travel - travel.limit_length(0.028)) * (1.0 - exp(-27.0 * dt))
			goal = to_local(bench.to_global(feet[i])) - leg.position
			bench.get_meta("finish").set_shader_parameter(
				"foot_left" if i == 0 else "foot_right", Vector3(feet[i].x, feet[i].z, planted)
			)
		var shaft := folded.lerp(goal, planted)
		leg.basis = Basis(Quaternion(Vector3.DOWN, shaft.normalized())).scaled_local(
			Vector3(1, shaft.length() / 0.42, 1)
		)


# Each ring describes height, thickness and width in the local hand frame.
func contour(parent, rings, tint):
	var mesh = SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides = 16
	for k in rings.size():
		var ring = rings[k]
		var slope = rings[mini(k + 1, rings.size() - 1)] - rings[maxi(k - 1, 0)]
		for i in sides:
			var a = TAU * i / sides
			var n = Vector3(cos(a) / ring.y, 0, sin(a) / ring.z)
			n.y = -(n.x * cos(a) * slope.y + n.z * sin(a) * slope.z) / maxf(0.0001, slope.x)
			mesh.set_normal(n.normalized())
			mesh.add_vertex(Vector3(cos(a) * ring.y, ring.x, sin(a) * ring.z))
			if k == 0:
				continue
			var j = (k - 1) * sides + i
			var next = (k - 1) * sides + (i + 1) % sides
			for idx in [j, next, j + sides, next, next + sides, j + sides]:
				mesh.add_index(idx)
	var part = shape(parent, mesh.commit(), Vector3.ZERO, tint)
	part.material_override = part.material_override.duplicate()
	part.material_override.roughness = 0.84 if tint == DENIM else 0.61
	part.material_override.rim_enabled = true
	part.material_override.rim = 0.19
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


func phalanx(parent, base_pos, length, radius, tint):
	var joint = put(parent, Node3D.new(), base_pos)
	contour(
		joint,
		[
			Vector3(-radius * 0.83, 0.001, 0.001),
			Vector3(-radius * 0.48, radius * 0.87, radius * 0.86),
			Vector3(0, radius, radius),
			Vector3(length * 0.72, radius * 0.92, radius * 0.88),
			Vector3(length, radius * 0.79, radius * 0.82),
			Vector3(length + radius * 0.52, radius * 0.53, radius * 0.58),
			Vector3(length + radius * 0.74, 0.001, 0.001)
		],
		tint
	)
	return joint


func build_hand(hand, side):
	var digits = []
	contour(
		hand,
		[
			Vector3(-0.132, 0.038, 0.05),
			Vector3(-0.083, 0.052, 0.067),
			Vector3(-0.024, 0.057, 0.088),
			Vector3(0.042, 0.048, 0.097),
			Vector3(0.068, 0.034, 0.085),
			Vector3(0.079, 0.001, 0.001)
		],
		HIDE
	)
	for i in 4:
		var z = side * (i - 1.5) * 0.045
		var size = [0.96, 1.04, 0.98, 0.79][i]
		var root = phalanx(
			hand, Vector3(0.002, 0.057 - absf(z) * 0.14, z), 0.063 * size, 0.023, HIDE
		)
		var mid = phalanx(root, Vector3.UP * 0.063 * size, 0.046 * size, 0.019, SKIN)
		var tip = phalanx(mid, Vector3.UP * 0.046 * size, 0.032 * size, 0.017, SKIN)
		oval(tip, Vector3(-0.015, 0.018, 0), Vector3(0.005, 0.024, 0.019), Color("282922"))
		drum(root, Vector3.UP * 0.047 * size, 0.023, 0.024, 0.011, SEAM)
		oval(hand, Vector3(-0.04, 0.026, z * 0.87), Vector3(0.022, 0.052, 0.035), Color("1b211e"))
		digits.append([root, mid, tip])
	var base = phalanx(hand, Vector3(0.024, -0.036, -0.054 * side), 0.077, 0.034, HIDE)
	var end = phalanx(base, Vector3.UP * 0.077, 0.056, 0.024, SKIN)
	digits.append([base, end])
	return digits


func jacket(arm):
	put(self, arm, Vector3.ZERO)
	var cloth = put(arm, Node3D.new(), Vector3.ZERO)
	cloth.rotation.x = PI / 2
	var rings = [Vector3(-0.5, 0.061, 0.062)]
	for i in 6:
		var y = -0.39 + i * 0.15
		var w = 0.075 + 0.008 * i
		rings.append(Vector3(y, w, w))
		rings.append(Vector3(y + 0.036, w + 0.011, w + 0.008))
		rings.append(Vector3(y + 0.064, w + 0.002, w - 0.004))
	rings.append(Vector3(0.5, 0.139, 0.139))
	var fabric = contour(cloth, rings, DENIM)
	fabric.material_override = material("highrise/sleeve")
	for edge in [-0.487, -0.443]:
		drum(cloth, Vector3.UP * edge, 0.076, 0.076, 0.014, SEAM)
	drum(cloth, Vector3.DOWN * 0.465, 0.075, 0.072, 0.038, HIDE)


func hands():
	# Local +X faces the palm, +Y follows the fingers. Left thumb is on +Z.
	support_digits = build_hand(glove, -1)
	put(self, firing_palm, Vector3(0.066, -0.209, 0.163))
	firing_palm.basis = Basis(Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN)
	firing_digits = build_hand(firing_palm, 1)
	for hand in [glove, firing_palm]:
		drum(hand, Vector3.DOWN * 0.102, 0.072, 0.077, 0.075, SEAM)
		drum(hand, Vector3.DOWN * 0.084, 0.074, 0.075, 0.009, Color("9d6943"))
		box(hand, Vector3(-0.073, -0.108, 0), Vector3(0.011, 0.035, 0.071), Color("907554"))
		box(hand, Vector3(-0.08, -0.108, 0), Vector3(0.008, 0.02, 0.046), SEAM)
	jacket(sleeve)
	jacket(firing_sleeve)


func fit_arm(arm, hand, elbow):
	# The elbow stays with the shoulder while the wrist follows the grip.
	elbow = transform.affine_inverse() * elbow
	var wrist = hand.transform * (Vector3.DOWN * 0.122)
	arm.position = (elbow + wrist) / 2
	arm.basis = Basis.looking_at(wrist - elbow)
	arm.scale.z = elbow.distance_to(wrist)


func rig(cam: Camera3D):
	cam.near = 0.012
	self.scale = Vector3.ONE * 0.535
	put(self, glove, Vector3.ZERO)
	hands()
	put(self, flash, Vector3(0, 0, -1.505))
	flame.shader = preload("res://art/muzzle.gdshader")
	var plume := QuadMesh.new()
	plume.size = Vector2(0.42, 0.42)
	var flare = put(flash, MeshInstance3D.new(), Vector3.ZERO)
	flare.mesh = plume
	flare.material_override = flame
	flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash.visible = false
	put(cam, lamp, Vector3(0.16, 0, -0.54))
	lamp.light_color = GOLD
	lamp.omni_range = 4
	lamp.light_energy = 0


# Route the wrist around the receiver between contact points.
func pose_hands(state, t, r, grip, hold, brace, drop, lift, squeeze):
	var variation = sin(weapon.fired * 2.4)
	var reach = sin(PI * grip)
	var release = sin(PI * hold) ** 2
	var returning = smoothstep(0.70, 0.79, r)
	var regrip = Timing.envelope(r, 0.875, 0.96, 0.97, 1.0)
	var breath = sin(state.elapsed * 2.3)
	var support = Transform3D(
		(
			Basis(Vector3.UP, 0.44)
			* Basis(Vector3.BACK, 0.16)
			* Basis(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD)
		),
		Vector3(-0.031, -0.14, -0.432)
	)
	if weapon.definition.id == &"pistol":
		support.origin = Vector3(-0.078, -0.203, 0.118)
	var mag_contact = (
		magazine.transform
		* Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(-0.105, -0.009, -0.007))
	)
	glove.transform = support.interpolate_with(mag_contact, hold)
	glove.position += (
		Vector3(-0.165 - 0.018 * variation, -0.092 - 0.042 * returning, 0.028 - 0.064 * returning)
		* release
	)
	var pistol = Transform3D(
		Basis(Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN), Vector3(0.068, -0.203, 0.172)
	)
	var ball = handle.transform * Vector3(0.18, -0.079, 0.037)
	var wrist_basis = (
		Basis(Vector3.BACK, lift * 0.45) * Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD)
	)
	var bolt_contact = Transform3D(wrist_basis, ball - wrist_basis * Vector3(0.088, 0.052, 0))
	firing_palm.transform = pistol.interpolate_with(bolt_contact, grip)
	firing_palm.position += (
		Vector3(0.074 + 0.014 * variation, -0.021 + 0.052 * smoothstep(0.53, 0.6, t), 0.022) * reach
	)
	for i in 4:
		var delay = i * 0.006
		var curl = Timing.envelope(t - delay, 0.108, 0.173, 0.588, 0.681)
		var grab = Timing.envelope(r - delay, 0.109, 0.176, 0.764, 0.871)
		var finger = support_digits[i]
		var tension = (
			0.048 * brace
			+ 0.017 * sin(state.elapsed * 2.3 + i * 0.7)
			+ 0.034 * state.crouch
			+ 0.055 * regrip
		)
		finger[0].rotation = Vector3(
			(1.5 - i) * (0.012 + 0.077 * release), 0, -0.18 + 0.07 * hold + 0.18 * release
		)
		finger[1].rotation.z = -0.86 - 0.035 * i + 0.22 * grab + 0.47 * release - tension
		finger[2].rotation.z = -0.52 - 0.033 * i - 0.27 * grab + 0.24 * release - tension
		var right = firing_digits[i]
		var relax = sin(PI * grip) * (1.0 - 0.12 * i)
		var base_angle = -0.43 - 0.042 * i - 0.065 * brace
		var middle = -1.05 - 0.064 * brace
		var last = -0.57 - 0.09 * brace
		if i == 0:
			# Let the index straighten clear of the guard first.
			base_angle = -0.12 - 0.15 * squeeze
			middle = -1.32 - 0.12 * squeeze
			last = -0.36 - 0.14 * squeeze
		right[0].rotation.z = lerpf(base_angle, -0.57 - 0.03 * i, curl) + 0.22 * relax
		right[1].rotation.z = lerpf(middle, -1.19, curl) + 0.75 * relax
		right[2].rotation.z = lerpf(last, -0.84, curl) + 0.31 * relax
		right[0].rotation.x = (i - 1.5) * (0.095 * reach - 0.10 * curl)
	# Thumb on the near face of the fore-end, opposite the curled fingertips.
	var thumb = support_digits[4][0]
	thumb.position = Vector3(0.028, -0.047, 0.044).lerp(Vector3(0.024, -0.036, 0.054), hold)
	var rest := Basis(Quaternion(Vector3.UP, Vector3(0.78, 0.42, 0.65).normalized()))
	var wrap := Basis.from_euler(Vector3(0.34, 0, -2.88))
	thumb.basis = rest.slerp(wrap, hold)
	support_digits[4][1].rotation.z = lerpf(-0.24, 0.69, hold) - 0.035 * brace
	firing_digits[4][0].rotation = Vector3(
		-0.58 + 0.94 * grip, 0, -1.98 + 0.93 * grip + 0.34 * reach - 0.06 * brace
	)
	firing_digits[4][1].rotation.z = 0.78 - 0.19 * grip
	fit_arm(
		sleeve,
		glove,
		Vector3(-0.26 - 0.033 * release, -0.51 - 0.12 * drop + 0.005 * breath, -0.037)
	)
	fit_arm(firing_sleeve, firing_palm, Vector3(0.345 + 0.05 * grip, -0.4 + 0.065 * grip, -0.07))


func _shoulder(offset: Vector3, angles: Vector3, zoom: float, push: float):
	# Interpolate projected sight position and eye relief separately. Linear
	# translation in 3D accelerates the eyepiece as it nears the camera.
	var ads := smoothstep(0.0, 1.0, zoom)
	var rest := Basis.from_euler(angles)
	var start := offset + rest * lens.position
	# Blend apparent size as well as screen position to avoid a sudden zoom.
	var eye_relief := 0.1345 - 0.005 * push
	var projected_depth := 1.0 / lerpf(1.0 / -start.z, 1.0 / eye_relief, ads)
	var depth := lerpf(lerpf(-start.z, eye_relief, ads), projected_depth, 0.62)
	var center := start * ((1.0 - ads) * depth / maxf(0.04, -start.z))
	center.z = -depth
	var orientation := rest.slerp(Basis.IDENTITY, ads)
	rotation = orientation.get_euler()
	position = (center - orientation * lens.position) * scale.x
	optic.focus(zoom)


func animate_weapon(dt, run, slide, state: ViewMotion):
	# Sample both actions from the physics clocks, including after pause.
	var t = weapon.animation_time
	var squeeze = Timing.envelope(t, 0, 0.016, 0.07, 0.19)
	trigger_pivot.rotation.x = -0.29 * squeeze
	for i in witness_holes.size():
		witness_holes[i].visible = i >= witness_holes.size() - weapon.magazine_rounds
	var r = clampf(1.0 - weapon.reload_time / weapon.reload_duration, 0, 1)
	var lift = Timing.envelope(t, 0.176, 0.261, 0.503, Timing.BOLT_LOCK)
	var pull = Timing.envelope(t, 0.254, 0.356, 0.409, 0.513)
	var variation = sin(weapon.fired * 2.4)
	var grip = Timing.envelope(
		t,
		0.03 + 0.009 * variation,
		0.161,
		Timing.BOLT_LOCK + 0.016 + 0.009 * variation,
		Timing.CYCLE
	)
	handle.rotation.z = 1.04 * lift
	handle.position.z = 0.098 + 0.135 * pull
	if weapon.empty_reload:
		grip = maxf(grip, Timing.envelope(r, .66, .75, .955, 1.))
		lift = maxf(lift, Timing.envelope(r, .75, .79, .91, .96))
		handle.position.z += .134 * Timing.envelope(r, .79, .83, .86, .92)
		handle.rotation.z = 1.04 * lift
	var blast = exp(-53 * t) if weapon.bolt > 0 else 0.0
	flash.visible = t < 0.046
	if flash.visible:
		flame.set_shader_parameter("phase", weapon.fired * 2.4 + t * 15)
		flame.set_shader_parameter("energy", minf(1.0, blast * 2.6))
		flash.scale = Vector3.ONE * (0.66 + 0.19 * variation + 0.39 * blast)
	lamp.light_energy = 2.1 * blast

	# Draw the magazine straight clear, sweep below frame, then seat and tap.
	var tilt = Timing.envelope(r, 0, 0.22, 0.75, 1)
	var hold = Timing.envelope(r, 0, 0.204, 0.775, 1)
	var drop = Timing.envelope(r, 0.213, 0.433, 0.556, 0.739)
	var sweep = Timing.envelope(r, 0.312, 0.474, 0.532, 0.679)
	var seat = Timing.envelope(r, 0.709, 0.739, 0.748, 0.815)
	magazine.rotation = Vector3((0.21 + 0.046 * variation) * sweep, -0.2 * sweep, -0.32 * sweep)
	magazine.position = Vector3(
		(-0.19 + 0.033 * variation) * sweep,
		-0.21 - 0.31 * drop + 0.016 * seat,
		-0.12 + 0.17 * sweep
	)
	var brace = Timing.envelope(t, 0, 0.048, 0.078, 0.224) + 0.42 * seat

	# Shoulder compression, delayed muzzle rise and a smaller counterstroke.
	var push = Timing.envelope(t, 0, 0.023, 0.041, 0.172)
	var rise = (
		Timing.envelope(t, 0, 0.047, 0.067, 0.238)
		- 0.16 * Timing.envelope(t, 0.19, 0.256, 0.27, 0.36)
	)
	var latch = Timing.envelope(t, 0.543, Timing.BOLT_LOCK, 0.596, 0.704)
	var drive = Timing.envelope(t, 0.406, 0.49, 0.505, 0.584)
	var cradle = Timing.envelope(t, 0.039, 0.219, 0.546, Timing.CYCLE)
	var work = minf(1, tilt + grip)
	dash_pose = lerpf(dash_pose, float(state.dashing), 1 - exp(-12 * dt))
	dive_pose = lerpf(dive_pose, float(state.diving), 1 - exp(-10 * dt))
	var low = (dash_pose + 0.7 * dive_pose) * (1 - work)
	var gait = run * (1 - work)
	var offset = Vector3(0.358, -0.416, -0.767)
	offset += Vector3(
		0.021 * sin(state.stride) * gait,
		0.014 * cos(2 * state.stride) * gait,
		0.009 * sin(state.stride * 2) * gait
	)
	offset += Vector3(0.005 * sin(state.elapsed * 2), 0.006 * cos(state.elapsed * 2.3), 0)
	offset += Vector3(state.swing.x, state.swing.y - 0.31 * state.landing, 0.078 * push)
	offset += Vector3(
		-0.054 * tilt - 0.084 * cradle,
		0.136 * tilt + 0.016 * seat,
		-0.125 * cradle + 0.036 * pull - 0.026 * drive
	)
	offset += Vector3(-0.055 * low, -0.08 * low - 0.024 * slide, 0.055 * low)
	var angles = Vector3(
		0.146 + (0.102 - 0.034 * planted) * rise - 0.1 * low + 0.1 * tilt + state.swing.y * 0.55,
		0.219 - state.swing.x + 0.16 * tilt - 0.109 * cradle - 0.044 * low,
		state.swing.z - 0.4 * tilt - 0.17 * slide + 0.095 * pull - 0.28 * low + 0.035 * rise
	)
	angles += Vector3(
		-0.026 * drive + 0.022 * seat,
		0.014 * pull,
		0.044 * latch - 0.039 * seat + 0.026 * variation * pull
	)
	var checking = (
		state.playing
		and Input.is_action_pressed("inspect")
		and weapon.bolt <= 0
		and weapon.reload_time <= 0
		and weapon.aim == 0
		and not state.dashing
		and not state.diving
	)
	inspection = move_toward(inspection, float(checking), dt * (2.1 if checking else 3.5))
	var inspect_weight = smoothstep(0, 1, inspection)
	offset = offset.lerp(
		Vector3(0.135, -0.162 + 0.006 * sin(state.elapsed * 2), -1.32), inspect_weight
	)
	angles = angles.lerp(
		Vector3(
			-0.06,
			1.24 + 0.041 * sin(state.elapsed * 1.62),
			-0.11 + 0.048 * sin(state.elapsed * 2.1)
		),
		inspect_weight
	)
	var breath = sin(state.elapsed * 1.63) * (1.0 - 0.65 * planted)
	offset.y += 0.009 * breath * (1 - work)
	angles.z += 0.009 * cos(state.elapsed * 1.63) * (1 - work)
	# The shoulder absorbs the bolt closing and the magazine seating.
	var lock_time = maxf(0.0, t - Timing.BOLT_LOCK)
	var vibration = sin(lock_time * 102.0) * exp(-lock_time * 32.0)
	angles.x += 0.017 * vibration + 0.009 * sin(t * 96.0) * exp(-t * 15.0)
	angles.z += (0.012 * variation * rise - 0.046 * low) - 0.028 * seat
	offset.z += 0.014 * vibration - 0.018 * seat
	offset += Vector3(.13, -.26, .036) * state.packing
	angles += Vector3(-.21, .12, -.25) * state.packing
	_shoulder(offset, angles, state.zoom, push)
	pose_hands(state, t, r, grip, hold, brace, drop, lift, squeeze)
	lamp.global_position = flash.global_position
