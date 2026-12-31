extends RefCounted

const PLUME = preload("res://art/pinefall/plume.gdshader")


static func stream(
	parent,
	at: Vector3,
	tint: Color,
	size: float,
	life: float,
	count: int,
	burst := false,
	fire := false
):
	var emitter = CPUParticles3D.new()
	emitter.emitting = false
	emitter.one_shot = burst
	emitter.explosiveness = .94 if burst else 0.
	emitter.local_coords = false
	emitter.amount = count
	emitter.lifetime = life
	emitter.randomness = .26
	emitter.preprocess = 0. if burst else life
	emitter.direction = Vector3.UP
	emitter.spread = 24 if fire else 12
	emitter.gravity = Vector3(-.47, .13, .04)
	emitter.initial_velocity_min = .63
	emitter.initial_velocity_max = 1.31
	emitter.scale_amount_min = .68
	emitter.scale_amount_max = 1.14
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad = QuadMesh.new()
	quad.size = Vector2(size, size * (1.68 if fire else 1.0))
	var mat = ShaderMaterial.new()
	mat.shader = PLUME
	mat.set_shader_parameter("flame", fire)
	quad.material = mat
	emitter.mesh = quad
	var colors = Gradient.new()
	colors.colors = PackedColorArray(
		[Color(tint, 0), tint, Color(tint, tint.a * .48), Color(tint, 0)]
	)
	colors.offsets = PackedFloat32Array([0, .075, .48, 1])
	emitter.color_ramp = colors
	var curve = Curve.new()
	curve.add_point(Vector2(0, .52 if fire else .21))
	curve.add_point(Vector2(.29, 1 if fire else .53))
	curve.add_point(Vector2(1, .045 if fire else 1))
	emitter.scale_amount_curve = curve
	parent.add_child(emitter)
	emitter.position = at
	if burst:
		emitter.finished.connect(emitter.queue_free)
	else:
		emitter.emitting = true
	return emitter


static func puff(
	parent, at: Vector3, direction: Vector3, tint: Color, size: float, duration: float
):
	var emitter = stream(parent, at, tint, size, duration, 8, true)
	emitter.direction = direction
	emitter.spread = 40
	emitter.gravity = Vector3(-.46, 1.0, 0)
	emitter.initial_velocity_min = size * .35
	emitter.initial_velocity_max = size * 1.65
	emitter.emitting = true
	return emitter


static func coals(parent, at):
	var emitter = CPUParticles3D.new()
	emitter.amount = 44
	emitter.lifetime = 1.47
	emitter.preprocess = 1.5
	emitter.direction = Vector3.UP
	emitter.spread = 23
	emitter.gravity = Vector3(-.8, -.26, .14)
	emitter.initial_velocity_min = .58
	emitter.initial_velocity_max = 1.92
	emitter.particle_flag_align_y = true
	emitter.scale_amount_min = .28
	emitter.scale_amount_max = 1.
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ember = BoxMesh.new()
	ember.size = Vector3(.012, .045, .012)
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	var color = Gradient.new()
	color.colors = PackedColorArray([Color(1, .87, .41), Color(1, .25, .03), Color(.6, .06, 0, 0)])
	emitter.color_ramp = color
	ember.material = mat
	emitter.mesh = ember
	parent.add_child(emitter)
	emitter.position = at
