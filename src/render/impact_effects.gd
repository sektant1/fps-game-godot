extends Node3D

const Flight = preload("res://src/combat/ballistics.gd")
const MAX_DROPS = 336
const MAX_CHIPS = 160
const MAX_STAINS = 240
const TINTS = [Color("7d101a"), Color("480910"), Color("ac2730"), Color("111125"), Color("492439")]


class Particle:
	var position: Vector3
	var velocity: Vector3
	var spin := Vector3.ZERO
	var rotation := Vector3.ZERO
	var size: Vector3
	var life: float
	var color: Color
	var bounces := 0
	var query: PhysicsRayQueryParameters3D


var drops: Array[Particle] = []
var chips: Array[Particle] = []
var stain_count := 0
var next_stain := 0
var spray: MultiMesh
var debris: MultiMesh
var stains: MultiMesh
var chip_query := PhysicsRayQueryParameters3D.new()
var player_rid: RID


func setup(player: CollisionObject3D):
	player_rid = player.get_rid()
	chip_query.collision_mask = 1
	chip_query.exclude = [player_rid]
	spray = batch(MAX_DROPS, 8, 3, 0.24, Color("510408"))
	debris = batch(MAX_CHIPS, 5, 2, 0.36)
	stains = batch(MAX_STAINS, 8, 3, 0.27)


func batch(
	count: int, segments: int, rings: int, roughness: float, emission := Color.BLACK
) -> MultiMesh:
	var mesh = SphereMesh.new()
	mesh.radial_segments = segments
	mesh.rings = rings
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = roughness
	mat.emission_enabled = emission != Color.BLACK
	mat.emission = emission
	mesh.material = mat
	var instances = MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_colors = true
	instances.mesh = mesh
	instances.instance_count = count
	instances.visible_instance_count = 0
	var renderer = MultiMeshInstance3D.new()
	renderer.multimesh = instances
	renderer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	renderer.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(renderer)
	return instances


func blood_spray(
	point: Vector3, direction: Vector3, force: float, head: bool, body: CollisionObject3D
):
	var query = PhysicsRayQueryParameters3D.create(point, point, 1, [body.get_rid(), player_rid])
	for i in 28 if head else 19:
		var speed = randf_range(3, 10) if i % 4 else -randf_range(1, 4)
		var scatter = Vector3(randf_range(-2, 2), randf_range(-1.8, 2.6), randf_range(-2, 2))
		var p = Particle.new()
		p.position = point
		p.velocity = (direction * speed + scatter) * force
		p.size = Vector3(1, 1, 2.4) * randf_range(0.012, 0.042)
		p.color = Color("c71621") if i % 3 else Color("790910")
		p.life = 1.25
		p.query = query
		if drops.size() == MAX_DROPS:
			drops.pop_front()
		drops.append(p)


func fragments(
	center: Vector3,
	extent: Vector3,
	motion: Vector3,
	direction: Vector3,
	force: float,
	shattered: bool
):
	for i in 38 if shattered else 14:
		var offset = (
			Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).limit_length()
		)
		var p = Particle.new()
		p.position = center + offset * extent
		p.color = TINTS[i % 5]
		var width = randf_range(0.032, 0.128) if shattered else randf_range(0.018, 0.067)
		p.size = Vector3(width, width * randf_range(0.48, 1.4), width * 0.73)
		p.velocity = (
			motion * 0.4 + force * (offset * 4 + direction * randf_range(-1.5, 6) + Vector3.UP * 2)
		)
		p.spin = offset * 16
		p.life = randf_range(1.6, 3.0)
		p.query = chip_query
		if chips.size() == MAX_CHIPS:
			chips.pop_front()
		chips.append(p)


func blood_mark(point: Vector3, normal: Vector3, velocity: Vector3, width: float):
	var tangent = velocity.slide(normal)
	if tangent.length_squared() < 0.001:
		tangent = normal.cross(Vector3.RIGHT if absf(normal.x) < 0.9 else Vector3.UP)
	var size = Vector3(width * 2, 0.005, width * (2 + minf(tangent.length(), 5)))
	var basis = Basis.looking_at(tangent.normalized(), normal).scaled_local(size)
	stains.set_instance_transform(next_stain, Transform3D(basis, point + normal * 0.003))
	stains.set_instance_color(next_stain, Color("850913").lerp(Color("44070a"), randf()))
	next_stain = (next_stain + 1) % MAX_STAINS
	stain_count = mini(stain_count + 1, MAX_STAINS)
	stains.visible_instance_count = stain_count


func step(dt: float):
	if drops.is_empty() and chips.is_empty():
		return
	var space = get_world_3d().direct_space_state
	advance(drops, spray, space, dt, true)
	advance(chips, debris, space, dt, false)


func advance(
	items: Array[Particle],
	batch_mesh: MultiMesh,
	space: PhysicsDirectSpaceState3D,
	dt: float,
	is_drop: bool
):
	# Compact surviving particles in place, keeping the visible instances contiguous.
	var live := 0
	for p in items:
		p.life -= dt
		if p.life <= 0:
			continue
		if p.bounces < 2:
			p.velocity += Flight.GRAVITY * dt
			if is_drop:
				p.velocity /= 1 + dt * 1.5
			p.query.from = p.position
			p.query.to = p.position + p.velocity * dt
			var contact = space.intersect_ray(p.query)
			if contact and contact.collider is StaticBody3D:
				if is_drop or (p.bounces == 0 and p.size.x > 0.06):
					blood_mark(
						contact.position, contact.normal, p.velocity, p.size.x if is_drop else 0.028
					)
				if is_drop:
					continue
				p.position = contact.position + contact.normal * 0.016
				p.velocity = p.velocity.bounce(contact.normal) * 0.32
				p.spin *= 0.45
				if contact.normal.y > 0.6:
					p.bounces += 1
			elif contact and is_drop:
				continue
			else:
				p.position = p.query.to
			p.rotation += p.spin * dt
		var basis = Basis.from_euler(p.rotation)
		if is_drop and absf(p.velocity.normalized().y) < 0.999:
			basis = Basis.looking_at(p.velocity.normalized())
		var scale_factor = 1.0 if is_drop else minf(1, p.life / 0.3)
		batch_mesh.set_instance_transform(
			live, Transform3D(basis.scaled_local(p.size * scale_factor), p.position)
		)
		batch_mesh.set_instance_color(live, p.color)
		items[live] = p
		live += 1
	items.resize(live)
	batch_mesh.visible_instance_count = live
