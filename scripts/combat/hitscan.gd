class_name Hitscan
extends RefCounted
## Instant raycast bullets shared by the player and the bot.

## Layers a bullet can hit: world, player, bot, aegis wall.
const BULLET_MASK := 1 | 2 | 4 | 8


## Rotates a forward vector by a random offset inside a cone of the given half angle.
static func spread_direction(forward: Vector3, spread_degrees: float, rng: RandomNumberGenerator) -> Vector3:
	if spread_degrees <= 0.0:
		return forward.normalized()
	var angle := deg_to_rad(spread_degrees) * sqrt(rng.randf())
	var around := rng.randf() * TAU
	var side := forward.cross(Vector3.UP)
	if side.length_squared() < 0.0001:
		side = Vector3.RIGHT
	side = side.normalized()
	var tilted := forward.normalized().rotated(side, angle)
	return tilted.rotated(forward.normalized(), around).normalized()


## Casts one bullet. Returns an empty dictionary on a miss, otherwise
## collider, point, normal, zone and the damage the weapon deals to that zone.
static func cast(space: PhysicsDirectSpaceState3D, origin: Vector3, direction: Vector3,
		stats: WeaponStats, exclude: Array[RID]) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * stats.max_range, BULLET_MASK, exclude)
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return {}
	var zone := DamageModel.zone_of(hit.collider, hit.shape)
	return {
		"collider": hit.collider,
		"point": hit.position,
		"normal": hit.normal,
		"zone": zone,
		"damage": DamageModel.damage_for(stats, zone),
	}


## Applies a cast result to whatever it hit. Walls and actors both expose apply_damage.
static func deliver(result: Dictionary) -> void:
	if result.is_empty():
		return
	var target: Object = result.collider
	if target and target.has_method("apply_damage"):
		target.apply_damage(result.damage, result.zone)
