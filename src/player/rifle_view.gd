extends "res://src/render/geometry.gd"
const Timing = preload("res://src/combat/timing.gd")
const SHELL = Color("746e5e")
const WALNUT = Color("79472c")
const HIDE = Color("51362b")
const SEAM = Color("261e20")
const SKIN = Color("c17e5d")
const DENIM = Color("38424c")
var type_display: Font
var handle: Node3D
var magazine: Node3D
var glove: Node3D
var sleeve: Node3D
var flash: Node3D
var lamp: OmniLight3D
var support_digits = []
var firing_digits = []
var firing_palm: Node3D
var firing_sleeve: Node3D
var dash_pose = 0.0
var dive_pose = 0.0
var meter = []
var weapon: Weapon
var inspection = 0.0
var trigger_pivot: Node3D


func build(cam: Camera3D, font: Font, action: Weapon):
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
	type_display = font
	gunsmith()
	rig(cam)


func painted(obj, color):
	var finish = material("paint")
	finish.set_shader_parameter("enamel", color)
	finish.set_shader_parameter("walnut", color == WALNUT)
	obj.material_override = finish
	return obj


func barrel(y, front, back, a, b, c):
	var piece = drum(self, Vector3(0, y, (front + back) / 2), b, a, back - front, c, false, 24)
	piece.rotation.x = PI / 2
	return painted(piece, c)


# Extrude a side profile in local (depth, height) coordinates.
func casing(parent, profile, width, tint):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var path = PackedVector2Array(profile)
	var triangles = Geometry2D.triangulate_polygon(path)
	for side in [-1, 1]:
		for k in triangles.size():
			var p = path[triangles[k if side > 0 else triangles.size() - 1 - k]]
			st.add_vertex(Vector3(side * width, p.y, p.x))
	if not Geometry2D.is_polygon_clockwise(path):
		path.reverse()
	for i in path.size():
		var a = path[i - 1]
		var b = path[i]
		for p in [
			Vector3(-width, a.y, a.x),
			Vector3(width, a.y, a.x),
			Vector3(width, b.y, b.x),
			Vector3(-width, a.y, a.x),
			Vector3(width, b.y, b.x),
			Vector3(-width, b.y, b.x)
		]:
			st.add_vertex(p)
	st.set_smooth_group(-1)
	st.generate_normals()
	return painted(shape(parent, st.commit(), Vector3.ZERO, tint), tint)


func imprint(parent, pos, caption, height, color):
	var mark = put(parent, Label3D.new(), pos)
	mark.font = type_display
	mark.font_size = 80
	mark.pixel_size = height / 80
	mark.text = caption
	mark.modulate = color
	mark.outline_size = 0
	mark.rotation.y = -PI / 2
	return mark


