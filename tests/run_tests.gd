extends SceneTree
# Headless test runner. Run with: godot --headless --script res://tests/run_tests.gd
# Exits with code 1 when any check fails, so CI fails with it.

var _failures := 0
var _passes := 0
var _vanguard: WeaponStats = load("res://data/weapon_vanguard.tres")


func _initialize() -> void:
	_check("engine major version is 4", Engine.get_version_info().major == 4)
	_test_weapon_data()
	_test_damage_zones()
	_test_magazine()
	_test_spread()
	_test_aim_assist()
	_test_bot_brain()
	_test_wall_rules()
	_test_health()
	_test_movement()
	_test_aim_mode()
	_test_settings()
	_test_anim_rules()
	await _test_raycast_zones()
	await _test_wall_absorbs_shot()
	await _test_wall_breaks()
	_finish()


func _test_weapon_data() -> void:
	var w := _vanguard
	_check("vanguard stats load from the tres",
		w.damage == 30.0 and is_equal_approx(w.fire_interval, 0.1) and w.magazine_size == 30
		and is_equal_approx(w.reload_time, 2.2) and w.spread_degrees == 2.0 and w.max_range == 80.0)


func _test_damage_zones() -> void:
	var head := DamageModel.damage_for(_vanguard, DamageModel.ZONE_HEAD)
	var body := DamageModel.damage_for(_vanguard, DamageModel.ZONE_BODY)
	var limb := DamageModel.damage_for(_vanguard, DamageModel.ZONE_LIMB)
	_check("headshot deals 60, body 30", head == 60.0 and body == 30.0)
	_check("headshot deals double body damage", head == body * 2.0)
	_check("limb shot deals 22.5", is_equal_approx(limb, 22.5))
	_check("unknown zone counts as body", DamageModel.damage_for(_vanguard, "elbow") == body)


func _test_magazine() -> void:
	var mag := Magazine.new(_vanguard)
	var shots := 0
	for i in 100:
		if mag.try_fire():
			shots += 1
		if mag.reloading:
			break
		mag.tick(_vanguard.fire_interval)
	_check("magazine fires exactly 30 rounds", shots == 30)
	_check("empty magazine starts a reload", mag.reloading and mag.rounds == 0)
	_check("cannot fire while reloading", not mag.try_fire())
	mag.tick(_vanguard.reload_time - 0.05)
	_check("reload not finished before 2.2 s", mag.reloading)
	mag.tick(0.1)
	_check("reload refills to 30", not mag.reloading and mag.rounds == 30)

	var gate := Magazine.new(_vanguard)
	gate.try_fire()
	_check("fire interval blocks a second shot in the same frame", not gate.try_fire())

	for hz in [30, 45, 60, 90]:
		var rate := Magazine.new(_vanguard)
		var fired := 0
		for i in hz:
			if rate.try_fire():
				fired += 1
			rate.tick(1.0 / hz)
		_check("10 rounds per second at %d fps" % hz, fired == 10)


func _test_spread() -> void:
	_check("crouch cuts spread by 30 percent",
		is_equal_approx(DamageModel.spread_for(_vanguard, true), 1.4)
		and DamageModel.spread_for(_vanguard, false) == 2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var worst := 0.0
	for i in 2000:
		var d := Hitscan.spread_direction(Vector3.FORWARD, 2.0, rng)
		worst = maxf(worst, rad_to_deg(d.angle_to(Vector3.FORWARD)))
	_check("spread never leaves its 2 degree cone", worst <= 2.0001 and worst > 1.5)


## Simulates the camera turning under assist, the way the player applies it.
func _aim_after(forward: Vector3, turn: Vector2) -> Vector3:
	var yaw := AimAssist.yaw_of(forward) + turn.x
	var pitch := AimAssist.pitch_of(forward) + turn.y
	return Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0)) * Vector3.FORWARD


