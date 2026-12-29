extends Node3D

const RED = Color("ff503e")
const ICE = Color("57ffe6")
const GOLD = Color("ffbf64")
const INK = Color("111125")
const VERMILION = Color("75432a")
const CARBON = Color("272b2b")

# Shared primitives are immutable. Duplicate a material before editing it.
var boxes: Dictionary = {}
var cylinders: Dictionary = {}
var finishes: Dictionary = {}
var unlit_finishes: Dictionary = {}
var sphere := SphereMesh.new()


func material(path):
	var mat = ShaderMaterial.new()
	mat.shader = load("res://art/" + path + ".gdshader")
	return mat


func drum(parent, p, top, bottom, h, c, lit = false, sides = 12):
	var key = Vector4(top, bottom, h, sides)
	var m = cylinders.get(key)
	if not m:
		m = CylinderMesh.new()
		m.radial_segments = sides
		m.top_radius = top
		m.bottom_radius = bottom
		m.height = h
		if cylinders.size() < 512:
			cylinders[key] = m
	return shape(parent, m, p, c, lit)


func oval(parent, p, size, c):
	var m = sphere
	if m.radial_segments != 12:
		m.radial_segments = 12
		m.rings = 6
	var obj = shape(parent, m, p, c)
	obj.scale = size
	return obj


func bar(parent, a, b, r, c):
	var beam = tube(parent, (a + b) / 2, r, a.distance_to(b), c)
	beam.basis = Basis.looking_at(b - a)
	return beam


func put(parent, child, pos):
	parent.add_child(child)
	child.position = pos
	return child


func shape(parent, mesh, pos, color, lit = false):
	var obj = put(parent, MeshInstance3D.new(), pos)
	obj.mesh = mesh
	var cache = unlit_finishes if lit else finishes
	var mat = cache.get(color)
	if not mat:
		mat = StandardMaterial3D.new()
		mat.albedo_color = color
		if lit:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cache[color] = mat
	obj.material_override = mat
	return obj


func box(parent, pos, size, color, lit = false):
	var mesh = boxes.get(size)
	if not mesh:
		mesh = BoxMesh.new()
		mesh.size = size
		if boxes.size() < 256:
			boxes[size] = mesh
	return shape(parent, mesh, pos, color, lit)


func solid(parent, size, pos = Vector3.ZERO):
	var col = put(parent, CollisionShape3D.new(), pos)
	col.shape = BoxShape3D.new()
	col.shape.size = size
	return col


func block(pos, size, color):
	var body = put(self, StaticBody3D.new(), pos)
	solid(body, size)
	box(body, Vector3.ZERO, size, color)
	return body


func tube(parent, pos, r, length, color, lit = false):
	var part = drum(parent, pos, r, r, length, color, lit, 16)
	part.rotation.x = PI / 2
	return part
