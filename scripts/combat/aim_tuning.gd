class_name AimTuning
extends RefCounted
## Every aim and look number in the game lives here. Change a value, rebuild, test on the phone.

## Camera turn per pixel of finger movement on the right side swipe area, in degrees.
const SWIPE_DEGREES_PER_PIXEL := 0.14
## Camera turn per pixel while the fire finger drags (drag to aim), in degrees.
## Slightly lower than swipe so the upward flick from torso to head is controllable.
const DRAG_DEGREES_PER_PIXEL := 0.11
## Camera pitch limits in degrees: negative looks down.
const PITCH_MIN_DEGREES := -60.0
const PITCH_MAX_DEGREES := 55.0

## Aim assist engages when an enemy torso is within this angle of the crosshair.
const ASSIST_CONE_DEGREES := 6.0
## Maximum camera turn assist may apply, in degrees per second. Never exceeded.
const ASSIST_MAX_RATE_DEGREES := 90.0
## Height of the torso aim point above the enemy origin (feet), in metres.
const ASSIST_TORSO_HEIGHT := 1.15
## Assist only works inside weapon range; this caps it further if needed, in metres.
const ASSIST_MAX_DISTANCE := 80.0
## Below this angle the crosshair counts as already on target and assist rests, in degrees.
const ASSIST_DEADZONE_DEGREES := 0.35
## Assist only runs while the fire button is held.
const ASSIST_ONLY_WHILE_FIRING := true

## Aim mode: a tighter camera that halves spread and slows movement.
const HIP_FOV := 70.0
const AIM_FOV := 48.0
const HIP_SPRING_LENGTH := 2.6
const AIM_SPRING_LENGTH := 1.6
const AIM_SPREAD_FACTOR := 0.5
## Seconds to blend fully between hip and aim camera.
const AIM_BLEND_TIME := 0.15


## Look speed scales with zoom so the crosshair moves across the scene at the same rate.
static func look_scale(aiming: bool) -> float:
	return AIM_FOV / HIP_FOV if aiming else 1.0
## Camera sideways offset over the right shoulder, in metres. Wider while aiming so the body clears the view.
const HIP_SHOULDER_OFFSET := 0.55
const AIM_SHOULDER_OFFSET := 0.9
