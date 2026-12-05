extends CharacterBody3D
## Test target that records damage instead of dying. Used only by tests/run_tests.gd.

var taken := 0.0


func apply_damage(amount: float, _zone: String) -> void:
	taken += amount
