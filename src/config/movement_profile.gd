class_name MovementProfile
extends Resource
@export var run_speed := 8.0
@export var aim_speed := 4.4
@export var max_carry := 13.0
@export var jump_speed := 8.0
@export var gravity := 25.0
@export var dash_speed := 19.0
@export var dash_recovery := 0.84
@export var dash_duration := 0.16
@export var slide_duration := 0.68


func valid() -> bool:
	for value in [
		run_speed,
		aim_speed,
		max_carry,
		jump_speed,
		gravity,
		dash_speed,
		dash_recovery,
		dash_duration,
		slide_duration
	]:
		if not is_finite(value) or value <= 0:
			return false
	return aim_speed <= run_speed and run_speed <= max_carry
