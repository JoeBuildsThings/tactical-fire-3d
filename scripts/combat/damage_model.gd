class_name DamageModel
extends RefCounted
## Pure damage rules. No nodes, so the tests can call them directly.

const ZONE_HEAD := "head"
const ZONE_BODY := "body"
const ZONE_LIMB := "limb"
## Crouching tightens the spread cone by this fraction.
const CROUCH_SPREAD_REDUCTION := 0.3


static func multiplier(stats: WeaponStats, zone: String) -> float:
	match zone:
		ZONE_HEAD:
			return stats.head_multiplier
		ZONE_LIMB:
			return stats.limb_multiplier
		_:
			return stats.body_multiplier


static func damage_for(stats: WeaponStats, zone: String) -> float:
	return stats.damage * multiplier(stats, zone)


static func spread_for(stats: WeaponStats, crouching: bool, aiming := false) -> float:
	var s := stats.spread_degrees * ((1.0 - CROUCH_SPREAD_REDUCTION) if crouching else 1.0)
	return s * (AimTuning.AIM_SPREAD_FACTOR if aiming else 1.0)


## Reads the hit zone tagged on the collision shape a ray struck. Untagged shapes count as body.
static func zone_of(collider: Object, shape_index: int) -> String:
	if collider is CollisionObject3D:
		var owner_id: int = collider.shape_find_owner(shape_index)
		var shape_node: Object = collider.shape_owner_get_owner(owner_id)
		if shape_node and shape_node.has_meta("hit_zone"):
			return shape_node.get_meta("hit_zone")
	return ZONE_BODY
