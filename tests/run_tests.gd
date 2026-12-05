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
	await _test_raycast_zones()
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
