class_name Health
extends RefCounted
## Hit points for any actor. Armour joins here in M2.

signal changed(current: float, maximum: float)
signal depleted

var max_hp: float
var hp: float


func _init(maximum: float) -> void:
	max_hp = maximum
	hp = maximum


func is_dead() -> bool:
	return hp <= 0.0


## Takes damage. Returns true on the hit that empties the bar, and only that hit.
func take(amount: float) -> bool:
	if is_dead() or amount <= 0.0:
		return false
	hp = maxf(0.0, hp - amount)
	changed.emit(hp, max_hp)
	if is_dead():
		depleted.emit()
		return true
	return false


func refill() -> void:
	hp = max_hp
	changed.emit(hp, max_hp)
