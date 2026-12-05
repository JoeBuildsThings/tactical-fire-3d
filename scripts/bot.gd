class_name Bot
extends CharacterBody3D
## Training bot body: moves with the navmesh, sees with raycasts, fires the same hitscan as the player.
## Decisions come from BotBrain.

signal killed

const MAX_HP := 200.0
const WALK_SPEED := 2.6
const RUN_SPEED := 4.2
const SIGHT_RANGE := 60.0
const SIGHT_HALF_ANGLE := 70.0
const EYE_HEIGHT := 1.55
## Crouching in cover lowers the hit shapes and the eye by this much, in metres.
const CROUCH_DROP := 0.5
## A missed shot lands this far beside the player, in metres.
const MISS_OFFSET := Vector2(0.7, 1.6)

@export var weapon: WeaponStats = preload("res://data/weapon_vanguard.tres")

var hp := MAX_HP
var brain := BotBrain.new()
var magazine: Magazine

var _rng := RandomNumberGenerator.new()
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _patrol_index := 0
var _cover_target := Vector3.ZERO
var _peek_from := Vector3.ZERO
var _dead := false
var _flash: MeshInstance3D
var _crouching := false
var _stand_offsets := {}

@onready var agent: NavigationAgent3D = $NavigationAgent3D
@onready var muzzle: Marker3D = $Muzzle


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("actor")
	magazine = Magazine.new(weapon)
	_rng.randomize()
	_flash = WeaponFx.make_flash()
	muzzle.add_child(_flash)
	for n in [$HeadShape, $TorsoShape, $HeadMesh, $BodyMesh, $Muzzle]:
		_stand_offsets[n] = n.position.y


func _physics_process(delta: float) -> void:
	if _dead:
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var sees := player != null and _can_see(player)
	var at_cover := global_position.distance_to(_cover_target) < 0.8
	var state := brain.update(delta, sees, at_cover)
	magazine.tick(delta)
	_set_crouch(brain.wants_crouch() and at_cover)

	match state:
		BotBrain.State.PATROL:
			_move_to(_patrol_point(), WALK_SPEED, delta)
		BotBrain.State.ENGAGE:
			_peek_from = global_position
			_stop(delta)
			_face(player.global_position)
			if brain.can_fire() and magazine.try_fire():
				brain.on_shot()
				_fire_at(player)
		BotBrain.State.TAKE_COVER:
			if brain.time_in_state <= delta * 1.5:
				_cover_target = _pick_cover(player)
			_move_to(_cover_target, RUN_SPEED, delta)
		BotBrain.State.PEEK:
			if magazine.rounds < weapon.magazine_size:
				magazine.start_reload()
			_move_to(_peek_from, WALK_SPEED, delta)


func _eye() -> Vector3:
	return global_position + Vector3(0, EYE_HEIGHT - (CROUCH_DROP if _crouching else 0.0), 0)


func _set_crouch(on: bool) -> void:
	if on == _crouching:
		return
	_crouching = on
	for n in _stand_offsets:
		n.position.y = _stand_offsets[n] - (CROUCH_DROP if on else 0.0)
	$BodyMesh.scale.y = 0.7 if on else 1.0


func _can_see(player: Node3D) -> bool:
	var eye := _eye()
	var target := AimAssist.torso_point(player.global_position)
	var to_target := target - eye
	if to_target.length() > SIGHT_RANGE:
		return false
	var facing := -global_transform.basis.z
	if brain.state == BotBrain.State.PATROL and rad_to_deg(facing.angle_to(Vector3(to_target.x, 0, to_target.z))) > SIGHT_HALF_ANGLE:
		return false
	# World and Aegis Walls block sight.
	var q := PhysicsRayQueryParameters3D.create(eye, target, 1 | 8, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _fire_at(player: Node3D) -> void:
	var eye := _eye()
	var aim := AimAssist.torso_point(player.global_position)
	if not BotBrain.shot_on_target(_rng):
		var side := (aim - eye).cross(Vector3.UP).normalized()
		var off := _rng.randf_range(MISS_OFFSET.x, MISS_OFFSET.y) * (1.0 if _rng.randf() < 0.5 else -1.0)
		aim += side * off + Vector3(0, _rng.randf_range(-0.3, 0.6), 0)
	var dir := (aim - eye).normalized()
	var result := Hitscan.cast(get_world_3d().direct_space_state, eye, dir, weapon, [get_rid()])
	var end: Vector3 = result.point if not result.is_empty() else eye + dir * weapon.max_range
	WeaponFx.tracer(get_parent(), muzzle.global_position, end)
	WeaponFx.flash(_flash)
	Hitscan.deliver(result)


func _patrol_point() -> Vector3:
	var points := _cover_points()
	if points.is_empty():
		return global_position
	var p: Vector3 = points[_patrol_index % points.size()]
	if global_position.distance_to(p) < 0.8:
		_patrol_index += 1
	return p


## Nearest cover point the player cannot see from where they stand.
func _pick_cover(player: Node3D) -> Vector3:
	var best := global_position
	var best_d := INF
	var space := get_world_3d().direct_space_state
	for p in _cover_points():
		var from := player.global_position + Vector3(0, EYE_HEIGHT, 0) if player else p
		var crouched_eye := p + Vector3(0, EYE_HEIGHT - CROUCH_DROP, 0)
		var q := PhysicsRayQueryParameters3D.create(from, crouched_eye, 1 | 8)
		var hidden := player == null or not space.intersect_ray(q).is_empty()
		var d := global_position.distance_to(p)
		if hidden and d < best_d:
			best_d = d
			best = p
	return best


func _cover_points() -> Array[Vector3]:
	var arena := get_parent()
	if arena and arena.has_method("cover_points"):
		return arena.cover_points()
	return []


func _move_to(target: Vector3, speed: float, delta: float) -> void:
	agent.target_position = target
	var next := agent.get_next_path_position()
	var flat := Vector3(next.x - global_position.x, 0, next.z - global_position.z)
	if flat.length() > 0.1:
		var dir := flat.normalized()
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		_face(global_position + dir)
	else:
		velocity.x = 0
		velocity.z = 0
	_gravity_and_slide(delta)


func _stop(delta: float) -> void:
	velocity.x = 0
	velocity.z = 0
	_gravity_and_slide(delta)


func _gravity_and_slide(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	move_and_slide()


func _face(point: Vector3) -> void:
	var flat := Vector3(point.x, global_position.y, point.z)
	if flat.distance_to(global_position) > 0.05:
		look_at(flat, Vector3.UP)


func apply_damage(amount: float, _zone: String) -> void:
	if _dead:
		return
	hp = maxf(0.0, hp - amount)
	brain.on_damaged()
	if hp <= 0.0:
		_die()


func _die() -> void:
	_dead = true
	killed.emit()
	visible = false
	collision_layer = 0
	velocity = Vector3.ZERO
	get_tree().create_timer(BotBrain.RESPAWN_TIME).timeout.connect(_respawn)


func _respawn() -> void:
	var spawn := get_tree().get_first_node_in_group("bot_spawn") as Node3D
	global_position = spawn.global_position if spawn else Vector3(-8, 0, -7)
	hp = MAX_HP
	brain.reset()
	_set_crouch(false)
	magazine = Magazine.new(weapon)
	collision_layer = 4
	visible = true
	_dead = false