func _test_aim_assist() -> void:
	var eye := Vector3(0, 1.55, 0)
	var enemy := Vector3(0, 0, -20)
	var torso := AimAssist.torso_point(enemy)
	var head := enemy + Vector3(0, 1.62, 0)
	var dt := 1.0 / 60.0
	var cap := AimTuning.ASSIST_MAX_RATE_DEGREES * dt

	# Start 5 degrees right of and below the torso, inside the 6 degree cone.
	var start_dir := (torso - eye).normalized()
	var fwd := _aim_after(start_dir, Vector2(-4.0, -3.0))
	_check("target 5 degrees off is inside the assist cone",
		AimAssist.pick_target(eye, fwd, [torso] as Array[Vector3], 80.0) != null)
	var worst := 0.0
	for i in 240:
		var turn := AimAssist.step(eye, fwd, torso, dt)
		worst = maxf(worst, turn.length())
		fwd = _aim_after(fwd, turn)
	_check("assist turn never exceeds 90 degrees per second", worst <= cap + 0.00001)
	_check("assist actually turns at its cap when far off", worst > cap * 0.99)
	var landed := rad_to_deg(fwd.angle_to(torso - eye))
	_check("assist settles on the torso", landed < AimTuning.ASSIST_DEADZONE_DEGREES + 0.05)
	_check("assist never settles on the head", rad_to_deg(fwd.angle_to(head - eye)) > 1.0)

	# Starting on the head: assist must not drag the aim down off the head, and never up past the torso.
	var on_head := (head - eye).normalized()
	var turn_head := AimAssist.step(eye, on_head, torso, dt)
	_check("assist never pulls down off a head aim", turn_head.y >= 0.0)
	_check("assist never lifts aim toward the head", absf(turn_head.y) < 0.00001)

	var far_off := _aim_after(start_dir, Vector2(8.0, 0.0))
	_check("target outside 6 degrees gets no assist",
		AimAssist.pick_target(eye, far_off, [torso] as Array[Vector3], 80.0) == null)
	var beyond := AimAssist.torso_point(Vector3(0, 0, -90))
	_check("target beyond 80 m gets no assist",
		AimAssist.pick_target(eye, (beyond - eye).normalized(), [beyond] as Array[Vector3], 80.0) == null)


func _test_bot_brain() -> void:
	var dt := 1.0 / 60.0
	var b := BotBrain.new()
	_check("bot starts on patrol", b.state == BotBrain.State.PATROL)
	b.update(dt, true, false)
	_check("seeing the player switches to engage", b.state == BotBrain.State.ENGAGE)
	var waited := dt
	while not b.can_fire() and waited < 2.0:
		b.update(dt, true, false)
		waited += dt
	_check("bot holds fire for the 0.4 s reaction time", waited >= 0.4 - 0.0001 and waited < 0.4 + 2.0 * dt)

	var fired := 0
	for i in 3:
		if b.can_fire():
			b.on_shot()
			fired += 1
	_check("bot pauses after a 3 round burst", fired == 3 and not b.can_fire())

	var c := BotBrain.new()
	c.update(dt, true, false)
	for i in int(BotBrain.ENGAGE_TIME / dt) + 2:
		c.update(dt, true, false)
	_check("bot takes cover after engaging", c.state == BotBrain.State.TAKE_COVER)
	for i in int(BotBrain.COVER_TIME / dt) + 2:
		c.update(dt, false, true)
	_check("bot peeks after hiding", c.state == BotBrain.State.PEEK)
	c.update(dt, true, false)
	_check("peek that finds the player engages again", c.state == BotBrain.State.ENGAGE)
	_check("bot fire is gated again after a peek", not c.can_fire())

	var d := BotBrain.new()
	d.on_damaged()
	_check("getting shot on patrol makes the bot fight back", d.state == BotBrain.State.ENGAGE)

	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var on := 0
	for i in 20000:
		if BotBrain.shot_on_target(rng):
			on += 1
	var ratio := on / 20000.0
	_check("bot puts 70 percent of shots on target (%.3f)" % ratio, absf(ratio - 0.7) < 0.015)
	_check("bot respawns after 3 s", BotBrain.RESPAWN_TIME == 3.0)


func _test_wall_rules() -> void:
	_check("aegis wall has 250 HP and measures 3.2 by 2.1 m",
		WallRules.MAX_HP == 250.0 and WallRules.WIDTH == 3.2 and WallRules.HEIGHT == 2.1)
	_check("up to 3 walls may stand", WallRules.can_deploy(0) and WallRules.can_deploy(2))
	_check("a fourth wall is refused", not WallRules.can_deploy(3))
	var player := Transform3D(Basis(Vector3.UP, deg_to_rad(30)), Vector3(4, 0, 2))
	var xf := WallRules.deploy_transform(player)
	var flat := Vector3(xf.origin.x - 4, 0, xf.origin.z - 2)
	_check("wall lands 2.5 m in front of the player", is_equal_approx(flat.length(), 2.5)
		and flat.normalized().dot(-player.basis.z) > 0.999)
	_check("wall broad side faces the player", absf(xf.basis.z.dot(-player.basis.z)) > 0.999)


