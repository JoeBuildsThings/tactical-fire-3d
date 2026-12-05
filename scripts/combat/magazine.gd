class_name Magazine
extends RefCounted
## Rounds, fire rate gate and reload timer for one weapon.

## Float slack so 6 frames of 1/60 s count as a full 0.1 s interval.
const TIMING_EPSILON := 0.0005

var stats: WeaponStats
var rounds := 0
var reloading := false
var _reload_left := 0.0
var _cooldown := 0.0


func _init(weapon_stats: WeaponStats) -> void:
	stats = weapon_stats
	rounds = stats.magazine_size


## Advances timers. Call once per physics frame.
func tick(delta: float) -> void:
	# Leftover time carries into the next shot so the rate holds at any frame rate,
	# but never banks more than one frame of credit after the trigger is released.
	_cooldown = maxf(-delta, _cooldown - delta)
	if reloading:
		_reload_left -= delta
		if _reload_left <= 0.0:
			reloading = false
			rounds = stats.magazine_size


## Spends one round if the gun can fire now. Starts a reload when the magazine runs dry.
func try_fire() -> bool:
	if reloading or _cooldown > TIMING_EPSILON or rounds <= 0:
		if rounds <= 0:
			start_reload()
		return false
	rounds -= 1
	_cooldown += stats.fire_interval
	if rounds == 0:
		start_reload()
	return true


func start_reload() -> void:
	if reloading or rounds == stats.magazine_size:
		return
	reloading = true
	_reload_left = stats.reload_time