func chassis():
	# Forearm, lower receiver, magazine socket and shoulder stock.
	casing(
		self,
		[
			Vector2(-0.84, 0.012),
			Vector2(-0.75, 0.059),
			Vector2(-0.29, 0.059),
			Vector2(-0.23, -0.096),
			Vector2(-0.32, -0.139),
			Vector2(-0.71, -0.113),
			Vector2(-0.84, -0.057)
		],
		0.091,
		WALNUT
	)
	casing(
		self,
		[
			Vector2(-0.33, -0.036),
			Vector2(0.23, -0.036),
			Vector2(0.3, -0.09),
			Vector2(0.16, -0.116),
			Vector2(0, -0.105),
			Vector2(-0.02, -0.156),
			Vector2(-0.245, -0.156)
		],
		0.095,
		CARBON
	)
	casing(
		self,
		[
			Vector2(0.145, -0.048),
			Vector2(0.29, -0.046),
			Vector2(0.49, 0.015),
			Vector2(0.67, 0.015),
			Vector2(0.67, -0.31),
			Vector2(0.58, -0.29),
			Vector2(0.38, -0.143),
			Vector2(0.18, -0.134)
		],
		0.077,
		WALNUT
	)
	box(self, Vector3(0, -0.15, 0.677), Vector3(0.17, 0.344, 0.039), INK)
	box(self, Vector3(0, 0.019, 0.57), Vector3(0.165, 0.043, 0.174), CARBON)
	for side in [-1, 1]:
		var plate = put(self, Node3D.new(), Vector3(side * 0.097, 0, 0))
		casing(
			plate,
			[
				Vector2(-0.35, 0.063),
				Vector2(-0.226, 0.063),
				Vector2(-0.206, -0.027),
				Vector2(-0.04, -0.027),
				Vector2(0.003, -0.094),
				Vector2(-0.24, -0.094),
				Vector2(-0.35, -0.037)
			],
			0.009,
			SHELL
		)
		for z in [-0.313, -0.06]:
			var screw = tube(
				plate, Vector3(side * 0.011, -0.063 if z > -0.1 else 0.026, z), 0.011, 0.006, CARBON
			)
			screw.rotation = Vector3(0, PI / 2, 0)
	imprint(self, Vector3(-0.108, -0.061, -0.181), weapon.definition.display_name, 0.029, CARBON)
	imprint(self, Vector3(-0.093, 0.03, -0.68), "88.7", 0.026, SHELL)
	for i in weapon.definition.capacity:
		meter.append(
			box(
				self,
				Vector3(-0.11, 0.022, -0.298 + i * 0.096 / weapon.definition.capacity),
				Vector3(0.009, 0.026, 0.06 / weapon.definition.capacity),
				Color("d3b579"),
				true
			)
		)
	# Guard and articulated trigger.
	bar(self, Vector3(0, -0.096, -0.008), Vector3(0, -0.197, 0.018), 0.012, CARBON)
	bar(self, Vector3(0, -0.197, 0.018), Vector3(0, -0.197, 0.129), 0.012, CARBON)
	put(self, trigger_pivot, Vector3(0, -0.096, 0.066))
	bar(trigger_pivot, Vector3.ZERO, Vector3(0, -0.076, -0.017), 0.011, CARBON)


func gunsmith():
	var black = Color("202322")
	var gunmetal = Color("474c4c")
	var bronze = Color("353730")
	var rubber = Color("171a1b")
	barrel(0, -1.36, -0.28, 0.033, 0.081, black)
	barrel(0, -1.43, -1.19, 0.054, 0.062, gunmetal)
	for i in 5:
		barrel(0, -1.41 + i * 0.04, -1.399 + i * 0.04, 0.064, 0.064, black)
	barrel(-0.035, -0.81, -0.25, 0.068, 0.108, bronze)
	barrel(0, -0.32, -0.211, 0.094, 0.089, gunmetal)
	barrel(0, 0.012, 0.115, 0.089, 0.061, black)
	barrel(0, 0.115, 0.128, 0.06, 0.048, bronze)
	for i in 9:
		barrel(
			-0.035,
			-0.76 + i * 0.045,
			-0.745 + i * 0.045,
			0.079 + i * 0.003,
			0.079 + i * 0.003,
			black
		)
	painted(box(self, Vector3(0, 0.08, -0.12), Vector3(0.119, 0.042, 0.6), black), black)
	for z in [-0.28, 0.01]:
		box(self, Vector3(0, 0.13, z), Vector3(0.086, 0.115, 0.062), black)
		barrel(0.21, z - 0.023, z + 0.023, 0.076, 0.076, bronze)
	barrel(0.21, -0.54, 0.18, 0.054, 0.057, black)
	barrel(0.21, -0.57, -0.36, 0.105, 0.055, gunmetal)
	barrel(0.21, -0.58, -0.55, 0.108, 0.108, black)
	barrel(0.21, 0.05, 0.117, 0.057, 0.092, gunmetal)
	barrel(0.21, 0.115, 0.21, 0.092, 0.092, rubber)
	barrel(0.21, 0.12, 0.132, 0.098, 0.098, bronze)
	barrel(0.21, 0.21, 0.219, 0.093, 0.091, gunmetal)
	barrel(0.21, 0.219, 0.231, 0.09, 0.089, black)
	var lens = tube(self, Vector3(0, 0.21, 0.232), 0.076, 0.002, black)
	lens.material_override = material("optic")
	drum(self, Vector3(0, 0.286, -0.13), 0.049, 0.05, 0.095, black)
	drum(self, Vector3(0, 0.32, -0.13), 0.052, 0.052, 0.013, bronze)
	var dial = drum(self, Vector3(-0.066, 0.21, -0.13), 0.047, 0.047, 0.092, gunmetal)
	dial.rotation.z = PI / 2
	for z in [-0.28, 0.01]:
		for side in [-1, 1]:
			var clamp_pos = Vector3(side * 0.059, 0.152, z)
			painted(box(self, clamp_pos, Vector3(0.024, 0.095, 0.052), black), black)
			for y in [0.127, 0.179]:
				var pin = tube(self, Vector3(side * 0.073, y, z), 0.009, 0.008, gunmetal)
				pin.rotation = Vector3(0, PI / 2, 0)
	for j in 16:
		box(self, Vector3(0, 0.101, -0.401 + j * 0.036), Vector3(0.136, 0.013, 0.021), rubber)
	for j in 8:
		box(self, Vector3(0, -0.27 + j * 0.035, 0.697), Vector3(0.154, 0.012, 0.01), rubber)
	for i in 12:
		var a = TAU * i / 12
		var notch = box(
			self,
			Vector3(-0.114, 0.21 + 0.036 * sin(a), -0.13 + 0.036 * cos(a)),
			Vector3(0.005, 0.004, 0.012),
			SHELL if i else VERMILION
		)
		notch.rotation.x = -a
	box(self, Vector3(-0.078, -0.092, 0.554), Vector3(0.008, 0.076, 0.174), INK)
	imprint(self, Vector3(-0.084, -0.092, 0.554), "BN  /  09", 0.024, SHELL)
	chassis()
	oval(self, Vector3(0, -0.181, 0.168), Vector3(0.119, 0.219, 0.102), black).rotation.x = -0.33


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
		oval(tip, Vector3(-0.015, 0.018, 0), Vector3(0.005, 0.024, 0.019), Color("d69e80"))
		drum(root, Vector3.UP * 0.047 * size, 0.023, 0.024, 0.011, SEAM)
		oval(hand, Vector3(-0.04, 0.026, z * 0.87), Vector3(0.022, 0.052, 0.035), Color("442e26"))
		digits.append([root, mid, tip])
	var base = phalanx(hand, Vector3(0.024, -0.036, -0.054 * side), 0.077, 0.034, HIDE)
	var end = phalanx(base, Vector3.UP * 0.077, 0.056, 0.024, SKIN)
	digits.append([base, end])
	return digits


