class_name Player
extends CharacterBody3D
## Third person player: placeholder capsule body, separate head hit shape, over the shoulder camera.

signal health_changed(current: float, maximum: float)
signal died

const MAX_HP := 200.0
const MOVE_SPEED := 4.6
const CROUCH_SPEED_FACTOR := 0.5
const JUMP_VELOCITY := 4.8
## Crouch lowers the hit shapes and the camera by this much, in metres.
const CROUCH_DROP := 0.45

@export var weapon: WeaponStats = preload("res://data/weapon_vanguard.tres")

var hp := MAX_HP
var crouching := false
var hud: Node = null
var magazine: Magazine

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _stand_offsets := {}
var _rng := RandomNumberGenerator.new()
var _flash: MeshInstance3D

@onready var camera_pitch: Node3D = $CameraPitch
@onready var camera: Camera3D = $CameraPitch/SpringArm3D/Camera3D
@onready var body_mesh: MeshInstance3D = $BodyMesh
@onready var head_mesh: MeshInstance3D = $HeadMesh
@onready var muzzle: Marker3D = $Muzzle


func _ready() -> void:
	add_to_group("player")
	add_to_group("actor")
	magazine = Magazine.new(weapon)
	for n in [$HeadShape, $TorsoShape, $HeadMesh, $BodyMesh, $CameraPitch, $Muzzle]:
		_stand_offsets[n] = n.position.y
	_flash = _make_flash()
	muzzle.add_child(_flash)
	hud = get_tree().get_first_node_in_group("hud")
	if hud:
		hud.jump_pressed.connect(_on_jump)
		hud.crouch_pressed.connect(_on_crouch)
		health_changed.connect(hud.set_health)
	camera.current = true
	health_changed.emit(hp, MAX_HP)


func _physics_process(delta: float) -> void:
	if hud:
		var look: Vector2 = hud.take_look_delta()
		turn_camera(look.x, look.y)
		if hud.is_fire_held() or not AimTuning.ASSIST_ONLY_WHILE_FIRING:
			_apply_aim_assist(delta)

	var input: Vector2 = hud.get_move_vector() if hud else Vector2.ZERO
	var dir := transform.basis * Vector3(input.x, 0, input.y)
	dir.y = 0
	var speed := MOVE_SPEED * (CROUCH_SPEED_FACTOR if crouching else 1.0)
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if not is_on_floor():
		velocity.y -= _gravity * delta
	move_and_slide()

	magazine.tick(delta)
	if hud and hud.is_fire_held() and magazine.try_fire():
		_fire()
	if hud:
		hud.set_ammo(magazine.rounds, weapon.magazine_size, magazine.reloading)


## Turns the camera by degrees: yaw turns the whole body, pitch tilts only the camera rig.
## Positive dx turns right, positive dy looks down (screen space finger movement).
func turn_camera(dx_degrees: float, dy_degrees: float) -> void:
	rotation.y -= deg_to_rad(dx_degrees)
	var pitch := camera_pitch.rotation_degrees.x - dy_degrees
	camera_pitch.rotation_degrees.x = clampf(pitch, AimTuning.PITCH_MIN_DEGREES, AimTuning.PITCH_MAX_DEGREES)


## Where the crosshair points: the camera centre ray.
func aim_forward() -> Vector3:
	return -camera.global_transform.basis.z


func _apply_aim_assist(delta: float) -> void:
	var eye := camera.global_position
	var torsos: Array[Vector3] = []
	var space := get_world_3d().direct_space_state
	for actor in get_tree().get_nodes_in_group("enemy"):
		if not actor.is_inside_tree() or actor.get("hp") is float and actor.hp <= 0.0:
			continue
		var t := AimAssist.torso_point(actor.global_position)
		# Walls and cover block assist: no pull toward what the player cannot see.
		var los := PhysicsRayQueryParameters3D.create(eye, t, 1 | 8, [get_rid()])
		if space.intersect_ray(los).is_empty():
			torsos.append(t)
	var target: Variant = AimAssist.pick_target(eye, aim_forward(), torsos, weapon.max_range)
	if target == null:
		return
	var turn := AimAssist.step(eye, aim_forward(), target, delta)
	turn_camera(-turn.x, -turn.y)


func _fire() -> void:
	var spread := DamageModel.spread_for(weapon, crouching)
	var dir := Hitscan.spread_direction(aim_forward(), spread, _rng)
	var origin := camera.global_position
	var result := Hitscan.cast(get_world_3d().direct_space_state, origin, dir, weapon, [get_rid()])
	var end: Vector3 = result.point if not result.is_empty() else origin + dir * weapon.max_range
	WeaponFx.tracer(get_parent(), muzzle.global_position, end)
	WeaponFx.flash(_flash)
	if result.is_empty():
		return
	Hitscan.deliver(result)
	if hud and result.collider.is_in_group("actor"):
		hud.show_hit_marker(result.zone == DamageModel.ZONE_HEAD)


func _make_flash() -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.28, 0.28)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color(1.0, 0.7, 0.3, 0.9)
	quad.material = mat
	var m := MeshInstance3D.new()
	m.name = "MuzzleFlash"
	m.mesh = quad
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	return m


func _on_jump() -> void:
	if is_on_floor() and not crouching:
		velocity.y = JUMP_VELOCITY


func _on_crouch() -> void:
	crouching = not crouching
	var drop := CROUCH_DROP if crouching else 0.0
	for n in _stand_offsets:
		n.position.y = _stand_offsets[n] - drop
	body_mesh.scale.y = 0.75 if crouching else 1.0


func apply_damage(amount: float, _zone: String) -> void:
	if hp <= 0.0:
		return
	hp = maxf(0.0, hp - amount)
	health_changed.emit(hp, MAX_HP)
	if hp <= 0.0:
		died.emit()
		hp = MAX_HP
		var spawn := get_tree().get_first_node_in_group("player_spawn") as Node3D
		global_position = spawn.global_position if spawn else Vector3(0, 0, 12)
		health_changed.emit(hp, MAX_HP)
