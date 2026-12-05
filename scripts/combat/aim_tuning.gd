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
