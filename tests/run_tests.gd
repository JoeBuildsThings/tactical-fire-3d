extends SceneTree
# Headless test runner. Run with: godot --headless --script res://tests/run_tests.gd
# Exits with code 1 when any check fails, so CI fails with it.

var _failures := 0
var _passes := 0


func _initialize() -> void:
	_check("engine major version is 4", Engine.get_version_info().major == 4)
	_finish()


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
