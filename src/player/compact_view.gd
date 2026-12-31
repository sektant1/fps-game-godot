extends "res://src/player/rifle_view.gd"

var sidearm := false


func gunsmith():
	sidearm = weapon.definition.id == &"pistol"
	var model = finished_model()
	add_child(handle)
	add_child(magazine)
	add_child(trigger_pivot)
	model.get_node("Slide").reparent(handle, false)
	model.get_node("Mag").reparent(magazine, false)
	if not sidearm:
		shape(self, sphere, Vector3(0, 0.154, -0.124), Color(4, 0.08, 0.01), true).scale = (
			Vector3.ONE * 0.006
		)


func rig(cam: Camera3D):
	super.rig(cam)
	flash.position.z = -0.286 if sidearm else -0.83


func animate_weapon(dt, run, slide, state: ViewMotion):
	var t = weapon.definition.cycle_seconds - weapon.bolt
	var r = clampf(1.0 - weapon.reload_time / weapon.reload_duration, 0, 1)
	var rise = Timing.envelope(t, 0, 0.022, 0.032, weapon.definition.cycle_seconds)
	var tilt = Timing.envelope(r, 0, 0.22, 0.75, 1)
	var hold = Timing.envelope(r, 0, 0.204, 0.775, 1)
	var drop = Timing.envelope(r, 0.213, 0.433, 0.556, 0.739)
	handle.position.z = rise * (0.077 if sidearm else 0.034)
	if (
		sidearm
		and not weapon.spares.is_empty()
		and not weapon.chambered
		and (weapon.ammo == 0 or weapon.empty_reload)
	):
		var lock = smoothstep(0, .026, t)
		if weapon.empty_reload:
			lock *= 1 - smoothstep(.864, .922, r)
		handle.position.z = maxf(handle.position.z, .077 * lock)
	magazine.rotation.x = -0.29 if sidearm else 0.0
	magazine.position = Vector3(0, -0.207, 0.153) if sidearm else Vector3(0, -0.2, -0.174)
	magazine.position += Vector3(-0.09, -0.34, 0.1) * drop
	var ads = smoothstep(0, 1, state.zoom)
	var checking = (
		Input.is_action_pressed("inspect") and weapon.aim == 0 and r == 1 and weapon.bolt == 0
	)
	inspection = move_toward(inspection, float(checking), dt * 3)
	dash_pose = lerpf(dash_pose, float(state.dashing or state.diving), 1 - exp(-12 * dt))
	var rest = Vector3(0.29, -0.32, -0.89) if sidearm else Vector3(0.335, -0.375, -0.79)
	rest += Vector3(
		state.swing.x, state.swing.y + 0.014 * cos(2 * state.stride) * run - 0.28 * state.landing, 0
	)
	rest += Vector3(-0.09, 0.11, -0.14) * tilt + Vector3(-0.13, 0.135, -0.12) * inspection
	var sight = Vector3(0, -0.081, -0.99) if sidearm else Vector3(0, -0.154, -0.74)
	position = (rest.lerp(sight, ads) + Vector3(0, -0.09 * dash_pose, 0.048 * rise)) * scale.x
	rotation = (
		Vector3(
			0.13 + state.swing.y - 0.18 * dash_pose,
			0.18 - state.swing.x + inspection,
			state.swing.z - 0.48 * tilt - 0.21 * slide
		)
		* (1 - ads)
	)
	position += Vector3(.06, -.14, 0) * state.packing
	rotation.z -= .26 * state.packing
	rotation.x += rise * (0.111 if sidearm else 0.042)
	pose_hands(state, t, r, 0, hold, rise, drop, 0, rise)
	flash.visible = t < 0.032
	flame.set_shader_parameter("phase", weapon.fired * 2.4 + t * 15)
	flame.set_shader_parameter("energy", exp(-65 * t))
	flash.scale = Vector3.ONE * 0.57
	lamp.global_position = flash.global_position
	lamp.light_energy = 1.3 * exp(-65 * t) if flash.visible else 0.0
