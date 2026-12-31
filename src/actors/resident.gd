extends RefCounted

const MODEL = preload("res://art/pinefall/resident.glb")
const HATS = ["Beanie", "Hood", "Helmet"]


static func build(tint: Color, style: int, traveller: bool, armed := false):
	var root = MODEL.instantiate()
	var fabric: ShaderMaterial
	for part in root.get_children():
		part.owner = null
		for i in part.mesh.get_surface_count():
			var mat = part.mesh.surface_get_material(i)
			if mat.resource_name == "Canvas":
				if not fabric:
					fabric = ShaderMaterial.new()
					fabric.shader = preload("res://art/pinefall/fabric.gdshader")
					fabric.set_shader_parameter("dye", tint)
				part.set_surface_override_material(i, fabric)
	var coat = root.get_node("Coat")
	coat.position.y = 1.18
	var head = root.get_node("Head")
	head.reparent(coat, false)
	head.position = Vector3(0, .445, .032)
	for hat in HATS:
		var mesh = root.get_node(hat)
		if hat == HATS[style % 3]:
			mesh.reparent(head, false)
		else:
			mesh.free()
	var pack = root.get_node("Pack")
	pack.reparent(coat, false)
	pack.visible = traveller
	for name in ["Left", "Right"]:
		if not armed:
			root.get_node(name + "Guard").free()
		var side = 1 if name == "Right" else -1
		var leg = root.get_node(name)
		leg.position = Vector3(side * .102, .886, 0)
		var shin = root.get_node(name + "Shin")
		shin.reparent(leg, false)
		shin.position = Vector3(0, -.435, .022)
		var joint = Node3D.new()
		joint.name = "Ankle"
		shin.add_child(joint)
		joint.position = Vector3.DOWN * .333
		var boot = root.get_node(name + "Boot")
		boot.reparent(joint, false)
		boot.position = -joint.position
		var arm = root.get_node(name + "Arm")
		arm.reparent(coat, false)
		arm.position = Vector3(side * .235, .184, 0)
		arm.rotation.z = side * .044
	return root


# Drive the support foot backwards at ground speed, then lift it through the swing.
static func _step(leg, shin, phase, weight, height):
	var u = fposmod(phase, TAU) / TAU
	var swing = clampf((u - .5) * 2, 0, 1)
	var lift = sin(swing * PI) * weight
	var reach = .3415 * weight
	var forward = reach * (1 - 4 * u if u < .5 else 2 * smoothstep(0, 1, swing) - 1)
	var down = height - .128 - .108 * lift
	var d = clampf(Vector2(down, forward).length(), .11, .767)
	var thigh = .435
	var calf = .333
	var bend = acos(clampf((d * d - thigh * thigh - calf * calf) / (2 * thigh * calf), -1, 1))
	leg.position.y = height
	leg.rotation.x = -atan2(forward, down) - atan2(calf * sin(bend), thigh + calf * cos(bend))
	shin.position.z = 0
	shin.rotation.x = bend
	shin.get_node("Ankle").rotation.x = -leg.rotation.x - bend + .38 * lift * cos(swing * PI)


static func pose(actor, phase: float, weight: float, time: float):
	var coat = actor.get_node("Coat")
	var weight_shift = cos(phase) * weight
	var drop = (.034 + .044 * absf(cos(phase))) * weight
	coat.position = Vector3(
		.028 * sin(phase) * weight, 1.18 + .005 * sin(time * 2) - drop, .018 * weight
	)
	coat.rotation = Vector3(.063 * weight, .134 * weight_shift, .036 * sin(phase) * weight)
	var head = coat.get_node("Head")
	head.rotation.x = -.053 + .035 * cos(time * 1.45) - .04 * weight
	head.rotation.y = .115 * sin(time * .86) - coat.rotation.y * .82
	var pack = coat.get_node("Pack")
	pack.position.y = .012 * weight * sin(phase * 2 - .8)
	pack.rotation.z = -.038 * weight_shift
	for name in ["Left", "Right"]:
		var side = 1 if name == "Right" else -1
		var leg = actor.get_node(name)
		_step(
			leg, leg.get_node(name + "Shin"), phase + (PI if side < 0 else 0), weight, .886 - drop
		)
		var arm = coat.get_node(name + "Arm")
		arm.rotation.x = .38 * weight_shift * side - .11 + .035 * sin(time * 1.7 + side)
		if not pack.visible:
			var adjust = pow(maxf(0, sin(time * .67 + side)), 6)
			arm.rotation.x -= .92 * adjust
			arm.rotation.y = -side * .38 * adjust
			head.rotation.x += .16 * adjust
