extends StaticBody3D

const LAYER := 4
const DURATION := 1.35
const UVS := [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN]


class Shard:
	var center: Vector3
	var corners := PackedVector3Array()
	var velocity: Vector3
	var spin: Vector3
	var delay: float


var broken := false
var half: Vector2
var surface := MeshInstance3D.new()
var pieces: Array[Shard] = []
var mesh := ImmediateMesh.new()
var age := 0.0
var sound: AudioStreamWAV


func setup(size: Vector2, sample: AudioStreamWAV):
	half = size * 0.5
	sound = sample
	collision_layer = LAYER
	collision_mask = 0
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, size.y, 0.016)
	collider.shape = shape
	add_child(collider)
	var glass := QuadMesh.new()
	glass.size = size
	surface.mesh = glass
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://art/window_glass.gdshader")
	surface.material_override = mat
	add_child(surface)
	set_physics_process(false)


func clear_pane():
	broken = true
	collision_layer = 0
	surface.hide()
	pieces.clear()
	mesh.clear_surfaces()
	set_physics_process(false)


func fracture(point: Vector3, velocity: Vector3):
	if broken:
		return
	broken = true
	collision_layer = 0
	var local := to_local(point)
	var hit := Vector2(local.x, local.y).clamp(-half, half)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(hit)
	var points := PackedVector2Array([hit])
	# Subdivide the perimeter and concentrate small fragments near the strike.
	for i in 6:
		var t := i / 3.0 - 1.0
		for sign_value in [-1, 1]:
			points.append(half * Vector2(t * sign_value, sign_value))
			points.append(half * Vector2(sign_value, -t * sign_value))
	for i in 72:
		var p := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * half
		points.append(hit.lerp(p, rng.randf_range(0.06, 0.44)) if i < 38 else p)
	var indices := Geometry2D.triangulate_delaunay(points)
	for i in range(0, indices.size(), 3):
		var shard := Shard.new()
		for j in 3:
			var p := points[indices[i + j]]
			shard.corners.append(Vector3(p.x, p.y, 0))
			shard.center += shard.corners[j] / 3.0
		var radial := shard.center - Vector3(hit.x, hit.y, 0)
		var distance := radial.length()
		var impulse := clampf(velocity.length() / 790.0, 0.25, 1.3) / (0.4 + distance)
		shard.velocity = (
			(velocity.normalized() * rng.randf_range(1.5, 4.5) + radial.normalized() * 1.8)
			* impulse
		)
		shard.delay = minf(0.16, distance * rng.randf_range(0.035, 0.075))
		shard.spin = Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * (3 + 5 * impulse)
		pieces.append(shard)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://art/glass_shard.gdshader")
	surface.material_override = mat
	surface.mesh = mesh
	_physics_process(0.0)
	set_physics_process(true)
	var player := AudioStreamPlayer3D.new()
	add_child(player)
	player.global_position = point
	player.stream = sound
	player.unit_size = 10
	player.volume_db = -7
	player.pitch_scale = rng.randf_range(0.88, 1.12)
	player.finished.connect(player.queue_free)
	var eye := get_viewport().get_camera_3d()
	var delay := point.distance_to(eye.global_position) / 343.0 if eye else 0.0
	get_tree().create_timer(delay, false).timeout.connect(player.play)


func _physics_process(dt: float):
	age += dt
	if age >= DURATION:
		clear_pane()
		return
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for shard in pieces:
		var t := maxf(0.0, age - shard.delay)
		var rotation_basis := Basis.from_euler(shard.spin * t)
		var center := shard.center + shard.velocity * t + AmmoDefinition.GRAVITY * (0.5 * t * t)
		# Fragments landing on the sill or office floor skip once.
		if center.y < -half.y and center.z > -5.5:
			var bounce := (
				(shard.velocity.y + sqrt(shard.velocity.y ** 2 + 19.62 * (shard.center.y + half.y)))
				/ 9.81
			)
			var since := t - bounce
			center.y = (
				-half.y
				+ maxf(0, since * (0.24 * (9.81 * bounce - shard.velocity.y) - 4.905 * since))
			)
			rotation_basis = rotation_basis.slerp(
				Basis(Vector3.RIGHT, PI / 2), smoothstep(0.0, 0.2, since)
			)
		mesh.surface_set_normal(rotation_basis.z)
		mesh.surface_set_uv2(Vector2(t, age))
		for j in 3:
			mesh.surface_set_uv(UVS[j])
			mesh.surface_add_vertex(center + rotation_basis * (shard.corners[j] - shard.center))
	mesh.surface_end()


static func make_sound() -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.mix_rate = 24000
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	var rng := RandomNumberGenerator.new()
	rng.seed = 47
	var samples := PackedFloat32Array()
	samples.resize(21600)
	for i in 42:
		var start := int(14500 * pow(rng.randf(), 2.0))
		var pitch := rng.randf_range(1900, 8200)
		for j in 4800:
			var t := j / 24000.0
			samples[start + j] += sin(TAU * pitch * t) * exp(-42 * t) * 0.13
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var crack := rng.randf_range(-1, 1) * exp(-i / 780.0)
		data.encode_s16(i * 2, int(31000 * clampf(crack + samples[i], -1, 1)))
	stream.data = data
	return stream
