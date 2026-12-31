extends "res://src/world/district.gd"

const Air = preload("res://src/render/atmosphere.gd")
const Brazier = preload("res://src/world/brazier.gd")
const Type = preload("res://src/ui/type.gd")
const SPRUCE = preload("res://art/pinefall/spruce.glb")
const WOOD = Color("604739")
const IRON = Color("303638")
const PINE = Color("213f38")
var timber_finishes: Dictionary = {}
var raid := false
var cabins := []
var exit := Vector3.ZERO
var caches := []
var guards := []


func shape(parent, mesh, pos, color, lit = false):
	var part = super.shape(parent, mesh, pos, color, lit)
	if not lit and color in [WOOD, Color("654635"), Color("3e5155"), Color("594f40")]:
		if not timber_finishes.has(color):
			var surface = material("pinefall/timber")
			surface.set_shader_parameter("timber", preload("res://art/highrise/desk_diff.jpg"))
			surface.set_shader_parameter("grain", preload("res://art/highrise/desk_nor_gl.jpg"))
			surface.set_shader_parameter("stain", color.lightened(.31))
			timber_finishes[color] = surface
		part.material_override = timber_finishes[color]
	return part


func block(pos, size, color):
	var body = super.block(pos, size, color)
	body.set_meta("surface", "wood" if timber_finishes.has(color) else "steel")
	return body


func lettering(at, words, tint = GOLD):
	var sign = put(self, Label3D.new(), at)
	sign.text = words
	sign.font = Type.TITLE
	sign.font_size = 96
	sign.pixel_size = 0.0034
	sign.modulate = tint
	sign.outline_size = 0
	return sign


func lamp(at, tint):
	box(self, at, Vector3(0.52, 0.085, 0.14), tint, true)
	var bulb = put(self, OmniLight3D.new(), at + Vector3(0, -0.22, 0.22))
	bulb.light_color = tint
	bulb.light_energy = 2.2
	bulb.omni_range = 5.4


func cabin(at, title):
	cabins.append(at)
	var siding = [Color("654635"), Color("3e5155"), Color("594f40")].pick_random()
	block(at + Vector3(0, 1.6, -2.8), Vector3(6.4, 3.2, 0.22), siding)
	block(at + Vector3(0, 2.9, 2.8), Vector3(6.4, 0.6, 0.21), WOOD)
	block(at + Vector3(0, 3.24, 0), Vector3(6.4, 0.16, 5.8), IRON)
	for side in [-1, 1]:
		block(at + Vector3(3.1 * side, 1.6, 0), Vector3(0.2, 3.2, 5.6), siding)
		block(at + Vector3(2 * side, 1.32, 2.8), Vector3(2.4, 2.64, 0.2), siding)
		for x in [0.85, 3.08]:
			box(self, at + Vector3(x * side, 1.6, 2.94), Vector3(0.135, 3.2, 0.16), IRON)
		var window = at + Vector3(side * 1.98, 1.63, 2.934)
		box(self, window, Vector3(1.54, 1.04, 0.07), IRON)
		for j in [-1, 1]:
			for k in [-1, 1]:
				box(
					self,
					window + Vector3(j * 0.36, k * 0.235, 0.04),
					Vector3(0.665, 0.41, 0.04),
					Color("f6ac60") if not raid else Color("56544c"),
					not raid
				)
		box(self, window + Vector3(0, -.571, .08), Vector3(1.81, .1, .32), WOOD)
		for dx in [-.755, .755]:
			box(self, window + Vector3(dx, 0, .066), Vector3(.075, 1.07, .11), WOOD)
		for i in 11:
			box(
				self, at + Vector3(side * 2, 0.18 + i * 0.27, 2.91), Vector3(2.35, 0.02, 0.04), IRON
			)
		var roof = box(self, at + Vector3(1.81 * side, 3.83, 0), Vector3(3.98, 0.18, 6.8), IRON)
		roof.rotation.z = -side * 0.38
		for k in 15:
			var seam = box(
				self,
				roof.position + Vector3(0, .105, k * .47 - 3.29),
				Vector3(4, .065, .043),
				CARBON
			)
			seam.rotation.z = roof.rotation.z
		box(self, at + Vector3(side * 3.6, 3.03, 0), Vector3(.18, .17, 6.93), CARBON)
		box(self, at + Vector3(side * 3.24, 1.46, 2.75), Vector3(.115, 2.93, .115), CARBON)
		for i in 9:
			box(
				self,
				at + Vector3(side * (1.73 - i * 0.18), 3.24 + 0.15 * i, 2.85),
				Vector3(3.48 - 0.36 * i, 0.16, 0.16),
				siding
			)
	box(self, at + Vector3(0, 3.13, 3.02), Vector3(4.5, 0.72, 0.16), IRON)
	lettering(at + Vector3(0, 3.14, 3.12), title, Color("fae0ac"))
	for side in [-1, 1]:
		box(self, at + Vector3(side * 1.09, 1.36, 3.07), Vector3(.1, 2.71, .18), WOOD)
		box(self, at + Vector3(side * 1.09, .15, 3.07), Vector3(.195, .3, .25), IRON)
		box(self, at + Vector3(side * 1.09, 2.38, 3.32), Vector3(.095, .78, .11), WOOD).rotation.x = .64
	box(self, at + Vector3(0, 2.72, 3.4), Vector3(2.76, .11, 1.07), IRON).rotation.x = .095
	lamp(at + Vector3(0, 2.53, 2.97), GOLD)
	lamp(at + Vector3(0, 2.83, -2.44), GOLD)
	var stack = at + Vector3(2, 5.43, -1.7)
	box(self, stack - Vector3.UP * 1.18, Vector3(.49, 2.35, .54), IRON)
	box(self, stack, Vector3(.598, .149, .649), CARBON)
	drum(self, stack + Vector3.UP * .2, .177, .177, .32, IRON)
	if not raid:
		Air.stream(self, stack + Vector3.UP * .31, Color(.56, .6, .69, .37), 3.8, 5.3, 54)


