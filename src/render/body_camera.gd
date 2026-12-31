extends ColorRect

var lens := ShaderMaterial.new()
var torch := SpotLight3D.new()
var dot := MeshInstance3D.new()
var laser := false


func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lens.shader = preload("res://art/body_lens.gdshader")
	material = lens


func setup(camera: Camera3D, world: Node3D):
	camera.add_child(torch)
	torch.position = Vector3(0.09, -0.05, -0.49)
	torch.spot_range = 55
	torch.spot_angle = 15
	torch.spot_angle_attenuation = 3.8
	torch.light_energy = 8
	torch.light_color = Color("fff1d9")
	torch.shadow_enabled = true
	torch.hide()
	world.add_child(dot)
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1
	var finish := StandardMaterial3D.new()
	finish.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	finish.albedo_color = Color(2.5, 0.04, 0.01)
	mesh.material = finish
	dot.mesh = mesh
	dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dot.hide()


func update_lens(state: MatchState, shock: float, age: float):
	lens.set_shader_parameter("zoom", state.zoom)
	lens.set_shader_parameter("clock_time", state.elapsed)
	lens.set_shader_parameter("shock", shock)
	lens.set_shader_parameter(
		"exposure", smoothstep(0.02, 0.06, age) * (1.0 - smoothstep(0.07, 0.28, age))
	)


func update_laser(cam: Camera3D, body: CharacterBody3D, direction: Vector3):
	dot.hide()
	if not laser:
		return
	var start := cam.global_position + cam.global_basis * Vector3(0.033, -0.055, 0)
	var ray := PhysicsRayQueryParameters3D.create(
		start, start + direction * 155, 1, [body.get_rid()]
	)
	var hit := cam.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		dot.global_position = hit.position + hit.normal * 0.004
		dot.scale = Vector3.ONE * clampf(start.distance_to(hit.position) * 0.004, 0.008, 0.28)
		dot.show()
