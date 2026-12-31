extends "res://src/render/geometry.gd"
var type_display: Font


func build(cam: Camera3D, font: Font):
	type_display = font
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = material("dusk")
	env.fog_sky_affect = 0.0
	env.background_color = Color("375672")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8fb6eb")
	env.ambient_light_energy = 0.58
	env.fog_enabled = true
	env.fog_light_color = Color("375672")
	env.fog_density = 0.017
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 0.82
	env.glow_intensity = 0.48
	cam.environment = env
	var sun = put(self, DirectionalLight3D.new(), Vector3.ZERO)
	sun.rotation_degrees = Vector3(-34, -48, 0)
	sun.light_color = Color("ff9970")
	sun.light_energy = 0.72
	sun.shadow_enabled = true
	district()


func cable(a, b, sag):
	var prev = a
	for i in range(1, 15):
		var t = i / 14.0
		var pt = a.lerp(b, t) - Vector3.UP * sin(PI * t) * sag
		bar(self, prev, pt, 0.026, INK)
		if i % 2 == 0:
			drum(self, pt - Vector3.UP * 0.15, 0.1, 0.13, 0.26, GOLD, true, 6)
		prev = pt


func district():
	var floor_body = block(Vector3(0, -0.5, 0), Vector3(1000, 1, 1000), INK)
	var road = material("road")
	floor_body.get_child(1).material_override = road
	var signs = PackedFloat32Array()
	for i in 85:
		var a = i * TAU / 85
		var h = randf_range(9, 47)
		var p = Vector3(cos(a) * 158, h / 2, sin(a) * 158)
		drum(self, p, randf_range(2, 11), 24, h, Color("512e48"), false, 6)
		if i % 4 == 0:
			drum(self, p + Vector3.UP * h * 0.67, 2, 4, h * 0.4, INK, false, 8)
	for i in range(-4, 5):
		for j in range(-4, 5):
			var p = Vector3(i * 28 + 14, 0, j * 28 + 14)
			var h = randf_range(5, 12)
			var close = p.length() < 54
			var neon = [Color("36dfff"), Color("ff397d"), Color("ffa443")].pick_random()
			var paint = (
				[Color("394257"), Color("934137"), Color("754059"), Color("35465a")].pick_random()
			)
			var b = put(self, StaticBody3D.new(), p)
			solid(b, Vector3(13, h, 12), Vector3.UP * h / 2)
			var corner = 1 if p.x < 0 else -1
			box(b, Vector3(0, h / 2, 0), Vector3(12.8, h, 11.9), paint)
			var front = put(b, Node3D.new(), Vector3.ZERO)
			if j >= 0:
				front.rotation.y = PI
			var tower = Vector3(corner * (1 if j < 0 else -1) * 4.85, 0, 4.4)
			drum(front, tower + Vector3.UP * (h + 1) * 0.5, 2.12, 2.12, h + 1, paint)
			for y in [0.42, 3.3, h]:
				var lit = y == 3.3
				box(front, Vector3(0, y, 0), Vector3(13.2, 0.22, 12.22), INK)
				drum(front, tower + Vector3.UP * y, 2.24, 2.24, 0.25, INK)
				if lit or y == h:
					drum(front, tower + Vector3.UP * (y + 0.16), 2.26, 2.26, 0.075, neon, true)
			box(front, Vector3(0, 2, 6.03), Vector3(11, 2.1, 0.15), INK)
			box(front, Vector3(0, 3.2, 6.52), Vector3(11, 0.12, 1.48), neon, true)
			if close:
				for floor_index in range(int((h - 5) / 2.3)):
					var y = 6.32 + floor_index * 2.3
					for w in range(-4, 5, 2):
						box(front, Vector3(w, y, 6.01), Vector3(1.69, 1.24, 0.15), INK)
						box(
							front,
							Vector3(w, y, 6.1),
							Vector3(1.51, 0.98, 0.06),
							Color("da743b") if (w + floor_index) % 3 == 0 else Color("343954")
						)
						box(front, Vector3(w, y + 0.33, 6.16), Vector3(1.77, 0.14, 0.36), INK)
				for k in range(-4, 5):
					box(front, Vector3(k, 1.965, 6.13), Vector3(0.84, 1.68, 0.09), Color("235069"))
					box(front, Vector3(k, 2.56, 6.19), Vector3(0.82, 0.054, 0.05), GOLD, true)
				for k in 3:
					box(front, Vector3(0, 3.6 + 0.17 * k, 6.025), Vector3(12, 0.065, 0.065), INK)
				for side in [-1, 1]:
					for k in 4:
						box(
							front,
							Vector3(6.46 * side, 2.1, k * 2.2 - 3),
							Vector3(0.18, 2.7, 1.84),
							INK
						)
						box(
							front,
							Vector3(6.58 * side, 3.1, k * 2.2 - 3),
							Vector3(0.12, 0.12, 1.8),
							neon,
							true
						)
				for v in range(3):
					drum(
						front,
						tower + Vector3.UP * (h - 0.56 - v * 0.21),
						2.155,
						2.155,
						0.086,
						neon,
						true
					)
				var pole = tower + Vector3.UP * (h + 2.4)
				drum(front, pole, 0.07, 0.11, 5, INK)
				drum(front, pole + Vector3.UP * 2.5, 0.105, 0.105, 0.32, RED, true)
			var tank = Vector3(-2, h + 1.45, -1)
			drum(front, tank, 1.96, 1.96, 2.9, INK)
			drum(front, tank + Vector3.UP * 1.72, 0.4, 2.1, 0.6, paint)
			drum(front, tank, 2, 2, 0.12, neon, true)
			var nameplate = (
				["ORBIT 09", "SUNDOG", "MOTEL", "KILO GAS", "88.7 FM", "LAST STOP"].pick_random()
			)
			if i == -1 and j == -1:
				nameplate = "BLUE COMET"
			if i == 0 and j == -1:
				nameplate = "MOTEL"
			signboard(front, Vector3(-tower.x * 0.25, 4.74, 6.26), nameplate, neon)
			signs.append_array(PackedFloat32Array([neon.r, neon.g, neon.b, 1.0]))
			if close:
				var spill = put(front, OmniLight3D.new(), Vector3(0, 3, 7.8))
				spill.light_color = neon
				spill.light_energy = 2.4
				spill.omni_range = 9.0
			var drum_pos = p + Vector3(-9, 1, randf_range(-5, 5))
			var cover = put(self, StaticBody3D.new(), drum_pos)
			if absf(drum_pos.x) < 7 and drum_pos.z < 8:
				cover.add_to_group("range_cover")
			solid(cover, Vector3(2.7, 2, 2.7))
			drum(cover, Vector3.ZERO, 1.26, 1.46, 2, Color("713d40"), false, 8)
			drum(cover, Vector3.UP * 0.58, 1.36, 1.39, 0.15, GOLD, true, 8)
	road.set_shader_parameter("signs", signs)
	for z in [-63, -36, -10, 19, 47]:
		cable(Vector3(-8, 8, z), Vector3(8, 9, z + 2), 2.1)
		cable(Vector3(-8, 8, z), Vector3(8, 9, z + 2), 1.15)
		for s in [-1, 1]:
			drum(self, Vector3(8 * s, 4.6, z + 1 + s), 0.08, 0.14, 9.2, INK)
			bar(self, Vector3(8 * s, 6, z + 1 + s), Vector3(5.8 * s, 6.9, z + 1 + s), 0.08, INK)
			box(self, Vector3(5.8 * s, 6.86, z + 1 + s), Vector3(1.25, 0.13, 0.36), GOLD, true)


func signboard(parent, pos, words, color):
	var label = put(parent, Label3D.new(), pos)
	label.text = words
	label.font = type_display
	label.font_size = 96
	label.pixel_size = 0.013
	label.modulate = color
	label.outline_size = 10
	label.double_sided = true


func add_rain(player: Node3D):
	var rain = put(player, CPUParticles3D.new(), Vector3.UP * 9)
	rain.emitting = false
	rain.amount = 1350
	rain.lifetime = 0.85
	rain.local_coords = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(14, 0.2, 14)
	rain.direction = Vector3(-0.12, -1, 0)
	rain.spread = 2.0
	rain.gravity = Vector3.ZERO
	rain.initial_velocity_min = 15
	rain.initial_velocity_max = 18
	rain.particle_flag_align_y = true
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var drop = BoxMesh.new()
	drop.size = Vector3(0.009, 0.28, 0.009)
	var mist = StandardMaterial3D.new()
	mist.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist.albedo_color = Color(0.62, 0.84, 1, 0.24)
	drop.material = mist
	rain.mesh = drop
	rain.preprocess = 0.85
	rain.emitting = true
	return rain
