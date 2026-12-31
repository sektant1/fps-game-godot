extends MeshInstance3D

const LIFETIME := 0.82
const LIMIT := 512
const AFTERGLOW := 0.042


class Segment:
	var start: Vector3
	var end: Vector3
	var age := 0.0
	var scoped: bool
	var tip := true


var segments: Array[Segment] = []
var smoke := ShaderMaterial.new()
var ribbons := ImmediateMesh.new()
var glow := ImmediateMesh.new()
var batch: ImmediateMesh
var tips := {}


func _ready() -> void:
	mesh = ribbons
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	smoke.shader = preload("res://src/render/shot_trails.gdshader")
	material_override = smoke
	var light := MeshInstance3D.new()
	light.mesh = glow
	light.cast_shadow = SHADOW_CASTING_SETTING_OFF
	var additive := ShaderMaterial.new()
	additive.shader = preload("res://src/render/tracer_glow.gdshader")
	additive.render_priority = 1
	light.material_override = additive
	add_child(light)


func record(start: Vector3, end: Vector3, scoped := false, source_id := 0) -> void:
	if start.distance_squared_to(end) < 0.0001:
		return
	var segment := Segment.new()
	if source_id:
		if tips.has(source_id):
			tips[source_id].tip = false
		tips[source_id] = segment
	segment.start = start
	segment.end = end
	segment.scoped = scoped
	if segments.size() >= LIMIT:
		segments.pop_front()
	segments.append(segment)


func draw_frame(camera: Camera3D, delta: float) -> void:
	if segments.is_empty():
		return
	ribbons.clear_surfaces()
	glow.clear_surfaces()
	while not segments.is_empty() and segments.front().age >= LIFETIME:
		segments.pop_front()
	if segments.is_empty():
		return
	batch = ribbons
	batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var lit := false
	for segment in segments:
		_smoke(camera, segment)
	batch.surface_end()
	batch = glow
	for segment in segments:
		if segment.tip and segment.age < AFTERGLOW:
			if not lit:
				batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
				lit = true
			_light(camera, segment)
		segment.age += delta
	for id in tips.keys():
		if tips[id].age >= AFTERGLOW:
			tips.erase(id)
	if lit:
		batch.surface_end()


func _side(camera: Camera3D, segment: Segment) -> Vector3:
	var side := (segment.end - segment.start).cross(camera.global_position - segment.start)
	return side.normalized() if side.length_squared() > 0.000001 else camera.global_basis.x


func _smoke(camera: Camera3D, segment: Segment) -> void:
	var age := segment.age / LIFETIME
	var axis := segment.end - segment.start
	var steps := clampi(ceili(axis.length() / 0.32), 1, 48)
	var width := _side(camera, segment) * (0.054 + 0.31 * age)
	batch.surface_set_uv2(Vector2(age, 0.25 if segment.scoped else 0.82))
	var a := segment.start
	for i in steps:
		var b := segment.start + axis * (float(i + 1) / steps)
		_quad(a, b, width, 0.0, 1.0)
		a = b


func _light(camera: Camera3D, segment: Segment) -> void:
	# Keep the halo visible at range without changing the scene's exposure.
	var distance := camera.global_position.distance_to(segment.end)
	var radius := clampf(distance * tan(deg_to_rad(camera.fov) * 0.5) * 0.036, 0.019, 1.5)
	var intensity := 0.55 if segment.scoped else 1.0
	batch.surface_set_uv2(Vector2(segment.age / AFTERGLOW, intensity))
	var tail := segment.end.move_toward(segment.start, 1.95)
	_quad(tail, segment.end, _side(camera, segment) * radius * 0.36, -1.0, 0.0)
	var up := camera.global_basis.y * radius
	_quad(segment.end - up, segment.end + up, camera.global_basis.x * radius, 1.0, 3.0)


func _quad(a: Vector3, b: Vector3, width: Vector3, u: float, v: float) -> void:
	_vertex(a - width, u, -1)
	_vertex(a + width, u, 1)
	_vertex(b - width, v, -1)
	_vertex(b - width, v, -1)
	_vertex(a + width, u, 1)
	_vertex(b + width, v, 1)


func _vertex(point: Vector3, u: float, v: float) -> void:
	batch.surface_set_uv(Vector2(u, v))
	batch.surface_add_vertex(point)
