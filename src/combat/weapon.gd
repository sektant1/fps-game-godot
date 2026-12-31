class_name Weapon
extends RefCounted

signal discharged
signal ejected
signal action_clicked(pitch: float)
signal ammo_changed(remaining: int)

const Timing = preload("res://src/combat/timing.gd")
var definition: WeaponDefinition
# In a raid, ammo counts the inserted magazine plus the live chamber.
# Empty spares array denotes the unlimited training rules.
var spares: Array[int] = []
var chambered := false
var full_auto := false
var climb := 0.0
var empty_reload := false
var reload_duration: float:
	get:
		return definition.reload_seconds + (.38 if empty_reload else 0.)
var magazine_rounds: int:
	get:
		return ammo - int(chambered)
var fire_mode: String:
	get:
		return "BOLT" if definition.bolt_action else ("AUTO" if full_auto else "SEMI")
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
	full_auto = data.automatic
	ammo = data.capacity


func deploy():
	spares.assign([definition.capacity, definition.capacity])
	chambered = ammo > 0


func reload() -> void:
	if reload_time > 0:
		return
	if spares.is_empty():
		if ammo >= definition.capacity:
			return
	else:
		# The bolt finishes its current cycle before the magazine is removed.
		var remaining = ammo - int(ammo > 0)
		if spares.max() <= remaining:
			return
		empty_reload = ammo == 0
	buffered = false
	reload_time = reload_duration + bolt


func _exchange():
	var index = spares.find(spares.max())
	var outgoing = magazine_rounds
	ammo = spares[index] + int(chambered)
	spares[index] = outgoing
	ammo_changed.emit(ammo)


func stow(dt: float):
	climb = move_toward(climb, 0, dt * .11)
	if definition.bolt_action or bolt <= 0:
		return
	var elapsed = minf(dt, bolt)
	bolt -= elapsed
	reload_time = maxf(0, reload_time - elapsed)
	if bolt == 0 and not spares.is_empty():
		chambered = ammo > 0
		ammo_changed.emit(ammo)


func fire() -> void:
	if not spares.is_empty() and ammo == 0 and reload_time <= 0:
		buffered = false
		action_clicked.emit(.58)
		return
	if bolt > 0 or reload_time > 0 or ammo == 0:
		if maxf(bolt, reload_time) < minf(0.16, definition.cycle_seconds * 0.5):
			buffered = true
		return
	if not spares.is_empty() and not chambered:
		return
	buffered = false
	bolt = definition.cycle_seconds
	ammo -= 1
	chambered = false
	fired += 1
	ammo_changed.emit(ammo)
	discharged.emit()
	if not spares.is_empty() and not definition.bolt_action:
		climb = minf(
			.058, climb + lerpf(definition.hip_kick, definition.aimed_kick, float(aim > 0)) * .56
		)
	if ammo == 0 and spares.is_empty():
		reload()


func _cross(before: float, after: float, at: float, pitch: float):
	if before < at and after >= at:
		action_clicked.emit(pitch)


func step(dt: float, aim_pressed: bool) -> void:
	if bolt <= 0:
		climb = move_toward(climb, 0, dt * .11)
	var t = animation_time
	aim = (
		aim + dt
		if (
			aim_pressed
			and reload_time <= 0
			and (not definition.bolt_action or t < 0.12 or t > Timing.CYCLE - 0.12)
		)
		else 0.0
	)
	if bolt > 0:
		bolt = maxf(0, bolt - dt)
		var next = animation_time
		if not spares.is_empty() and next >= Timing.BOLT_LOCK and ammo > 0 and not chambered:
			chambered = true
			ammo_changed.emit(ammo)
		if t < Timing.EJECT_AT and next >= Timing.EJECT_AT:
			ejected.emit()
		if definition.bolt_action:
			_cross(t, next, 0.253, 1.23)
			_cross(t, next, 0.355, 0.86)
			_cross(t, next, 0.504, 0.72)
			_cross(t, next, Timing.BOLT_LOCK, 1.08)
	if reload_time > 0:
		var duration = reload_duration
		var before = 1.0 - reload_time / duration
		reload_time = maxf(0, reload_time - dt)
		var after = 1.0 - reload_time / duration
		_cross(before, after, 0.207, 1.26)
		_cross(before, after, 0.739, 0.59)
		_cross(before, after, 0.796, 1.14)
		if not spares.is_empty():
			if before < .739 and after >= .739:
				_exchange()
			if empty_reload and before < .92 and after >= .92:
				chambered = ammo > 0
				action_clicked.emit(.78)
				ammo_changed.emit(ammo)
		if reload_time <= 0:
			if spares.is_empty():
				ammo = definition.capacity
			empty_reload = false
			ammo_changed.emit(ammo)
	if buffered and bolt <= 0 and reload_time <= 0:
		fire()
