class_name WeaponDefinition
extends Resource

@export var id: StringName
@export var display_name: String
@export var ammunition: AmmoDefinition
@export var view_scene: PackedScene
@export var world_model: PackedScene
@export_group("Action")
@export var automatic := false
@export var bolt_action := true
@export var report_pitch := 1.0
@export_range(1, 64) var capacity := 6
@export_range(0.1, 5) var cycle_seconds := 0.78
@export_range(0.1, 10) var reload_seconds := 1.67
@export_group("Sights")
@export_range(1, 1000) var zero_distance := 100.0
@export_range(0, 0.5) var sight_height := 0.065
@export_range(5, 60) var scoped_fov := 26.0
@export_group("Handling")
@export var hip_spread := 0.009
@export var aimed_spread := 0.00024
@export var motion_spread := 0.004
@export var air_spread := 0.012
@export var hip_kick := 0.078
@export var aimed_kick := 0.034


func valid() -> bool:
	if (
		not String(id).is_valid_identifier()
		or display_name.is_empty()
		or ammunition == null
		or not ammunition.valid()
	):
		return false
	if not view_scene or not view_scene.can_instantiate():
		return false
	for value in [hip_spread, aimed_spread, motion_spread, air_spread, hip_kick, aimed_kick]:
		if not is_finite(value) or value < 0:
			return false
	return (
		capacity >= 1
		and capacity <= 64
		and cycle_seconds >= 0.1
		and cycle_seconds <= 5
		and reload_seconds >= 0.1
		and reload_seconds <= 10
		and zero_distance >= 1
		and zero_distance <= 1000
		and sight_height >= 0
		and sight_height <= 0.5
		and scoped_fov >= 5
		and scoped_fov <= 60
	)


func launch(forward: Vector3, up: Vector3) -> Vector3:
	var drag = ammunition.drag
	var speed = ammunition.muzzle_speed
	var duration = (exp(drag * zero_distance) - 1.0) / (drag * speed)
	var elevation = (
		(sight_height - 0.5 * AmmoDefinition.GRAVITY.y * duration * duration) / zero_distance
	)
	return (forward.normalized() + up * elevation).normalized() * speed


func spread(ads: float, motion: float, airborne: bool) -> float:
	return (
		lerpf(hip_spread, aimed_spread, smoothstep(0, 1, ads))
		+ clampf(motion, 0, 1) * motion_spread
		+ (air_spread if airborne else 0.0)
	)
