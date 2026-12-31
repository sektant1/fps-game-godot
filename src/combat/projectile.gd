extends RefCounted

const Pane = preload("res://src/world/window_pane.gd")
const MAX_STEP := 1.0 / 120.0

var ammunition: AmmoDefinition
var position: Vector3
var velocity: Vector3
var trail_start: Vector3
var life := 0.0
var count := 0
var quick := false
var scoped := false
var slide := false
var air := false
var remaining := 0.0
var query: PhysicsRayQueryParameters3D


func _init(origin: Vector3, initial_velocity: Vector3, shooter: RID, data: AmmoDefinition):
	ammunition = data
	position = origin
	trail_start = origin
	velocity = initial_velocity
	query = PhysicsRayQueryParameters3D.create(origin, origin, 1 | Pane.LAYER, [shooter])


# Consume only the fraction up to the first contact. Penetration continues
# within this same physics tick, excluding every body already crossed.
func advance(space: PhysicsDirectSpaceState3D, wind := Vector3.ZERO) -> Dictionary:
	var dt := minf(remaining, MAX_STEP)
	var next_velocity = ammunition.integrate(velocity, dt, wind)
	var destination = position + (velocity + next_velocity) * 0.5 * dt
	query.from = position
	query.to = destination
	var contact = space.intersect_ray(query)
	if contact.is_empty():
		position = destination
		velocity = next_velocity
		remaining -= dt
	else:
		var fraction = clampf(
			(
				position.distance_to(contact.position)
				/ maxf(0.00001, position.distance_to(destination))
			),
			0,
			1
		)
		position = contact.position
		velocity = ammunition.integrate(velocity, dt * fraction, wind)
		remaining -= dt * fraction
	return contact


func penetrate(body: RID, zone: StringName) -> bool:
	var excluded = query.exclude
	excluded.append(body)
	query.exclude = excluded
	velocity *= ammunition.limb_retention if zone in ["legs", "arms"] else ammunition.body_retention
	return velocity.length_squared() >= ammunition.min_speed * ammunition.min_speed


func cross_window(pane: Pane, normal: Vector3) -> bool:
	var excluded = query.exclude
	excluded.append(pane.get_rid())
	query.exclude = excluded
	if pane.broken:
		return true
	pane.fracture(position, velocity)
	# Glancing hits cross more glass. Keep the deflection small and deterministic.
	var incidence := clampf(-velocity.normalized().dot(normal), 0.2, 1.0)
	var speed := velocity.length()
	var tangent := velocity.slide(normal)
	velocity = (velocity - tangent * 0.001).normalized() * speed * (1.0 - 0.017 / incidence)
	return velocity.length() >= ammunition.min_speed
