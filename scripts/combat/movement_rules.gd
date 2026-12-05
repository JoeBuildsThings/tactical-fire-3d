class_name MovementRules
extends RefCounted
## Player speeds and the sprint rule. Plain script so the tests can check it.

const WALK_SPEED := 4.6
const SPRINT_SPEED := 6.4
const CROUCH_FACTOR := 0.5
const AIM_FACTOR := 0.6
## Sprint starts when the stick is pushed this far out...
const SPRINT_STICK_LENGTH := 0.95
## ...and at least this far forward (stick up is negative y).
const SPRINT_STICK_FORWARD := 0.8


## True when the stick is pushed to the rim and pointing forward.
static func stick_wants_sprint(stick: Vector2) -> bool:
	return stick.length() >= SPRINT_STICK_LENGTH and -stick.y >= SPRINT_STICK_FORWARD


## Sprint only happens when nothing else is going on.
static func can_sprint(stick: Vector2, crouching: bool, aiming: bool, firing: bool) -> bool:
	return stick_wants_sprint(stick) and not crouching and not aiming and not firing


## Ground speed in metres per second for the current stick and stance.
static func speed(stick: Vector2, crouching: bool, aiming: bool, firing: bool) -> float:
	if can_sprint(stick, crouching, aiming, firing):
		return SPRINT_SPEED
	var s := WALK_SPEED
	if crouching:
		s *= CROUCH_FACTOR
	if aiming:
		s *= AIM_FACTOR
	return s