func crate(at, loot):
	block(at + Vector3.UP * .347, Vector3(1.36, .694, .92), WOOD)
	for s in [-1, 1]:
		box(self, at + Vector3(s * .639, .752, 0), Vector3(.083, .167, .92), WOOD)
		box(self, at + Vector3(0, .752, s * .42), Vector3(1.2, .167, .08), WOOD)
	box(self, at + Vector3.UP * .702, Vector3(1.197, .018, .764), Color("171916"))
	var lid = put(self, Node3D.new(), at + Vector3(0, .832, -.457))
	box(lid, Vector3(0, .04, .457), Vector3(1.36, .08, .92), WOOD)
	for s in [-1, 1]:
		box(lid, Vector3(.51 * s, .04, .457), Vector3(.11, .104, .943), IRON)
		box(lid, Vector3(.51 * s, .0, .945), Vector3(.097, .144, .023), Color("a08961"))
	for side in [-1, 1]:
		box(self, at + Vector3(0.51 * side, 0.41, 0), Vector3(0.105, 0.82, 0.96), IRON)
	for i in [-1, 1]:
		box(self, at + Vector3(0, .45, .47 * i), Vector3(.39, .096, .03), IRON)
		box(self, at + Vector3(0, .45, .49 * i), Vector3(.28, .036, .024), CARBON)
		box(self, at + Vector3(0, .76, .47 * i), Vector3(1.38, .035, .034), IRON)
	if loot:
		var marker = box(self, at + Vector3.UP * 0.93, Vector3(.65, .035, .13), GOLD, true)
		marker.set_meta("hinge", lid)
		caches.append(marker)


func open_case(marker):
	marker.hide()
	var hinge = marker.get_meta("hinge")
	var tween = hinge.create_tween()
	tween.tween_property(hinge, "rotation:x", -1.93, .43).set_trans(Tween.TRANS_CUBIC).set_ease(
		Tween.EASE_OUT
	)
	tween.tween_property(hinge, "rotation:x", -1.8, .15)
	Air.puff(self, marker.position, Vector3.UP, Color(.66, .57, .4, .21), .57, .53)


func add_rain(player: Node3D):
	var rain = super.add_rain(player)
	var cover = PackedVector2Array()
	for origin in cabins:
		cover.append(Vector2(origin.x, origin.z))
	cover.resize(12)
	var drops = material("pinefall/rain")
	drops.set_shader_parameter("shelters", cover)
	drops.set_shader_parameter("count", cabins.size())
	rain.mesh.material = drops
	return rain


