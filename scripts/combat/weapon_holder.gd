class_name WeaponHolder
extends RefCounted
## One equipped weapon: its stats, magazine and the visuals of firing. Used by the player and the bot.

var stats: WeaponStats
var magazine: Magazine
var _rng := RandomNumberGenerator.new()
var _flash: MeshInstance3D
var _muzzle: Node3D


func _init(weapon_stats: WeaponStats, muzzle: Node3D) -> void:
	stats = weapon_stats
	magazine = Magazine.new(stats)
	_muzzle = muzzle
	_flash = WeaponFx.make_flash()
	muzzle.add_child(_flash)
	_rng.randomize()


func tick(delta: float) -> void:
	magazine.tick(delta)


## Spends a round if possible and fires along forward with the given spread.
## Returns the hit result, or null when the gun did not fire this frame.
func try_fire(shooter: CollisionObject3D, origin: Vector3, forward: Vector3, spread_degrees: float) -> Variant:
	if not magazine.try_fire():
		return null
	var dir := Hitscan.spread_direction(forward, spread_degrees, _rng)
	var result := Hitscan.cast(shooter.get_world_3d().direct_space_state, origin, dir, stats, [shooter.get_rid()])
	var end: Vector3 = result.point if not result.is_empty() else origin + dir * stats.max_range
	WeaponFx.tracer(shooter.get_parent(), _muzzle.global_position, end)
	WeaponFx.flash(_flash)
	Hitscan.deliver(result)
	return result


func reset() -> void:
	magazine = Magazine.new(stats)
