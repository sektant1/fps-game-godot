extends "res://src/world/valley.gd"

const Resident = preload("res://src/actors/resident.gd")
const STALLS = [Vector3(-3.6, 0, 5), Vector3(3.6, 0, 5), Vector3(-8.6, 0, 5)]
const COATS = [Color("ae5e32"), Color("356277"), Color("74815e")]
var merchandise = []
var walkers = []
var merchants = []
var day_time := 0.0


func populate(market):
	for i in 3:
		var p = STALLS[i]
		var active = i < market.open_count()
		block(p + Vector3.UP * 0.47, Vector3(3.1, 0.94, 1.02), WOOD)
		box(self, p + Vector3(0, .926, 0), Vector3(3.32, .075, 1.2), WOOD)
		for k in range(-4, 5):
			box(self, p + Vector3(k * .359, .48, .515), Vector3(.018, .85, .016), CARBON)
		for h in [.09, .827]:
			box(self, p + Vector3(0, h, .531), Vector3(3.14, .084, .052), IRON)
		for side in [-1, 1]:
			for x in [.635, 1.46]:
				box(self, p + Vector3(x * side, .47, .55), Vector3(.093, .89, .056), IRON)
				for h in [.095, .818]:
					tube(self, p + Vector3(x * side, h, .584), .019, .021, Color("ae9f82"))
			box(self, p + Vector3(side * 1.46, 2.14, .35), Vector3(.078, .76, .078), WOOD).rotation.x = .72
			box(self, p + Vector3(side * 1.46, 1.72, .09), Vector3(.096, 1.72, .096), WOOD)
		for side in [-1, 1]:
			box(self, p + Vector3(side * 1.48, 1.3, -0.4), Vector3(0.09, 2.6, 0.09), IRON)
		if not active:
			for j in 5:
				box(self, p + Vector3(0, 1.11 + j * 0.24, 0), Vector3(3, 0.22, 0.12), WOOD)
			lettering(p + Vector3(0, 1.64, 0.1), "CLOSED", Color("ac9183"))
			continue
		box(self, p + Vector3(0, 2.57, -0.36), Vector3(3.46, 0.13, 2.2), COATS[i]).rotation.x = 0.09
		box(self, p + Vector3(0, 2.36, .76), Vector3(3.35, .31, .064), IRON)
		var title = market.NAMES[i].to_upper() + "    /    " + market.JOBS[i].to_upper()
		lettering(p + Vector3(0, 2.36, 0.8), title, Color("e9e3ce")).pixel_size = 0.00215
		lamp(p + Vector3(0, 2.26, 0.27), GOLD)
		merchants.append(put(self, Resident.build(COATS[i], i, false), p + Vector3(0, 0, -.84)))
		for j in range(-4, 5):
			box(self, p + Vector3(j * .37, 2.654, -.36), Vector3(.028, .024, 2.2), IRON).rotation.x = .09
		box(self, p + Vector3(1.05, 1.065, .11), Vector3(.56, .203, .26), IRON)
		for j in market.rank(i) + 1:
			box(self, p + Vector3(.88 + j * .16, 1.07, .248), Vector3(.095, .033, .02), GOLD, true)
	refresh_stock(market)
	for i in market.state.visitors:
		var color = [Color("72414c"), Color("384652"), Color("756c51")][i % 3]
		var guest = put(self, Resident.build(color, i + 1, true), Vector3.ZERO)
		guest.set_meta("gait", 0.0)
		walkers.append(guest)
	tick(0.3, Vector3(0, 1, 10.6))
	for actor in walkers:
		actor.reset_physics_interpolation()
	if market.stage() == 3:
		cable(Vector3(-8.6, 3.3, 5), Vector3(3.6, 3.3, 5), 0.33)


func refresh_stock(market):
	for item in merchandise:
		item.queue_free()
	merchandise.clear()
	for i in market.open_count():
		for j in mini(market.state.goods[i], 6):
			var pos = STALLS[i] + Vector3(-1.11 + 0.26 * (j % 3), 1.04 + floori(j / 3.0) * 0.2, 0.1)
			var item = put(self, Node3D.new(), pos + Vector3.UP * .02)
			merchandise.append(item)
			match i:
				0:
					for k in 3:
						var v = Vector3([-.054, .054, 0.0][k], [-.037, -.037, .055][k], 0)
						tube(item, v, .054, .326, Color("775642"))
						tube(item, v + Vector3(0, 0, .164), .038, .006, CARBON)
					box(item, Vector3.ZERO, Vector3(.222, .198, .036), IRON)
				1:
					box(item, Vector3.ZERO, Vector3(.22, .18, .28), CARBON)
					box(item, Vector3(0, 0, .143), Vector3(.17, .12, .009), Color("275d44"))
					for k in 4:
						box(item, Vector3(-.059 + .04 * k, 0, .15), Vector3(.015, .064, .01), GOLD)
				2:
					drum(item, Vector3.ZERO, .074, .074, .182, Color("d4d0b4"))
					drum(item, Vector3.UP * .097, .061, .061, .034, Color("992f21"))
					box(item, Vector3(0, 0, .075), Vector3(.024, .083, .006), RED)
					box(item, Vector3(0, 0, .075), Vector3(.083, .024, .006), RED)


func tick(dt, eye):
	day_time += dt
	for actor in merchants:
		Resident.pose(actor, 0, 0, day_time + actor.position.x)
		var delta = eye - actor.position
		var attention = 1.0 - smoothstep(2, 6, delta.length())
		var look = clampf(atan2(delta.x, maxf(delta.z, .2)), -1.08, 1.08) * attention
		actor.rotation.y = lerp_angle(actor.rotation.y, look * .53, 1 - exp(-4 * dt))
		actor.get_node("Coat/Head").rotation.y += actor.rotation.y * .85
	for i in walkers.size():
		var guest = walkers[i]
		var goal = STALLS[i % merchants.size()]
		var phase = day_time * 0.27 + i * 2.34 - 0.64
		var t = smoothstep(-0.86, 0.86, sin(phase))
		var lane = -0.57 if i < merchants.size() else 0.57
		var approach = Vector3(goal.x + lane, 0, goal.z + 1.33)
		var gate = Vector3(lane + 0.39 * goal.x, 0, 14.5)
		var dest = approach.lerp(gate, t)
		var travel = guest.position.distance_to(dest)
		var gait = guest.get_meta("gait") + travel * 4.6
		guest.set_meta("gait", gait)
		guest.position = dest
		var facing = gate - approach
		var yaw = atan2(facing.x, facing.z)
		guest.rotation.y = lerp_angle(
			guest.rotation.y, yaw + PI if cos(phase) < 0 or t == 0 else yaw, 1 - exp(-6 * dt)
		)
		Resident.pose(guest, gait, smoothstep(0, .42, travel / dt), day_time + i)
