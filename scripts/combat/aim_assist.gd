class_name AimAssist
extends RefCounted
## Rotation assist toward an enemy torso. Pure maths, tuned from AimTuning.
##
## Rules:
##   only targets whose torso sits inside the assist cone and range
##   yaw follows the torso
##   pitch only pulls up toward the torso, never down, so a drag from torso to head is never fought
##   the combined turn never exceeds ASSIST_MAX_RATE_DEGREES per second


## Torso aim point for an actor standing at origin (feet).
static func torso_point(actor_origin: Vector3) -> Vector3:
	return actor_origin + Vector3(0, AimTuning.ASSIST_TORSO_HEIGHT, 0)


## Yaw of a direction in degrees, matching Node3D.rotation.y (forward is negative Z).
static func yaw_of(dir: Vector3) -> float:
	return rad_to_deg(atan2(-dir.x, -dir.z))


static func pitch_of(dir: Vector3) -> float:
	return rad_to_deg(asin(clampf(dir.normalized().y, -1.0, 1.0)))


## Picks the torso closest to the crosshair inside the cone and range, or returns null.
static func pick_target(eye: Vector3, forward: Vector3, torsos: Array[Vector3], max_range: float) -> Variant:
	var best: Variant = null
	var best_angle := AimTuning.ASSIST_CONE_DEGREES
	var reach := minf(max_range, AimTuning.ASSIST_MAX_DISTANCE)
	for t in torsos:
		var to_t := t - eye
		if to_t.length() > reach or to_t.length() < 0.5:
			continue
		var angle := rad_to_deg(forward.angle_to(to_t))
		if angle <= best_angle:
			best_angle = angle
			best = t
	return best


## Returns the turn to apply this frame as Vector2(yaw change, pitch change) in degrees.
## Positive yaw turns left (rotation.y grows), positive pitch looks up.
static func step(eye: Vector3, forward: Vector3, torso: Vector3, delta: float) -> Vector2:
	var want := (torso - eye).normalized()
	var d_yaw := wrapf(yaw_of(want) - yaw_of(forward), -180.0, 180.0)
	var d_pitch := pitch_of(want) - pitch_of(forward)
	if d_pitch < 0.0:
		d_pitch = 0.0
	var turn := Vector2(d_yaw, d_pitch)
	if turn.length() < AimTuning.ASSIST_DEADZONE_DEGREES:
		return Vector2.ZERO
	return turn.limit_length(AimTuning.ASSIST_MAX_RATE_DEGREES * delta)


## Torso points of living enemies the eye can see. World geometry and Aegis Walls block sight.
static func visible_torsos(viewer: CollisionObject3D, eye: Vector3) -> Array[Vector3]:
	var torsos: Array[Vector3] = []
	var space := viewer.get_world_3d().direct_space_state
	for actor in viewer.get_tree().get_nodes_in_group("enemy"):
		if not actor.is_inside_tree() or actor.health.is_dead():
			continue
		var t := torso_point(actor.global_position)
		var los := PhysicsRayQueryParameters3D.create(eye, t, 1 | 8, [viewer.get_rid()])
		if space.intersect_ray(los).is_empty():
			torsos.append(t)
	return torsos
