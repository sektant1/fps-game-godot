class_name Health
extends RefCounted

signal changed(current: float, maximum: float)
signal depleted

var maximum: float
var current: float


func _init(limit: float):
	maximum = limit
	current = limit


func damage(amount: float) -> void:
	if current <= 0 or amount <= 0 or not is_finite(amount):
		return
	current = maxf(0, current - amount)
	changed.emit(current, maximum)
	if current == 0:
		depleted.emit()


func heal(amount: float) -> void:
	if current <= 0 or current >= maximum or amount <= 0 or not is_finite(amount):
		return
	current = minf(maximum, current + amount)
	changed.emit(current, maximum)
