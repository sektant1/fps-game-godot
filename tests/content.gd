extends SceneTree

const RIFLE = preload("res://data/weapons/k6.tres")


func _initialize():
	var ids = {}
	for folder in ["weapons", "ammunition", "profiles"]:
		var path = "res://data/" + folder
		var count = 0
		for file in DirAccess.get_files_at(path):
			if not file.ends_with(".tres"):
				continue
			var definition = load(path.path_join(file))
			assert(definition != null and definition.valid(), file)
			if folder == "weapons":
				assert(definition is WeaponDefinition)
				var view = definition.view_scene.instantiate()
				assert(
					(
						view is Node3D
						and view.has_method("build")
						and view.has_method("animate_weapon")
					)
				)
				view.free()
			elif folder == "ammunition":
				assert(definition is AmmoDefinition)
			else:
				assert(definition is EncounterProfile or definition is MovementProfile)
			if "id" in definition:
				var key = folder + "/" + definition.id
				assert(not ids.has(key), "Duplicate content ID " + key)
				ids[key] = true
			count += 1
		assert(count > 0)
	var variant = RIFLE.duplicate_deep(Resource.DEEP_DUPLICATE_ALL)
	variant.capacity = 2
	variant.cycle_seconds = 0.4
	variant.reload_seconds = 0.8
	variant.ammunition.muzzle_speed = 640
	assert(variant.valid() and RIFLE.capacity == 6 and RIFLE.ammunition.muzzle_speed == 790)
	assert(is_equal_approx(variant.launch(Vector3.FORWARD, Vector3.UP).length(), 640))
	var first = Weapon.new(variant)
	var second = Weapon.new(variant)
	var counts = [0, 0]
	first.ejected.connect(func(): counts[0] += 1)
	first.discharged.connect(func(): counts[1] += 1)
	first.fire()
	first.fire()
	assert(first.ammo == 1 and second.ammo == 2)
	first.step(0.35, false)
	first.fire()
	first.step(0.06, false)
	assert(first.ammo == 0 and first.reload_time > 1)
	first.step(0.5, false)
	assert(first.ammo == 0 and first.bolt == 0)
	first.step(0.75, false)
	assert(first.ammo == 2 and counts == [2, 2])
	variant.ammunition.drag = 0
	assert(not variant.valid())
	var health = Health.new(100)
	health.depleted.connect(func(): counts[0] += 1)
	health.damage(130)
	health.damage(10)
	health.heal(15)
	assert(health.current == 0 and counts[0] == 3)
	print("Content IDs, resource isolation, custom rifle, action clocks and health OK")
	quit()
