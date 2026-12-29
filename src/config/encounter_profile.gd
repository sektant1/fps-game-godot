class_name EncounterProfile
extends Resource

@export var id: StringName
@export_group("Player")
@export var player_health := 100.0
@export var heal_per_kill := 6.0
@export_group("Enemies")
@export var hunter_health := 100.0
@export var shot_damage := 20.0
@export var shot_speed := 33.0
@export var reaction_seconds := 0.65
@export var min_interval := 2.1
@export var max_interval := 3.6
@export var max_hunters := 9
@export var spawn_interval := 2.1
@export_group("Training")
@export var target_count := 12
@export var distances := PackedInt32Array([50, 75, 100, 120])


func valid() -> bool:
	if (
		not String(id).is_valid_identifier()
		or distances.is_empty()
		or target_count <= 0
		or max_hunters < 1
		or max_hunters > 64
	):
		return false
	for distance in distances:
		if distance < 5 or distance > 250:
			return false
	for value in [
		player_health,
		hunter_health,
		shot_damage,
		shot_speed,
		reaction_seconds,
		min_interval,
		max_interval,
		spawn_interval
	]:
		if not is_finite(value) or value <= 0:
			return false
	return (
		is_finite(heal_per_kill)
		and heal_per_kill >= 0
		and reaction_seconds < min_interval
		and min_interval <= max_interval
	)
