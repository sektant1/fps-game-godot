extends Node3D

signal selected(id: int)
signal changed

var items: Array[Weapon] = []
var slots := [0, 1, 2]
var active := 0
var dropped := {}
var nearby := -1
var player: CharacterBody3D
var trigger := false
var loose: Dictionary = {}
var packing := false
var pack_time := 0.0


func setup(primary: WeaponDefinition, owner_body: CharacterBody3D):
	player = owner_body
	for spec in [
		primary, preload("res://data/weapons/smg.tres"), preload("res://data/weapons/pistol.tres")
	]:
		var item = Weapon.new(spec)
		items.append(item)
		item.ammo_changed.connect(func(_count): changed.emit())


func equip(id: int):
	if id == active or id not in slots or (id < 0 and slots.max() >= 0):
		return
	trigger = false
	packing = false
	if active >= 0:
		items[active].buffered = false
		items[active].aim = 0.0
	active = id
	selected.emit(id)
	changed.emit()


func swap(a: int, b: int):
	var old = slots[a]
	slots[a] = slots[b]
	slots[b] = old
	changed.emit()


func cycle(direction: int):
	var start = slots.find(active)
	for i in range(1, slots.size() + 1):
		var id = slots[posmod(start + i * direction, slots.size())]
		if id >= 0:
			equip(id)
			return


func place(id: int, point: Vector3):
	var model = items[id].definition.world_model.instantiate()
	add_child(model)
	model.scale = Vector3.ONE * 0.535
	model.rotation.z = PI / 2
	model.global_position = point
	if model.has_node("Mag"):
		model.get_node("Mag").position = (
			Vector3(0, -0.2, -0.174) if id == 1 else Vector3(0, -0.207, 0.153)
		)
	else:
		model.get_node("Magazine").position = Vector3(0, -0.21, -0.12)
		model.get_node("Bolt").position.z = 0.098
		model.get_node("Trigger").position = Vector3(0, -0.125, 0.075)
		model.get_node("Strut").hide()
	dropped[id] = model


func drop(id: int):
	if id < 0 or id not in slots:
		return
	var start = player.global_position + player.global_basis * Vector3((id - 1) * 0.34, 0, -0.46)
	var query = PhysicsRayQueryParameters3D.create(
		start, start + Vector3.DOWN * 4, player.collision_mask, [player.get_rid()]
	)
	var hit = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	place(id, hit.position + Vector3.UP * 0.04)
	var index = slots.find(id)
	slots[index] = -1
	if active == id:
		var next = slots[(index + 1) % 3]
		equip(next if next >= 0 else slots.max())
	refresh()
	changed.emit()


func refresh():
	var best := 2.3
	var closest := -1
	for id in dropped:
		var distance = player.global_position.distance_to(dropped[id].global_position)
		if distance < best:
			best = distance
			closest = id
	if closest != nearby:
		nearby = closest
		changed.emit()


func pickup():
	if nearby < 0:
		return
	var id = nearby
	dropped[id].queue_free()
	dropped.erase(id)
	slots[slots.find(-1)] = id
	refresh()
	equip(id)


func step(dt: float):
	refresh()
	# A self-loading action can finish cycling while stowed. Manual reloads wait.
	for i in items.size():
		if i != active:
			items[i].stow(dt)
	if active < 0:
		return
	var item = items[active]
	if packing:
		pack_time -= dt
		if pack_time <= 0:
			_pack_round(item)
	item.step(dt, Input.is_action_pressed("aim") and not packing)
	if item.ammo == 0:
		trigger = false
	if trigger and item.full_auto and item.ammo > 0 and item.bolt <= 0 and item.reload_time <= 0:
		item.fire()


func shortcut(event: InputEvent):
	for i in slots.size():
		if event.is_action_pressed("weapon_%d" % (i + 1)):
			equip(slots[i])
	if event.is_action_pressed("next_weapon"):
		cycle(1)
	if event.is_action_pressed("previous_weapon"):
		cycle(-1)
	if event.is_action_pressed("drop_weapon"):
		drop(active)
	if event.is_action_pressed("pick_weapon"):
		pickup()


func ammo_action(event: InputEvent):
	if active < 0:
		return
	var item = items[active]
	if event.is_action_pressed("fire") or event.is_action_pressed("reload"):
		packing = false
	if event.is_action_pressed("fire_mode") and item.definition.automatic:
		trigger = false
		item.full_auto = not item.full_auto
		item.action_clicked.emit(1.34)
		changed.emit()
	if event.is_action_pressed("pack_ammo"):
		packing = not packing and can_pack(item)
		pack_time = .48
		trigger = false
		changed.emit()


func can_pack(item: Weapon):
	return (
		not item.spares.is_empty()
		and item.reload_time <= 0
		and item.bolt <= 0
		and loose.get(item.definition.ammunition.id, 0) > 0
		and item.spares.min() < item.definition.capacity
	)


func _pack_round(item: Weapon):
	if can_pack(item):
		var best = -1
		for i in item.spares.size():
			if (
				item.spares[i] < item.definition.capacity
				and (best < 0 or item.spares[i] > item.spares[best])
			):
				best = i
		item.spares[best] += 1
		loose[item.definition.ammunition.id] -= 1
		item.action_clicked.emit(1.48)
	packing = can_pack(item)
	pack_time = .38 if item.definition.bolt_action else .29
	changed.emit()
