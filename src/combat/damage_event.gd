class_name DamageEvent
extends RefCounted

var zone: StringName
var shape_index: int
var point: Vector3
var velocity: Vector3
var amount: float
var shattered: bool
var lethal: bool
var force: float


func _init(ammo: AmmoDefinition, region: StringName, index: int, contact: Vector3, motion: Vector3):
	zone = region
	shape_index = index
	point = contact
	velocity = motion
	var speed = motion.length()
	amount = ammo.damage(speed, zone)
	shattered = zone != &"torso" and speed > ammo.shatter_speed
	force = clampf(speed / ammo.muzzle_speed, 0.35, 1)


func apply(target: Health, training: bool):
	if training or (shattered and zone != &"arms"):
		amount = target.current
	amount = minf(amount, target.current)
	target.damage(amount)
	lethal = target.current <= 0
