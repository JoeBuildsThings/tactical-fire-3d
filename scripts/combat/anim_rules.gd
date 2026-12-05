class_name AnimRules
extends RefCounted
## Picks which full body clip a character should play. Plain script so the tests can check it.
## Clip names match the CC0 mannequin in models/characters/ual_mannequin.glb.

const IDLE := "Idle"
const AIM_IDLE := "Pistol_Idle"
const WALK := "Walk"
const JOG := "Jog_Fwd"
const SPRINT := "Sprint"
const CROUCH_IDLE := "Crouch_Idle"
const CROUCH_MOVE := "Crouch_Fwd"
const AIR := "Jump"
const DEATH := "Death01"
const HIT := "Hit_Chest"
const RELOAD := "Pistol_Reload"

## Below this ground speed, in metres per second, the character counts as standing.
const STILL_SPEED := 0.3
## At or above this speed the jog clip replaces the walk clip.
const JOG_SPEED := 3.5


static func pick(speed: float, on_floor: bool, crouching: bool, aiming: bool, sprinting: bool, dead: bool) -> String:
	if dead:
		return DEATH
	if not on_floor:
		return AIR
	if crouching:
		return CROUCH_MOVE if speed > STILL_SPEED else CROUCH_IDLE
	if speed <= STILL_SPEED:
		return AIM_IDLE if aiming else IDLE
	if sprinting:
		return SPRINT
	return JOG if speed >= JOG_SPEED else WALK