func jacket(arm):
	put(self, arm, Vector3.ZERO)
	var cloth = put(arm, Node3D.new(), Vector3.ZERO)
	cloth.rotation.x = PI / 2
	var rings = [Vector3(-0.5, 0.065, 0.07)]
	for i in 6:
		var y = -0.39 + i * 0.15
		var w = 0.086 + 0.009 * i
		rings.append(Vector3(y, w, w))
		rings.append(Vector3(y + 0.036, w + 0.011, w + 0.008))
		rings.append(Vector3(y + 0.064, w + 0.002, w - 0.004))
	rings.append(Vector3(0.5, 0.139, 0.139))
	contour(cloth, rings, DENIM)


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
	var wrist = hand.transform * (Vector3.DOWN * 0.115)
	arm.position = (elbow + wrist) / 2
	arm.basis = Basis.looking_at(wrist - elbow)
	arm.scale.z = elbow.distance_to(wrist)


func rig(cam: Camera3D):
	cam.near = 0.012
	self.scale = Vector3.ONE * 0.19
	self.position = Vector3(0.34, -0.36, -0.73) * 0.19
	var steel = Color("555953")
	put(self, handle, Vector3(0, 0, 0.12))
	for z in [0.151, 0.18, 0.209]:
		tube(handle, Vector3(0, 0, z), 0.066, 0.014, CARBON)
	box(self, Vector3(0, -0.058, -0.12), Vector3(0.16, 0.034, 0.23), CARBON)
	painted(tube(handle, Vector3(0, 0, -0.058), 0.062, 0.55, steel), steel)
	box(handle, Vector3(0.105, -0.026, 0.14), Vector3(0.226, 0.026, 0.03), steel).rotation.z = -0.38
	tube(handle, Vector3(0.218, -0.055, 0.14), 0.032, 0.062, CARBON)
	painted(
		oval(handle, Vector3(0.222, -0.056, 0.14), Vector3(0.089, 0.081, 0.094), CARBON), CARBON
	)
	for j in 4:
		tube(handle, Vector3(0.222, -0.056, 0.125 + 0.01 * j), 0.043, 0.004, Color("1e2120"))
	put(self, magazine, Vector3.ZERO)
	tube(magazine, Vector3(0, 0.137, 0), 0.022, 0.173, Color("ad8446"))
	for side in [-1, 1]:
		box(magazine, Vector3(side * 0.049, 0.13, 0.028), Vector3(0.036, 0.04, 0.15), CARBON)
	box(magazine, Vector3.ZERO, Vector3(0.135, 0.27, 0.21), steel)
	box(magazine, Vector3(0, -0.13, 0), Vector3(0.15, 0.04, 0.22), INK)
	for i in 6:
		box(magazine, Vector3(-0.069, i * 0.03 - 0.08, 0), Vector3(0.008, 0.012, 0.13), CARBON)
		box(self, Vector3(-0.092, -0.05, -0.55 + 0.05 * i), Vector3(0.012, 0.065, 0.022), INK)
	for i in 24:
		var a = TAU * i / 24
		var notch = box(
			self,
			Vector3(sin(a) * 0.096, 0.21 + cos(a) * 0.096, 0.178),
			Vector3(0.012, 0.012, 0.047),
			Color("252727")
		)
		notch.rotation.z = -a
	put(self, glove, Vector3.ZERO)
	hands()
	put(self, flash, Vector3(0, 0, -1.42))
	for i in 5:
		box(flash, Vector3.ZERO, Vector3(0.044, 0.34, 0.31), GOLD, true).rotation.z = i * 0.63
	flash.visible = false
	put(cam, lamp, Vector3(0.16, 0, -0.54))
	lamp.light_color = GOLD
	lamp.omni_range = 4
	lamp.light_energy = 0