func district():
	var ground = block(Vector3(0, -0.36, 0), Vector3(200, 0.72, 200), WOOD)
	ground.set_meta("surface", "soil")
	ground.get_child(1).material_override = material("valley")
	var span = 35 if raid else 18
	for side in [-1, 1]:
		block(Vector3(span * side, 2.5, 0), Vector3(0.6, 5, 2 * span), IRON)
		block(Vector3(0, 2.5, span * side), Vector3(2 * span, 5, 0.6), IRON)
	for i in 108:
		var angle = TAU * i / 108
		var p = Vector3(cos(angle), 0, sin(angle)) * (span * 1.44 + randf_range(0, 13))
		var h = randf_range(8, 22)
		var tree = put(self, SPRUCE.instantiate(), p)
		tree.rotation.y = i * 2.41
		tree.scale = Vector3(1.36, h / 12.0, 1.36)
		if i % 5 == 0:
			drum(
				self, p * 2, randf_range(2, 11), 39, randf_range(40, 79), Color("425060"), false, 9
			)
	if raid:
		_yard()
		put(self, Brazier.new(), Vector3(4.3, 0, 16))
	else:
		put(self, Brazier.new(), Vector3(-1.87, 0, 2.15))
		cabin(Vector3(-8, 0, -3), "01   /   STASH")
		cabin(Vector3(0, 0, -9), "02   /   RAIDS")
		cabin(Vector3(8, 0, -3), "03   /   RANGE")
		for side in [-1, 1]:
			cabin(Vector3(side * 12, 0, 9), "RESIDENTIAL")
			crate(Vector3(side * 4, 0, 1), false)
			crate(Vector3(side * 4.8, 0, 2.3), false)
			block(Vector3(side * 4, 2.8, -1), Vector3(0.16, 5.6, 0.16), WOOD)
		cable(Vector3(-4, 5.5, -1), Vector3(4, 5.5, -1), 1.35)


func container(p, index):
	var paint = [Color("73443c"), Color("365260"), Color("78613d")][index % 3]
	block(p + Vector3.UP * 1.26, Vector3(6.3, 2.52, 2.6), paint)
	for side in [-1, 1]:
		for j in 19:
			box(
				self,
				p + Vector3(-2.91 + j * .323, 1.27, side * 1.31),
				Vector3(.139, 2.34, .083),
				paint
			)
		for height in [.09, 2.43]:
			box(self, p + Vector3(0, height, side * 1.315), Vector3(6.37, .17, .142), IRON)
		for z in [-1.2, -.67, .67, 1.2]:
			box(self, p + Vector3(side * 3.184, 1.25, z), Vector3(.1, 2.52, .084), IRON)
		for z in [-.42, .42]:
			box(self, p + Vector3(side * 3.19, 1.26, z), Vector3(.112, .047, .4), Color("b4aa97"))
	var label = lettering(p + Vector3(-1.81, 1.85, 1.358), "PF   4%03d" % index, Color("c2bfb3"))
	label.pixel_size = .0024


func _yard():
	var sites = []
	for z in [14, -3, -21]:
		for x in [-21, -9, 9, 21]:
			sites.append(Vector3(x, 0, z))
	sites.shuffle()
	for i in sites.size():
		var p = sites[i]
		if i < 7:
			cabin(p, "DEPOT   /   %02d" % (i + 1))
			crate(p + Vector3(0, 0, -1.35), true)
		else:
			container(p, i)
			crate(p + Vector3(1, 0, 2.25), true)
	for z in [20, 6, -11, -26]:
		var side = [1, -1].pick_random()
		block(Vector3(side * 2, 0.78, z), Vector3(5, 1.56, 0.85), IRON)
		for facing in [-1, 1]:
			for k in range(-2, 3):
				var v = Vector3(side * 2 + k * .94, .78, z + facing * .43)
				box(self, v, Vector3(.91, 1.47, .036), Color("535455"))
				box(
					self,
					v + Vector3(0, .533, facing * .026),
					Vector3(.77, .064, .022),
					Color("baa166")
				)
		crate(Vector3(-side * 4, 0, z + 2), false)
		guards.append(Vector3(-side * 6, 1.25, z - 1))
	exit = Vector3([-25, 25].pick_random(), 0, -30)
	for side in [-1, 1]:
		box(self, exit + Vector3(2 * side, 1.9, 0), Vector3(0.12, 3.8, 0.12), ICE, true)
		box(self, exit + Vector3(0, 0.03, side * 2), Vector3(4, 0.06, 0.1), ICE, true)
	lamp(exit + Vector3.UP * 3.5, ICE)
	lettering(exit + Vector3.UP * 3, "EVAC", ICE).billboard = BaseMaterial3D.BILLBOARD_ENABLED
