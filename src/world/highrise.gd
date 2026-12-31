extends "res://src/world/district.gd"

const Pane = preload("res://src/world/window_pane.gd")
const WIND = Vector3(-3.5, 0, 0)
const STREET = -56.0
const PINK = Color("ff387d")
const BLUE = Color("45eaff")
const STEEL = Color("253148")
# Each point marks the walking surface at the middle of a patrol.
const ROUTES = [
	Vector3(-19, -6, -22),
	Vector3(2, -11, -84),
	Vector3(29, 1, -40),
	Vector3(-2, STREET, -63),
	Vector3(-19, 5, -22),
	Vector3(29, -19, -40),
	Vector3(6, STREET, -73),
	Vector3(2, 6, -84),
	Vector3(-19, -19, -22)
]
const Operation = preload("res://src/combat/operation.gd")
var exit_label: Label3D
var indicators: Array[MeshInstance3D] = []
var exit_light: OmniLight3D
var bench: Node3D
var panes: Array[Pane] = []
var glass_sound := Pane.make_sound()
var facade = material("night_facade")
var traffic: Array[Node3D] = []


func build(cam: Camera3D, font: Font):
	super.build(cam, font)
	var env := cam.environment
	env.fog_density = 0.0052
	env.fog_light_color = Color("344557")
	env.fog_sky_affect = 0.6
	env.ambient_light_color = Color("a2bcff")
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.background_mode = Environment.BG_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.sky.sky_material.sky_top_color = Color("263d5e")
	env.sky.sky_material.sky_horizon_color = Color("a2bed4")
	env.sky.sky_material.ground_horizon_color = Color("725570")
	env.sky.sky_material.ground_bottom_color = Color("101625")
	env.background_color = Color("293253")


func add_rain(_player: Node3D):
	# Keep the rain outside when the player steps away from the window.
	var anchor = put(self, Node3D.new(), Vector3(0, 0, -9))
	super.add_rain(anchor)


func district():
	_room()
	_avenue()
	_tower(-19, -22, [-19, -6, 5], PINK, "K I R I")
	_tower(29, -40, [-19, 1], BLUE, "AXON")
	_tower(2, -84, [-11, 6], GOLD, "N O V A")
	for row in 3:
		for i in 13:
			var x := (i - 6) * 23.0 + randf_range(-6, 6)
			var z := -126.0 - row * 38.0
			var top := randf_range(14, 60) + row * 24
			_slab(x, z, STREET, top, randf_range(15, 24), 24)
			_slab(x, z, top, top + 5, 11, 12)
			drum(self, Vector3(x, top + 10, z), 0.12, 0.25, 15, STEEL)
			box(self, Vector3(x, top + 17.5, z), Vector3.ONE * 0.7, RED, true)
	for side in [-1, 1]:
		for i in 5:
			var x := float(side * (56 + i * 6))
			_slab(x, -12 - 24 * i, STREET, randf_range(12, 82), 24, 21)
		for j in 3:
			var start := Vector3(side * 4, 4.8 + j * 0.23, 6)
			var end := Vector3(side * 40, 2 + j * 0.6, -29)
			var prev := start
			for k in range(1, 19):
				var t := k / 18.0
				var pt := start.lerp(end, t) - Vector3.UP * sin(PI * t) * (4 + j * 0.42)
				bar(self, prev, pt, 0.024, INK)
				prev = pt


func _pane(at: Vector3, size: Vector2):
	var pane := Pane.new()
	put(self, pane, at)
	pane.setup(size, glass_sound)
	panes.append(pane)


func broken_panes() -> Array:
	var result := []
	for i in panes.size():
		if panes[i].broken:
			result.append(i)
	return result