func _test_health() -> void:
	var h := Health.new(200.0)
	var deaths := [0]
	h.depleted.connect(func(): deaths[0] += 1)
	_check("health starts full", h.hp == 200.0 and not h.is_dead())
	_check("non lethal hit reports no death", not h.take(150.0) and h.hp == 50.0)
	_check("lethal hit reports death once", h.take(60.0) and h.hp == 0.0 and deaths[0] == 1)
	_check("hits after death are ignored", not h.take(30.0) and deaths[0] == 1)
	h.refill()
	_check("refill restores full health", h.hp == 200.0 and not h.is_dead())


func _test_movement() -> void:
	var forward_rim := Vector2(0, -1)
	var half := Vector2(0, -0.5)
	var side_rim := Vector2(1, 0)
	_check("stick at the rim pointing forward sprints", MovementRules.stick_wants_sprint(forward_rim))
	_check("half stick does not sprint", not MovementRules.stick_wants_sprint(half))
	_check("rim sideways does not sprint", not MovementRules.stick_wants_sprint(side_rim))
	_check("sprint runs at 6.4 m/s", MovementRules.speed(forward_rim, false, false, false) == 6.4)
	_check("firing cancels sprint", MovementRules.speed(forward_rim, false, false, true) == 4.6)
	_check("crouch cancels sprint and halves walk speed", MovementRules.speed(forward_rim, true, false, false) == 2.3)
	_check("aiming cancels sprint and slows to 60 percent",
		is_equal_approx(MovementRules.speed(forward_rim, false, true, false), 2.76))


func _test_aim_mode() -> void:
	_check("aim mode halves spread", DamageModel.spread_for(_vanguard, false, true) == 1.0)
	_check("crouch and aim stack to 0.7 degrees", is_equal_approx(DamageModel.spread_for(_vanguard, true, true), 0.7))
	_check("hip fire spread unchanged", DamageModel.spread_for(_vanguard, false, false) == 2.0)
	_check("aim look speed scales with zoom",
		is_equal_approx(AimTuning.look_scale(true), AimTuning.AIM_FOV / AimTuning.HIP_FOV) and AimTuning.look_scale(false) == 1.0)


func _test_settings() -> void:
	var path := "user://test_settings.tres"
	var fresh := GameSettings.load_from("user://does_not_exist.tres")
	_check("missing settings file gives defaults", fresh.look_sensitivity == 1.0 and fresh.render_scale == 0.8)
	var s := GameSettings.new()
	s.look_sensitivity = 1.35
	s.render_scale = 0.7
	_check("settings save", s.save_to(path) == OK)
	var back := GameSettings.load_from(path)
	_check("settings load back the saved values",
		is_equal_approx(back.look_sensitivity, 1.35) and is_equal_approx(back.render_scale, 0.7))
	var wild := GameSettings.new()
	wild.look_sensitivity = 9.0
	wild.render_scale = 0.1
	# Written raw, like a corrupted or hand edited file, so only the load side clamping is tested.
	ResourceSaver.save(wild, path)
	var tamed := GameSettings.load_from(path)
	_check("out of range settings are clamped", tamed.look_sensitivity == 2.0 and tamed.render_scale == 0.6)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _test_anim_rules() -> void:
	_check("standing still plays idle", AnimRules.pick(0.0, true, false, false, false, false) == AnimRules.IDLE)
	_check("standing still while aiming holds the weapon up", AnimRules.pick(0.0, true, false, true, false, false) == AnimRules.AIM_IDLE)
	_check("slow movement walks", AnimRules.pick(2.0, true, false, false, false, false) == AnimRules.WALK)
	_check("normal speed jogs", AnimRules.pick(4.6, true, false, false, false, false) == AnimRules.JOG)
	_check("sprinting plays sprint", AnimRules.pick(6.4, true, false, false, true, false) == AnimRules.SPRINT)
	_check("crouched and still plays crouch idle", AnimRules.pick(0.0, true, true, false, false, false) == AnimRules.CROUCH_IDLE)
	_check("crouched and moving plays crouch walk", AnimRules.pick(2.3, true, true, false, false, false) == AnimRules.CROUCH_MOVE)
	_check("in the air plays the jump loop", AnimRules.pick(4.6, false, false, false, false, false) == AnimRules.AIR)
	_check("death overrides everything", AnimRules.pick(6.4, false, true, true, true, true) == AnimRules.DEATH)
	var scene: Node = load("res://models/characters/ual_mannequin.glb").instantiate()
	var ap := scene.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var missing := []
	for clip in [AnimRules.IDLE, AnimRules.AIM_IDLE, AnimRules.WALK, AnimRules.JOG, AnimRules.SPRINT,
			AnimRules.CROUCH_IDLE, AnimRules.CROUCH_MOVE, AnimRules.AIR, AnimRules.DEATH, AnimRules.HIT, AnimRules.RELOAD]:
		if ap == null or not ap.has_animation(clip):
			missing.append(clip)
	_check("every clip the rules name exists in the mannequin %s" % str(missing), missing.is_empty())
	scene.free()


