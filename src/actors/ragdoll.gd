extends Node3D

var player: PhysicsBody3D


func limb(model, offset, size, mass, velocity):
	var body = RigidBody3D.new()
	add_child(body)
	body.global_position = model.to_global(offset)
	body.global_basis = model.global_basis
	body.collision_layer = 2
	body.collision_mask = 1
	body.mass = mass
	body.angular_damp = 1.4
	body.add_collision_exception_with(player)
	var col = CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	col.shape.size = size
	body.add_child(col)
	body.linear_velocity = velocity
	model.reparent(body)
	body.reset_physics_interpolation()
	return body


func joint_at(a, b, anchor, angle, knee = false):
	var joint
	if knee:
		joint = HingeJoint3D.new()
		joint.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
		joint.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, -0.05)
		joint.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, 1.95)
	else:
		joint = ConeTwistJoint3D.new()
		joint.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, angle)
		joint.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, angle * 0.55)
	add_child(joint)
	joint.global_position = anchor
	joint.global_basis = (
		a.global_basis * Basis(Vector3.UP, PI / 2)
		if knee
		else a.global_basis * Basis(Vector3.BACK, PI / 2)
	)
	joint.node_a = joint.get_path_to(a)
	joint.node_b = joint.get_path_to(b)


func setup(
	model: Dictionary,
	motion: Vector3,
	point: Vector3,
	direction: Vector3,
	force: float,
	actor: PhysicsBody3D,
	lifetime: float
):
	player = actor
	add_to_group("ragdolls")
	var velocity = motion * 0.68 + direction * force * 0.42
	var torso = model.torso
	var chest = limb(torso, Vector3.ZERO, Vector3(0.74, 1.16, 0.56), 37, velocity)
	var skull = model.head
	if skull.visible:
		var neck = skull.to_global(Vector3.DOWN * 0.24)
		var head = limb(skull, Vector3.ZERO, Vector3(0.54, 0.63, 0.53), 5, velocity)
		joint_at(chest, head, neck, 0.56)
	for i in 2:
		var arm = model.arms[i]
		if arm.visible:
			var shoulder = arm.global_position
			var sleeve_body = limb(
				arm, Vector3(0, -0.17, -0.33), Vector3(0.23, 0.27, 0.72), 5, velocity
			)
			joint_at(chest, sleeve_body, shoulder, 1.55)
		var leg = model.thighs[i]
		var hip = leg.global_position
		var thigh = limb(leg, Vector3.DOWN * 0.2, Vector3(0.26, 0.4, 0.26), 8, velocity)
		joint_at(chest, thigh, hip, 1.04)
		var shin = model.shins[i]
		if shin.visible:
			var knee = shin.global_position
			var calf = limb(shin, Vector3.DOWN * 0.27, Vector3(0.24, 0.54, 0.28), 5, velocity)
			joint_at(thigh, calf, knee, 0, true)
	chest.apply_impulse(direction * force * 19, point - chest.global_position)
	chest.angular_velocity = Vector3.UP.cross(direction) * force * 2.1
	get_tree().create_timer(lifetime, false).timeout.connect(queue_free)