func _workbench():
	bench = put(self, Node3D.new(), Vector3(0, 0.79, 6.845))
	var top = block(Vector3(0, 0.75, 6.845), Vector3(2.57, 0.08, 0.45), STEEL)
	var wood = material("highrise/table")
	wood.set_shader_parameter("boards", preload("res://art/highrise/desk_diff.jpg"))
	wood.set_shader_parameter("grain", preload("res://art/highrise/desk_nor_gl.jpg"))
	wood.set_shader_parameter("wear", preload("res://art/highrise/desk_rough.jpg"))
	top.set_meta("surface", "wood")
	top.get_child(1).material_override = wood
	bench.set_meta("finish", wood)
	for side in [-1, 1]:
		block(Vector3(side * 1.17, 0.35, 6.845), Vector3(0.08, 0.71, 0.4), STEEL)
		var light = put(self, OmniLight3D.new(), Vector3(side * 1.32, 1.87, 6.89))
		light.light_color = Color("ffbb92") if side < 0 else Color("98c9ef")
		light.light_energy = 1.45
		light.omni_range = 3.1
		light.omni_attenuation = 1.3
	var probe = put(self, ReflectionProbe.new(), Vector3(0, 1.23, 6.94))
	probe.size = Vector3(5, 4, 5)
	probe.max_distance = 130
	probe.cull_mask = 1
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	probe.intensity = 0.0
	probe.enable_shadows = false
	# Compatibility builds the cubemap and roughness mip levels over several draws.
	if DisplayServer.get_name() != "headless":
		for i in 16:
			await RenderingServer.frame_post_draw
		create_tween().tween_property(probe, "intensity", 1.15, 0.18)


func update_exit(unlocked: bool):
	var text = "EVAC   /   OPEN" if unlocked else "EVAC   /   LOCKED"
	if exit_label.text == text:
		return
	exit_label.text = text
	exit_label.modulate = ICE if unlocked else PINK
	exit_light.light_color = exit_label.modulate
	for strip in indicators:
		strip.material_override.albedo_color = exit_label.modulate * Color(1.6, 1.6, 1.6)


func _exit_door():
	var center = Operation.EXIT
	box(self, center + Vector3(0, 2.81, 1.03), Vector3(2.39, 0.22, 0.21), CARBON)
	box(self, center + Vector3(0, 2.15, 1.02), Vector3(1.93, 0.39, 0.08), Color("081018"))
	for side in [-1, 1]:
		for panel in 4:
			var pos = center + Vector3(side * (1.61 + panel * 0.88), 1.89, 1.095)
			box(self, pos, Vector3(0.856, 3.68, 0.061), Color("293349"))
			for j in 5:
				box(
					self,
					pos + Vector3(0, -1.45 + j * 0.075, -0.047),
					Vector3(0.61, 0.04, 0.05),
					CARBON
				)
		for y in [0.21, 3.05]:
			box(self, center + Vector3(side * 2.91, y, 1.02), Vector3(3.42, 0.075, 0.08), CARBON)
		for i in 3:
			for sign_y in [-1, 1]:
				var arrow = box(
					self,
					center + Vector3(side * (1.57 + i * 0.36), 1.41 + 0.112 * sign_y, 1.04),
					Vector3(0.055, 0.294, 0.022),
					GOLD,
					true
				)
				arrow.rotation.z = -side * sign_y * 0.65
		var strip = box(
			self, center + Vector3(side * 1.084, 1.35, 0.99), Vector3(0.045, 2.67, 0.065), ICE, true
		)
		strip.material_override = strip.material_override.duplicate()
		indicators.append(strip)
		box(self, center + Vector3(side * 0.132, 1.16, 1.007), Vector3(0.054, 0.48, 0.087), CARBON)
		box(
			self,
			center + Vector3(side * 0.51, 1.34, 1.09),
			Vector3(0.99, 2.68, 0.08),
			Color("344255")
		)
		box(self, center + Vector3(side * 1.04, 1.34, 1.06), Vector3(0.04, 2.68, 0.09), STEEL)
		box(self, center + Vector3(side, 0.012, 0), Vector3(0.036, 0.015, 1.99), GOLD, true)
	box(self, center + Vector3(0, 0.012, -1), Vector3(2.03, 0.015, 0.04), GOLD, true)
	exit_label = put(self, Label3D.new(), center + Vector3(0, 2.14, 0.961))
	exit_label.rotation.y = PI
	exit_label.font_size = 56
	exit_label.pixel_size = 0.0038
	exit_light = put(self, OmniLight3D.new(), center + Vector3.UP * 2.4)
	exit_light.omni_range = 3.2
	exit_light.light_energy = 1.6
	update_exit(false)


