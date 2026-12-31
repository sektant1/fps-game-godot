class_name AmmoDefinition
extends Resource

const GRAVITY = Vector3(0, -9.81, 0)

@export var id: StringName
@export var caliber: String
@export_group("Flight")
@export_range(1, 2500) var muzzle_speed := 790.0
@export_range(0.000001, 0.01, 0.000001) var drag := 0.00072
@export_range(0.01, 5) var lifetime := 0.48
@export_group("Damage at muzzle")
@export var head := 310.0
@export var torso := 132.0
@export var legs := 66.0
@export var arms := 53.0
@export_group("Penetration")
@export var shatter_speed := 710.0
@export var min_speed := 240.0
@export_range(0, 1) var limb_retention := 0.84
@export_range(0, 1) var body_retention := 0.68


func valid() -> bool:
	for value in [muzzle_speed, drag, lifetime, head, torso, legs, arms, shatter_speed, min_speed]:
		if not is_finite(value) or value <= 0:
			return false
	return (
		String(id).is_valid_identifier()
		and drag <= 0.01
		and min_speed < muzzle_speed
		and limb_retention >= 0
		and limb_retention <= 1
		and body_retention >= 0
		and body_retention <= 1
	)


func integrate(velocity: Vector3, dt: float, wind := Vector3.ZERO) -> Vector3:
	# Split gravity around the drag step so it acts throughout the interval.
	var half_gravity := GRAVITY * (0.5 * dt)
	var relative := velocity + half_gravity - wind
	return wind + relative / (1.0 + drag * relative.length() * dt) + half_gravity


func damage(speed: float, zone: StringName) -> float:
	var energy = pow(speed / muzzle_speed, 2)
	match zone:
		&"head":
			return head * energy
		&"torso":
			return torso * energy
		&"arms":
			return arms * energy
		&"legs":
			return legs * energy
		_:
			return 0.0
