extends SceneTree

const KEY = "standard/k6/combat"


func _initialize():
	var root_path = OS.get_environment("DEAD_AIR_TEST_DIR")
	if root_path.is_empty():
		root_path = "user://test_profiles"
	var dir = root_path.path_join("case_%d" % Time.get_ticks_usec())
	var store = ProfileStore.new(dir)
	var path = dir.path_join("records.json")
	assert(store.records.is_empty())
	assert(store.submit(KEY, 100, false))
	assert(not store.submit(KEY, 50, false))
	assert(store.submit(KEY, 200, false))
	store.sensitivity = 1.5
	store.fov = 88
	assert(store.save_settings())
	var loaded = ProfileStore.new(dir)
	assert(loaded.records[KEY] == 200 and loaded.fov == 88 and loaded.sensitivity == 1.5)
	write(path, "{")
	loaded = ProfileStore.new(dir)
	assert(loaded.records[KEY] == 100 and not loaded.notice.is_empty())
	assert(loaded.submit(KEY, 300, false))
	assert(JSON.parse_string(FileAccess.get_file_as_string(path + ".bak")).records[KEY] == 100)
	write(path, '{"version":1,"best_score":99}')
	loaded = ProfileStore.new(dir)
	assert(loaded.records[KEY] == 99)
	assert(loaded.submit("standard/k6/drift", 25000, true))
	assert(not loaded.submit("standard/k6/drift", 30000, true))
	assert(loaded.submit("standard/k6/drift", 21000, true))
	assert(JSON.parse_string(FileAccess.get_file_as_string(path)).version == 2)
	var future = '{"version":999,"opaque":"preserve"}'
	write(path, future)
	loaded = ProfileStore.new(dir)
	assert(loaded.read_only and not loaded.submit(KEY, 500, false))
	assert(FileAccess.get_file_as_string(path) == future)
	write(path, '{"version":2,"records":{"standard/k6/combat":-1}}')
	write(path + ".bak", "{}")
	loaded = ProfileStore.new(dir)
	assert(loaded.read_only and loaded.records.is_empty())
	print("Profile, settings, migration, backup and incompatible versions OK")
	quit()


func write(path: String, text: String):
	var file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
