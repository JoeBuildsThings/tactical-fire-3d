class_name WallRules
extends RefCounted
## Aegis Wall numbers and placement maths. Plain script so the tests can check it without a scene.

const MAX_HP := 250.0
const WIDTH := 3.2
const HEIGHT := 2.1
const THICKNESS := 0.24
## Distance in front of the player where the wall lands, in metres.
const DEPLOY_DISTANCE := 2.5
## Walls a player may have standing at once. A fourth is refused until one breaks.
const MAX_ACTIVE := 3


static func can_deploy(active_count: int) -> bool:
	return active_count < MAX_ACTIVE


## Wall transform for a player at this transform: 2.5 m ahead on the flat, facing the player.
static func deploy_transform(player: Transform3D) -> Transform3D:
	var fwd := -player.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3.FORWARD
	var pos := player.origin + fwd * DEPLOY_DISTANCE
	# Wall faces back toward the player so its broad side covers them.
	var basis := Basis.looking_at(-fwd, Vector3.UP)
	return Transform3D(basis, pos)


## Damage left after a hit, never below zero.
static func after_hit(hp: float, amount: float) -> float:
	return maxf(0.0, hp - amount)