func _room():
	_exit_door()
	_workbench()
	block(Vector3(0, -0.3, 10), Vector3(10, 0.6, 7.8), STEEL)
	block(Vector3(0, 2, 14), Vector3(10, 5, 0.4), INK)
	block(Vector3(0, 4, 10), Vector3(10, 0.4, 8), STEEL)
	block(Vector3(0, 0.11, 6.24), Vector3(10, 0.22, 0.38), STEEL)
	block(Vector3(0, 3.6, 6.25), Vector3(10, 0.75, 0.35), INK)
	# The safety rail blocks the controller but lets ballistic rays pass.
	var guard = put(self, StaticBody3D.new(), Vector3(0, 2, 6.16))
	guard.collision_layer = 2
	solid(guard, Vector3(10, 4, 0.1))
	for side in [-1, 1]:
		block(Vector3(4.85 * side, 2, 10), Vector3(0.3, 4, 8), STEEL)
		block(Vector3(3.23 * side, 2, 6.25), Vector3(3.54, 4, 0.36), INK)
		box(self, Vector3(1.49 * side, 1.75, 6.48), Vector3(0.16, 3.5, 0.2), STEEL)
		box(
			self,
			Vector3(1.42 * side, 1.75, 6.59),
			Vector3(0.018, 3.5, 0.012),
			PINK if side < 0 else BLUE,
			true
		)
		for i in 18:
			box(self, Vector3(1.78 * side, 0.45 + i * 0.14, 6.49), Vector3(0.28, 0.05, 0.08), STEEL)
	for i in 4:
		box(self, Vector3(0, 3.18 - i * 0.095, 6.42), Vector3(4.6, 0.048, 0.18), STEEL)
	box(self, Vector3(0, 0.22, 6.38), Vector3(4.65, 0.018, 0.026), BLUE, true)


func _slab(x: float, z: float, low: float, high: float, width: float, depth: float):
	var body = block(Vector3(x, (low + high) / 2, z), Vector3(width, high - low, depth), INK)
	body.get_child(1).material_override = facade


