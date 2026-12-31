extends SubViewport

const WEAPON_LAYER := 1 << 8
var sight := Camera3D.new()
var glass := ShaderMaterial.new()
var eye: Camera3D


func setup(camera: Camera3D, rifle: Node3D, lens: MeshInstance3D, angle: float):
	eye = camera
	size = Vector2i(640, 640)
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	gui_disable_input = true
	world_3d = eye.get_world_3d()
	for part in rifle.find_children("*", "GeometryInstance3D", true, false):
		part.layers = WEAPON_LAYER
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sight.cull_mask = eye.cull_mask & ~WEAPON_LAYER
	sight.environment = eye.environment
	sight.fov = angle
	sight.near = 0.16
	sight.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(sight)
	sight.current = true
	glass.shader = preload("res://art/optic.gdshader")
	glass.set_shader_parameter("view", get_texture())
	lens.material_override = glass


func focus(zoom: float):
	var active := zoom > 0.38
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	glass.set_shader_parameter("focus", smoothstep(0.42, 0.88, zoom))
	if active:
		sight.environment = eye.environment
		sight.global_transform = eye.global_transform