## A player stands behind a wall and the shooter fires straight at their chest.
func _test_wall_absorbs_shot() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var target := _make_target(Vector3(0, 0, -12))
	target.set_script(load("res://tests/damage_dummy.gd"))
	world.add_child(target)
	var wall: AegisWall = load("res://scenes/aegis_wall.tscn").instantiate()
	world.add_child(wall)
	wall.global_transform = WallRules.deploy_transform(Transform3D(Basis.IDENTITY, Vector3(0, 0, -8.5)))
	await physics_frame
	await physics_frame
	var space := world.get_world_3d().direct_space_state
	var shot := Hitscan.cast(space, Vector3(0, 1.15, 0), Vector3.FORWARD, _vanguard, [])
	Hitscan.deliver(shot)
	_check("shot at a player behind a wall hits the wall", shot.get("collider") == wall)
	_check("the wall takes the 30 damage", wall.hp == 220.0)
	_check("the player behind the wall takes nothing", target.taken == 0.0)
	world.queue_free()
	await process_frame


func _test_wall_breaks() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var wall: AegisWall = load("res://scenes/aegis_wall.tscn").instantiate()
	world.add_child(wall)
	var broke := [false]
	wall.broken.connect(func(): broke[0] = true)
	for i in 8:
		wall.apply_damage(30.0, "body")
	_check("wall still stands at 10 HP", not wall.is_broken and wall.hp == 10.0)
	wall.apply_damage(30.0, "body")
	_check("wall breaks at 0 HP", wall.is_broken and wall.hp == 0.0 and broke[0])
	_check("a broken wall stops blocking bullets", wall.collision_layer == 0)
	world.queue_free()
	await process_frame


## Builds a target with tagged hit shapes and fires real rays at each zone.
func _test_raycast_zones() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var target := _make_target(Vector3(0, 0, -10))
	world.add_child(target)
	await physics_frame
	await physics_frame
	var space := world.get_world_3d().direct_space_state
	var origin := Vector3(0, 0, 0)
	var head := Hitscan.cast(space, origin + Vector3(0, 1.62, 0), Vector3.FORWARD, _vanguard, [])
	var body := Hitscan.cast(space, origin + Vector3(0, 1.15, 0), Vector3.FORWARD, _vanguard, [])
	var legs := Hitscan.cast(space, origin + Vector3(0, 0.4, 0), Vector3.FORWARD, _vanguard, [])
	_check("ray at head height hits the head zone for 60", head.get("zone") == "head" and head.get("damage") == 60.0)
	_check("ray at chest height hits the body zone for 30", body.get("zone") == "body" and body.get("damage") == 30.0)
	_check("ray at leg height hits the limb zone for 22.5", legs.get("zone") == "limb" and is_equal_approx(legs.get("damage", 0.0), 22.5))
	world.queue_free()
	await process_frame


func _make_target(pos: Vector3) -> CharacterBody3D:
	var scene: PackedScene = load("res://scenes/player.tscn")
	# The player scene carries the real hit shapes, but its script expects a HUD and camera.
	# Copy only the tagged shapes onto a bare body so the test checks geometry, not gameplay code.
	var source := scene.instantiate()
	var body := CharacterBody3D.new()
	body.collision_layer = 4
	body.position = pos
	for n in ["HeadShape", "TorsoShape", "LegsShape"]:
		var shape: CollisionShape3D = source.get_node(n).duplicate()
		body.add_child(shape)
	source.free()
	return body


func _check(name: String, ok: bool) -> void:
	if ok:
		_passes += 1
		print("PASS  ", name)
	else:
		_failures += 1
		printerr("FAIL  ", name)


func _finish() -> void:
	print("RESULT  passed=%d failed=%d" % [_passes, _failures])
	if _failures == 0:
		print("ALL TESTS PASSED")
	quit(1 if _failures > 0 else 0)
