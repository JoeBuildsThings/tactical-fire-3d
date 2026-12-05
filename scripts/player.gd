class_name Player
extends CharacterBody3D
## Player body: movement, camera and wiring. Combat lives in WeaponHolder, Health and WallDeployer.

signal died

const MAX_HP := 200.0
const JUMP_VELOCITY := 4.8
## Crouch lowers the hit shapes and the camera by this much, in metres.
const CROUCH_DROP := 0.45

@export var weapon_stats: WeaponStats = preload("res://data/weapon_vanguard.tres")

var health := Health.new(MAX_HP)
var weapon: WeaponHolder
var crouching := false
var aiming := false
var sprinting := false
var hud: Node = null
var hp: float:
	get:
		return health.hp

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _stand_offsets := {}

@onready var camera_pitch: Node3D = $CameraPitch
@onready var spring_arm: SpringArm3D = $CameraPitch/SpringArm3D
@onready var camera: Camera3D = $CameraPitch/SpringArm3D/Camera3D
@onready var rig: CharacterRig = $Model
@onready var muzzle: Marker3D = $Muzzle


func _ready() -> void:
	add_to_group("player")
	add_to_group("actor")
	weapon = WeaponHolder.new(weapon_stats, muzzle)
	health.depleted.connect(_on_depleted)
	rig.set_colors(Color(0.1, 0.24, 0.27), Color(1.0, 0.55, 0.17))
	for n in [$HeadShape, $TorsoShape, $CameraPitch, $Muzzle]:
		_stand_offsets[n] = n.position.y
	hud = get_tree().get_first_node_in_group("hud")
	if hud:
		hud.jump_pressed.connect(_on_jump)
		hud.crouch_pressed.connect(_on_crouch)
		hud.wall_pressed.connect(deploy_wall)
		hud.aim_pressed.connect(_on_aim)
		hud.reload_pressed.connect(reload)
		health.changed.connect(hud.set_health)
	camera.current = true
	# Deferred so the HUD has finished its own _ready whatever the scene order is.
	health.changed.emit.call_deferred(health.hp, health.max_hp)


func _physics_process(delta: float) -> void:
	var firing: bool = hud != null and hud.is_fire_held()
	if hud:
		var look: Vector2 = hud.take_look_delta() * AimTuning.look_scale(aiming)
		turn_camera(look.x, look.y)
		if firing or not AimTuning.ASSIST_ONLY_WHILE_FIRING:
			_apply_aim_assist(delta)
	_move(delta, firing)
	_blend_camera(delta)
	rig.update(delta, Vector2(velocity.x, velocity.z).length(), is_on_floor(), crouching,
		aiming or firing, sprinting, false)

	weapon.tick(delta)
	if firing:
		var spread := DamageModel.spread_for(weapon.stats, crouching, aiming)
		var result: Variant = weapon.try_fire(self, camera.global_position, aim_forward(), spread)
		if result is Dictionary and not result.is_empty() and hud and result.collider.is_in_group("actor"):
			hud.show_hit_marker(result.zone == DamageModel.ZONE_HEAD)
	if hud:
		hud.set_ammo(weapon.magazine.rounds, weapon.stats.magazine_size, weapon.magazine.reloading)


func _move(delta: float, firing: bool) -> void:
	var input: Vector2 = hud.get_move_vector() if hud else Vector2.ZERO
	var dir := transform.basis * Vector3(input.x, 0, input.y)
	dir.y = 0
	sprinting = MovementRules.can_sprint(input, crouching, aiming, firing)
	var speed := MovementRules.speed(input, crouching, aiming, firing)
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if not is_on_floor():
		velocity.y -= _gravity * delta
	move_and_slide()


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
	var target: Variant = AimAssist.pick_target(eye, aim_forward(), AimAssist.visible_torsos(self, eye), weapon.stats.max_range)
	if target == null:
		return
	var turn := AimAssist.step(eye, aim_forward(), target, delta)
	turn_camera(-turn.x, -turn.y)


## Eases the camera between hip and aim framing.
func _blend_camera(delta: float) -> void:
	var rate := delta / AimTuning.AIM_BLEND_TIME
	var fov := AimTuning.AIM_FOV if aiming else AimTuning.HIP_FOV
	var arm := AimTuning.AIM_SPRING_LENGTH if aiming else AimTuning.HIP_SPRING_LENGTH
	camera.fov = move_toward(camera.fov, fov, absf(AimTuning.HIP_FOV - AimTuning.AIM_FOV) * rate)
	spring_arm.spring_length = move_toward(spring_arm.spring_length, arm,
		absf(AimTuning.HIP_SPRING_LENGTH - AimTuning.AIM_SPRING_LENGTH) * rate)
	var side := AimTuning.AIM_SHOULDER_OFFSET if aiming else AimTuning.HIP_SHOULDER_OFFSET
	spring_arm.position.x = move_toward(spring_arm.position.x, side,
		absf(AimTuning.AIM_SHOULDER_OFFSET - AimTuning.HIP_SHOULDER_OFFSET) * rate)


func reload() -> void:
	if weapon.magazine.rounds < weapon.stats.magazine_size and not weapon.magazine.reloading:
		rig.play_once(AnimRules.RELOAD)
	weapon.magazine.start_reload()


func _on_aim() -> void:
	aiming = hud.is_aiming() if hud else not aiming


func deploy_wall() -> void:
	var arena := get_parent()
	if arena and "walls_root" in arena:
		WallDeployer.deploy(self, arena.walls_root)


func _on_jump() -> void:
	if is_on_floor() and not crouching:
		velocity.y = JUMP_VELOCITY


func _on_crouch() -> void:
	crouching = not crouching
	var drop := CROUCH_DROP if crouching else 0.0
	for n in _stand_offsets:
		n.position.y = _stand_offsets[n] - drop


func apply_damage(amount: float, _zone: String) -> void:
	if not health.take(amount) and not health.is_dead():
		rig.play_once(AnimRules.HIT)


func _on_depleted() -> void:
	died.emit()
	var spawn := get_tree().get_first_node_in_group("player_spawn") as Node3D
	global_position = spawn.global_position if spawn else Vector3(0, 0, 12)
	health.refill()