func _tower(x: float, z: float, levels: Array, tint: Color, brand: String):
	var low := STREET
	for y in levels:
		for bay in range(-2, 3):
			_pane(Vector3(x + bay * 3, y + 2.2, z + 0.94), Vector2(3, 4.4))
		_slab(x, z - 9, low, y, 21, 20)
		low = y + 4.4
		block(Vector3(x, y + 2.2, z - 6), Vector3(21, 4.4, 1), STEEL)
		box(
			self,
			Vector3(x, y + 2.3, z - 5.45),
			Vector3(19, 3.6, 0.08),
			tint.lerp(Color("9bb0ba"), 0.55).darkened(0.47),
			true
		)
		for i in range(-4, 5):
			box(self, Vector3(x + i * 2.1, y + 2.2, z - 5.3), Vector3(0.13, 4.4, 0.2), INK)
			box(
				self,
				Vector3(x + i * 2.1, y + 4.25, z - 2),
				Vector3(1.6, 0.08, 3),
				Color("ccedff"),
				true
			)
		for side in [-1, 1]:
			block(Vector3(x + side * 9, y + 2.2, z - 2.3), Vector3(3, 4.4, 6.6), STEEL)
			block(Vector3(x + side * 5.8, y + 0.55, z - 2), Vector3(2.6, 1.1, 1.2), INK)
			box(self, Vector3(x + side * 5.8, y + 1.5, z - 2), Vector3(1.1, 0.6, 0.12), BLUE, true)
		box(self, Vector3(x, y - 0.12, z + 1.07), Vector3(21, 0.16, 0.16), tint, true)
	_slab(x, z - 9, low, 46, 21, 20)
	for side in [-1, 1]:
		box(self, Vector3(x + side * 10.4, -5, z + 1.12), Vector3(0.18, 98, 0.22), tint, true)
	for level in [-32, 15, 26]:
		for i in 5:
			var pos := Vector3(x - 7 + i * 3.2, level, z + 1.45)
			box(self, pos, Vector3(2.8, 1.6, 1), STEEL)
			for j in 4:
				box(self, pos + Vector3(0, j * 0.28 - 0.4, 0.54), Vector3(2.5, 0.14, 0.1), INK)
	for i in 3:
		var pipe_x := x + (9.4 - i * 0.38) * signf(x)
		drum(self, Vector3(pipe_x, -4, z + 1.38), 0.14, 0.14, 96, STEEL)
	var sign_x := x + (8.7 if x < 0 else -8.7)
	block(Vector3(sign_x, -4, z + 1.4), Vector3(3.3, 14, 0.7), INK)
	box(self, Vector3(sign_x, -4, z + 1.8), Vector3(3.1, 13.8, 0.1), tint, true)
	box(self, Vector3(sign_x, -4, z + 1.9), Vector3(2.92, 13.62, 0.1), INK, true)
	var label = put(self, Label3D.new(), Vector3(sign_x, -4, z + 2))
	var glow = put(self, MeshInstance3D.new(), Vector3(sign_x, -4, z + 2.25))
	var panel := QuadMesh.new()
	panel.size = Vector2(12, 23)
	glow.mesh = panel
	var spill = material("neon_spill")
	spill.set_shader_parameter("tint", tint)
	glow.material_override = spill
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.font = type_display
	label.font_size = 112
	label.pixel_size = 0.019
	label.modulate = tint
	label.text = "\n".join(brand.replace(" ", "").split(""))


func _avenue():
	var road = block(Vector3(0, STREET - 0.5, -60), Vector3(260, 1, 160), Color("263048"))
	road.get_child(1).material_override = material("highrise/asphalt")
	for i in range(-8, 9):
		var x := i * 9.0
		for z in [-59, -78]:
			var pos := Vector3(x, STREET, z)
			drum(self, pos + Vector3.UP * 2.7, 0.07, 0.13, 5.4, STEEL)
			box(self, pos + Vector3.UP * 5.4, Vector3(1.4, 0.22, 0.6), GOLD, true)
			box(self, pos + Vector3.UP * 0.08, Vector3(8.2, 0.16, 1.4), STEEL)
	for z in [-61, -75]:
		box(self, Vector3(0, STREET + 0.02, z), Vector3(210, 0.04, 0.16), BLUE, true)
	for i in range(-14, 15):
		box(self, Vector3(i * 6, STREET + 0.02, -68), Vector3(3, 0.04, 0.13), GOLD, true)
	for i in 8:
		box(
			self, Vector3(11, STREET + 0.02, -62 - i * 1.6), Vector3(4, 0.04, 0.72), Color("9dbbcc")
		)
	for i in 12:
		var car = put(self, Node3D.new(), Vector3(i * 14 - 84, STREET + 0.6, -66 if i % 2 else -70))
		traffic.append(car)
		car.rotation.y = PI if i % 2 else 0.0
		box(car, Vector3.ZERO, Vector3(4.5, 1, 1.9), STEEL)
		box(car, Vector3.UP * 0.67, Vector3(2.4, 0.6, 1.65), INK)
		for side in [-1, 1]:
			box(
				car,
				Vector3(side * 2.2, 0.22, 0),
				Vector3(0.2, 0.16, 1.8),
				RED if side < 0 else ICE,
				true
			)


func _physics_process(delta: float):
	for car in traffic:
		car.position.x = wrapf(car.position.x + car.basis.x.x * delta * 11, -84, 84)
