extends SceneTree


func _initialize():
	for spec in [
		preload("res://data/weapons/k6.tres"),
		preload("res://data/weapons/smg.tres"),
		preload("res://data/weapons/pistol.tres")
	]:
		var item = Weapon.new(spec)
		item.deploy()
		var cap = spec.capacity
		assert(item.chambered and item.magazine_rounds == cap - 1)
		item.fire()
		assert(not item.chambered)
		item.reload()
		item.step(item.bolt + spec.reload_seconds * .7, false)
		assert(item.chambered and item.ammo == cap - 1)
		item.step(spec.reload_seconds * .3 + .001, false)
		assert(item.ammo == cap + 1 and item.spares == [cap - 2, cap])
		for i in cap + 1:
			item.fire()
			item.step(spec.cycle_seconds + .001, false)
		assert(item.ammo == 0 and item.reload_time == 0 and not item.chambered)
		item.fire()
		assert(item.fired == cap + 2)
		item.reload()
		assert(item.empty_reload and item.reload_duration > spec.reload_seconds)
		item.step(item.reload_duration * .8, false)
		assert(not item.chambered and item.ammo == cap)
		item.step(item.reload_duration * .21, false)
		assert(item.chambered and item.magazine_rounds == cap - 1 and item.spares == [cap - 2, 0])
		assert(item.fired + item.ammo + item.spares[0] + item.spares[1] == cap * 3)
		for i in cap:
			item.fire()
			item.step(spec.cycle_seconds, false)
		item.reload()
		item.step(4, false)
		assert(item.ammo == cap - 2 and item.chambered)
		for i in cap - 2:
			item.fire()
			item.step(spec.cycle_seconds, false)
		item.reload()
		assert(item.ammo == 0 and item.reload_time == 0 and item.fired == cap * 3)
	print("Magazine exchange, chamber, dry fire and round conservation OK")
	quit()
