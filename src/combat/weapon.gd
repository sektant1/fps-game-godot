class_name Weapon
extends RefCounted

signal discharged
signal ejected
signal action_clicked(pitch: float)
signal ammo_changed(remaining: int)

const Timing = preload("res://src/combat/timing.gd")
var definition: WeaponDefinition
var ammo: int
var bolt := 0.0
var reload_time := 0.0
var fired := 0
var aim := 0.0
var buffered := false

# The rig is authored on a reference timeline. Gameplay clocks use actual seconds.
var animation_time: float:
	get:
		return Timing.CYCLE * (1.0 - bolt / definition.cycle_seconds)


func _init(data: WeaponDefinition):
	definition = data
	ammo = data.capacity


func reload() -> void:
	if ammo < definition.capacity and reload_time <= 0:
		reload_time = definition.reload_seconds + bolt


func fire() -> void:
	if bolt > 0 or reload_time > 0 or ammo == 0:
		if maxf(bolt, reload_time) < minf(0.16, definition.cycle_seconds * 0.5):
			buffered = true
		return
	buffered = false
	bolt = definition.cycle_seconds
	ammo -= 1
	fired += 1
	ammo_changed.emit(ammo)
	discharged.emit()
	if ammo == 0:
		reload()


func _cross(before: float, after: float, at: float, pitch: float):
	if before < at and after >= at:
		action_clicked.emit(pitch)


func step(dt: float, aim_pressed: bool) -> void:
	var t = animation_time
	aim = (
		aim + dt
		if aim_pressed and reload_time <= 0 and (t < 0.12 or t > Timing.CYCLE - 0.12)
		else 0.0
	)
	if bolt > 0:
		bolt = maxf(0, bolt - dt)
		var next = animation_time
		_cross(t, next, 0.253, 1.23)
		if t < Timing.EJECT_AT and next >= Timing.EJECT_AT:
			ejected.emit()
		_cross(t, next, 0.355, 0.86)
		_cross(t, next, 0.504, 0.72)
		_cross(t, next, Timing.BOLT_LOCK, 1.08)
	if reload_time > 0:
		var duration = definition.reload_seconds
		var before = 1.0 - reload_time / duration
		reload_time = maxf(0, reload_time - dt)
		var after = 1.0 - reload_time / duration
		_cross(before, after, 0.207, 1.26)
		_cross(before, after, 0.739, 0.59)
		_cross(before, after, 0.796, 1.14)
		if reload_time <= 0:
			ammo = definition.capacity
			ammo_changed.emit(ammo)
	if buffered and bolt <= 0 and reload_time <= 0:
		fire()
