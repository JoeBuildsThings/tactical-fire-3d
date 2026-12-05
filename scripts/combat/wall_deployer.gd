class_name WallDeployer
extends RefCounted
## Spawns Aegis Walls into the arena, snapped to the floor, within the WallRules limit.

const WALL_SCENE := preload("res://scenes/aegis_wall.tscn")


## Places a wall ahead of the owner. Returns the wall, or null when refused.
static func deploy(owner: Node3D, walls_root: Node3D) -> Node3D:
	var standing := walls_root.get_children().filter(func(w): return not w.is_broken)
	if not WallRules.can_deploy(standing.size()):
		return null
	var xf := WallRules.deploy_transform(owner.global_transform)
	var down := PhysicsRayQueryParameters3D.create(xf.origin + Vector3.UP * 2.0, xf.origin + Vector3.DOWN * 3.0, 1)
	var floor_hit := owner.get_world_3d().direct_space_state.intersect_ray(down)
	if not floor_hit.is_empty():
		xf.origin.y = floor_hit.position.y
	var wall: Node3D = WALL_SCENE.instantiate()
	walls_root.add_child(wall)
	wall.global_transform = xf
	return wall
