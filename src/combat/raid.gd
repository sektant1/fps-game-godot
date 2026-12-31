extends RefCounted

var home
var cargo := [0, 0, 0]
var med := false
var clock := 300.0
var hold := 0.0
var prompt := ""
var notice := ""
var fade := 0.0
var distance := 0.0
var bearing := ""
var hp := 100
var nearest: MeshInstance3D
var result := ""
var capacity := 4
var returned := false


func start(game, profile):
	home = profile
	capacity += 2 * home.pack
	med = home.packed_med
	game.session.operation.enabled = false
	game.session.record_prefix = "depot/solo/"
	game.player.position = Vector3(0, 1, 29)
	game.cam.rotation.x = -0.08
	var bag = game.inventory
	for i in 3:
		bag.items[i].deploy()
		if i != home.kit and i != 2:
			bag.slots[i] = -1
	bag.equip(home.kit)
	for point in game.district.guards:
		game.hunt(point)
	for cache in game.district.caches:
		cache.set_meta("good", randi_range(0, 2))
		var ammo = bag.items[[home.kit, 2].pick_random()].definition.ammunition
		cache.set_meta("ammo", ammo)
		cache.set_meta(
			"rounds", randi_range(3, 6) if ammo.id == &"rifle_standard" else randi_range(6, 12)
		)
	game._resume()


func count():
	return cargo[0] + cargo[1] + cargo[2]


func interact(game, event):
	if (
		event.is_action_pressed("medkit")
		and game.player.health.current < game.player.health.maximum
	):
		if med or cargo[2] > 0:
			if med:
				med = false
			else:
				cargo[2] -= 1
			game.player.health.heal(40)
			notice = "Wounds treated"
			fade = 2
	if event.is_action_pressed("pack_ammo") and game.inventory.active >= 0:
		notice = (
			"Packing stopped"
			if game.inventory.can_pack(game.weapon)
			else "Need loose ammo and a spare with room"
		)
		if game.inventory.packing:
			notice = "Packing spare magazine"
		fade = 1.6
	if event.is_action_pressed("interact") and nearest:
		game.player.interacting = true
	if event.is_action_pressed("interact") and nearest and count() < capacity:
		var i = nearest.get_meta("good")
		cargo[i] += 1
		var ammo = nearest.get_meta("ammo")
		var amount = nearest.get_meta("rounds")
		var bag = game.inventory
		bag.loose[ammo.id] = bag.loose.get(ammo.id, 0) + amount
		bag.changed.emit()
		notice = "+1 %s   •   +%d %s" % [home.GOODS[i], amount, ammo.caliber]
		fade = 2
		game.district.open_case(nearest)
		nearest = null


func step(game, dt):
	if not Input.is_action_pressed("interact"):
		game.player.interacting = false
	var yard = game.district
	var pos = game.player.position
	clock = maxf(0, clock - dt)
	fade = maxf(0, fade - dt)
	hp = ceili(game.player.health.current)
	var offset = yard.exit - pos
	offset.y = 0
	distance = offset.length()
	var angle = game.player.global_basis.inverse() * offset
	bearing = ["AHEAD", "RIGHT", "BEHIND", "LEFT"][posmod(
		roundi(atan2(angle.x, -angle.z) / (PI / 2)), 4
	)]
	nearest = null
	prompt = ""
	for cache in yard.caches:
		if not cache.visible or cache.global_position.distance_to(pos) > 2.1:
			continue
		if game._ray(game.cam.global_position, cache.global_position, game.player):
			continue
		nearest = cache
		prompt = (
			"[ E ]   Take " + home.GOODS[cache.get_meta("good")]
			if count() < capacity
			else "Pack full"
		)
		break
	if distance < 2 and count() > 0 and game.player.is_on_floor():
		hold += dt
		prompt = "EVAC   /   %.1f s" % maxf(0, 3 - hold)
	else:
		hold = 0
	if hp <= 0 or clock <= 0 or hold >= 3:
		finish(game, hold >= 3 and hp > 0 and clock > 0)
	game.hud.queue_redraw()


func finish(game, success):
	returned = home.kit in game.inventory.slots
	if not home.resolve(success, cargo, returned, med):
		result = "Storage unavailable   /   press E to retry"
		game.session.mode = MatchState.Mode.PAUSED
		game.get_tree().paused = true
		return
	result = "Cargo secured" if success else "Cargo lost"
	if home.kit != 2:
		result += "   /   Kit returned" if success and returned else "   /   Kit lost"
	game.session.finish(success)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