# Route the wrist around the receiver between contact points.
func pose_hands(state, t, r, grip, hold, brace, tilt, drop, lift, squeeze):
	var variation = sin(weapon.fired * 2.4)
	var reach = sin(PI * grip)
	var release = sin(PI * hold)
	var returning = smoothstep(0.70, 0.79, r)
	var regrip = Timing.envelope(r, 0.875, 0.96, 0.97, 1.0)
	var breath = sin(state.elapsed * 2.3)
	var support = Transform3D(
		Basis(Vector3.BACK, 0.93), Vector3(-0.043, -0.174, -0.48 - 0.023 * inspection)
	)
	var mag_contact = (
		magazine.transform
		* Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(-0.115, -0.051, -0.014))
	)
	glove.transform = support.interpolate_with(mag_contact, hold)
	glove.position += (
		Vector3(-0.165 - 0.018 * variation, -0.092 - 0.042 * returning, 0.028 - 0.064 * returning)
		* release
	)
	var pistol = Transform3D(
		Basis(Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN), Vector3(0.072, -0.212, 0.172)
	)
	var ball = handle.transform * Vector3(0.222, -0.056, 0.14)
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
			(1.5 - i) * (0.019 + 0.083 * release + 0.01 * inspection),
			0,
			-0.50 + 0.55 * hold + 0.16 * release
		)
		finger[1].rotation.z = -0.63 - 0.061 * i - 0.26 * grab + 0.48 * release - tension
		finger[2].rotation.z = -0.47 - 0.047 * i - 0.39 * grab + 0.27 * release - tension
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
	support_digits[4][0].rotation = Vector3(
		0.18 + 0.16 * hold, 0, -2.56 - 0.32 * hold + 0.38 * release
	)
	support_digits[4][1].rotation.z = 1.12 - 0.43 * hold - 0.06 * brace
	firing_digits[4][0].rotation = Vector3(
		-0.58 + 0.94 * grip, 0, -1.98 + 0.93 * grip + 0.34 * reach - 0.06 * brace
	)
	firing_digits[4][1].rotation.z = 0.78 - 0.19 * grip
	fit_arm(
		sleeve,
		glove,
		Vector3(
			-0.57 - 0.16 * tilt - 0.08 * release,
			-0.56 - 0.21 * tilt - 0.22 * drop + 0.012 * breath,
			0.44
		)
	)
	fit_arm(
		firing_sleeve,
		firing_palm,
		Vector3(0.38 + 0.19 * grip, -0.54 + 0.26 * grip + 0.07 * lift, 0.63)
	)


