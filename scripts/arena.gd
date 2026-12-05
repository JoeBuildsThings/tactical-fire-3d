extends Node3D
## Foundry Courtyard corner: owns the level, the deployed walls container and the kill count.
##
## Lighting is real time only. The LightmapGI node in this scene is unbaked and disabled on purpose:
## CI runners have no GPU, so baking happens later on a machine that can do it. Until then the
## look comes from one short range directional shadow, sky ambient light, ACES tonemapping, mild
## fog and the ambient occlusion maps inside each CC0 texture set.

signal kills_changed(kills: int)

var kills := 0

@onready var walls_root: Node3D = $DeployedWalls


func _ready() -> void:
	GameSettings.current().apply(get_viewport())
	for bot in get_tree().get_nodes_in_group("enemy"):
		bot.killed.connect(register_kill)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud:
		kills_changed.connect(hud.set_kills)


func register_kill() -> void:
	kills += 1
	kills_changed.emit(kills)


func cover_points() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for marker in $CoverPoints.get_children():
		points.append((marker as Node3D).global_position)
	return points
