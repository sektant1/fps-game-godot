class_name ProfileStore
extends RefCounted

const VERSION = 2
const MAX_BYTES = 65536

var records: Dictionary = {}
var sensitivity := 1.0
var fov := 84
var notice := ""
var read_only := false
var directory: String
var _recovered: Dictionary = {}


func _init(folder: String = "user://"):
	directory = ProjectSettings.globalize_path(folder)
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		read_only = true
		notice = "STORAGE UNAVAILABLE"
		return
	_load_file("records.json", _parse_records)
	_load_file("settings.cfg", _parse_settings)


func _load_file(name: String, parse: Callable):
	var path = directory.path_join(name)
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".bak"):
		return
	for suffix in ["", ".bak"]:
		var file = FileAccess.open(path + suffix, FileAccess.READ)
		if file and file.get_length() <= MAX_BYTES and parse.call(file.get_as_text()):
			if suffix != "":
				_recovered[name] = true
				notice = "RECOVERED FROM BACKUP"
			return
		if read_only:
			return
	read_only = true
	notice = "DAMAGED PROFILE / READ ONLY"


func _version_supported(value: Variant) -> bool:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(value):
		return false
	if value > VERSION:
		read_only = true
		notice = "NEWER PROFILE / READ ONLY"
		return false
	return value == 1 or value == VERSION


func _parse_records(text: String) -> bool:
	var json = JSON.new()
	if json.parse(text) != OK:
		return false
	var raw = json.data
	if not raw is Dictionary or not _version_supported(raw.get("version")):
		return false
	if raw.version == 1:
		raw = {"version": VERSION, "records": {"standard/k6/combat": raw.get("best_score")}}
	var values = raw.get("records")
	if not values is Dictionary:
		return false
	for key in values:
		var value = values[key]
		if key.get_slice_count("/") != 3 or typeof(value) not in [TYPE_INT, TYPE_FLOAT]:
			return false
		if not is_finite(value) or value < 0 or value > 1e12 or floor(value) != value:
			return false
	records = values
	return true


func _parse_settings(text: String) -> bool:
	var cfg = ConfigFile.new()
	if cfg.parse(text) != OK or not _version_supported(cfg.get_value("profile", "version", 0)):
		return false
	var scale_value = cfg.get_value("input", "sensitivity", 0)
	var angle = cfg.get_value("camera", "fov", 84)
	if typeof(scale_value) not in [TYPE_FLOAT, TYPE_INT] or typeof(angle) != TYPE_INT:
		return false
	if (
		not is_finite(scale_value)
		or scale_value < 0.1
		or scale_value > 4
		or angle < 65
		or angle > 100
	):
		return false
	sensitivity = scale_value
	fov = angle
	return true


func _write(name: String, text: String) -> bool:
	if read_only:
		return false
	var path = directory.path_join(name)
	var temp = path + ".tmp"
	notice = "SAVE FAILED"
	if not _stage(temp, text):
		return false
	# Never replace a known-good backup with the damaged primary.
	if not _recovered.has(name) and FileAccess.file_exists(path):
		if DirAccess.copy_absolute(path, path + ".bak.tmp") != OK:
			return false
		if DirAccess.rename_absolute(path + ".bak.tmp", path + ".bak") != OK:
			return false
	if DirAccess.rename_absolute(temp, path) != OK:
		return false
	_recovered.erase(name)
	notice = ""
	return true


func submit(key: String, value: int, lower_is_better: bool) -> bool:
	if read_only or value < 0 or value > 1e12 or key.get_slice_count("/") != 3:
		return false
	if records.has(key):
		if lower_is_better and value >= records[key]:
			return false
		if not lower_is_better and value <= records[key]:
			return false
	var updated = records.duplicate()
	updated[key] = value
	if not _write("records.json", JSON.stringify({"version": VERSION, "records": updated})):
		return false
	records = updated
	return true


func save_settings() -> bool:
	var cfg = ConfigFile.new()
	cfg.set_value("profile", "version", VERSION)
	cfg.set_value("input", "sensitivity", sensitivity)
	cfg.set_value("camera", "fov", fov)
	return _write("settings.cfg", cfg.encode_to_text())


func _stage(temp: String, text: String) -> bool:
	if text.to_utf8_buffer().size() > MAX_BYTES:
		return false
	var file = FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(text)
	file.flush()
	var error = file.get_error()
	file.close()
	if error != OK or FileAccess.get_file_as_string(temp) != text:
		return false
	return true


func load_run(game) -> Dictionary:
	var path = directory.path_join("run.json")
	for suffix in ["", ".bak"]:
		var file = FileAccess.open(path + suffix, FileAccess.READ)
		if not file:
			continue
		var json = JSON.new()
		if file.get_length() > MAX_BYTES or json.parse(file.get_as_text()) != OK:
			continue
		if not json.data is Dictionary:
			continue
		var data: Dictionary = json.data
		if data.has("version") and data.version != 1:
			notice = "INCOMPATIBLE SAVE"
			return {}
		if not RunSnapshot.valid(data, game):
			continue
		if suffix != "":
			_recovered["run.json"] = true
			notice = "RECOVERED RUN FROM BACKUP"
		return data
	if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak"):
		notice = "RUN UNAVAILABLE"
	return {}


func save_run(game) -> bool:
	var data = RunSnapshot.capture(game)
	if not RunSnapshot.valid(data, game):
		notice = "INVALID RUN"
		return false
	var path = directory.path_join("run.json")
	if FileAccess.file_exists(path) and load_run(game).is_empty():
		return false
	if not _write("run.json", JSON.stringify(data, "", true, true)):
		return false
	notice = "RUN SAVED"
	return true