func animate_weapon(dt, run, slide, state: ViewMotion):
	# Sample both actions from the physics clocks, including after pause.
	var t = weapon.animation_time
	var squeeze = Timing.envelope(t, 0, 0.016, 0.07, 0.19)
	trigger_pivot.rotation.x = -0.29 * squeeze
	for i in meter.size():
		meter[i].visible = i < weapon.ammo
	var r = clampf(1.0 - weapon.reload_time / weapon.definition.reload_seconds, 0, 1)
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
	handle.position.z = 0.12 + 0.135 * pull
	var blast = exp(-47 * t) if weapon.bolt > 0 else 0.0
	flash.visible = t < 0.046
	flash.rotation.z = weapon.fired * 2.4 + t * 14
	flash.scale = Vector3(1, 1, 1.7) * (0.18 + blast)
	lamp.light_energy = 5.4 * blast

	# Draw the magazine straight clear, sweep below frame, then seat and tap.
	var tilt = Timing.envelope(r, 0, 0.22, 0.75, 1)
	var hold = Timing.envelope(r, 0, 0.19, 0.79, 1)
	var drop = Timing.envelope(r, 0.213, 0.433, 0.556, 0.739)
	var sweep = Timing.envelope(r, 0.312, 0.474, 0.532, 0.679)
	var seat = Timing.envelope(r, 0.709, 0.739, 0.748, 0.815)
	magazine.rotation = Vector3((0.21 + 0.046 * variation) * sweep, -0.2 * sweep, -0.32 * sweep)
	magazine.position = Vector3(
		(-0.26 + 0.033 * variation) * sweep,
		-0.21 - 0.76 * drop + 0.016 * seat,
		-0.12 + 0.17 * sweep
	)
	var brace = Timing.envelope(t, 0, 0.048, 0.078, 0.224) + 0.42 * seat
	pose_hands(state, t, r, grip, hold, brace, tilt, drop, lift, squeeze)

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
	var offset = Vector3(0.34, -0.36, -0.73)
	offset += Vector3(
		0.021 * sin(state.stride) * gait,
		0.014 * cos(2 * state.stride) * gait,
		0.009 * sin(state.stride * 2) * gait
	)
	offset += Vector3(0.005 * sin(state.elapsed * 2), 0.006 * cos(state.elapsed * 2.3), 0)
	offset += Vector3(state.swing.x, state.swing.y - 0.31 * state.landing, 0.166 * push)
	offset += Vector3(
		-0.105 * tilt - 0.192 * cradle,
		0.128 * tilt + 0.016 * seat,
		-0.234 * cradle + 0.036 * pull - 0.026 * drive
	)
	offset += Vector3(-0.055 * low, -0.08 * low - 0.024 * slide, 0.055 * low)
	var angles = Vector3(
		0.17 * rise - 0.1 * low + 0.1 * tilt + state.swing.y * 0.55,
		0.115 - state.swing.x + 0.16 * tilt - 0.109 * cradle - 0.044 * low,
		state.swing.z - 0.73 * tilt - 0.17 * slide + 0.095 * pull - 0.28 * low + 0.035 * rise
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
		Vector3(0.135, -0.162 + 0.006 * sin(state.elapsed * 2), -0.94), inspect_weight
	)
	angles = angles.lerp(
		Vector3(
			-0.06,
			1.24 + 0.041 * sin(state.elapsed * 1.62),
			-0.11 + 0.048 * sin(state.elapsed * 2.1)
		),
		inspect_weight
	)
	var breath = sin(state.elapsed * 1.63)
	offset.y += 0.009 * breath * (1 - work)
	angles.z += 0.009 * cos(state.elapsed * 1.63) * (1 - work)
	var ads = smoothstep(0.0, 0.81, state.zoom)
	self.position = offset.lerp(Vector3(0, -0.21, -0.55), ads) * 0.19
	self.rotation = angles * (1 - ads)
