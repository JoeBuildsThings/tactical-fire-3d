class_name BotBrain
extends RefCounted
## Decision making for the training bot. Pure state and timers, no nodes, so it is testable.
##
##   PATROL      walks between cover points until it sees the player
##   ENGAGE      faces the player and fires once the reaction delay has passed
##   TAKE_COVER  runs to a cover point the player cannot see
##   PEEK        steps back out of cover to find the player again

enum State { PATROL, ENGAGE, TAKE_COVER, PEEK }

const REACTION_TIME := 0.4
const ACCURACY := 0.7
const RESPAWN_TIME := 3.0
## Seconds of fire before ducking back into cover.
const ENGAGE_TIME := 2.4
## Seconds spent hiding before peeking.
const COVER_TIME := 1.3
## Seconds a peek may last without seeing the player before giving up and patrolling.
const PEEK_TIMEOUT := 2.5
## Seconds without sight of the player while engaging before taking cover.
const LOST_SIGHT_TIME := 1.0
## Rounds per burst, then a pause, so the bot does not hose the player at full auto.
const BURST_ROUNDS := 3
const BURST_PAUSE := 0.45

var state := State.PATROL
var time_in_state := 0.0
var _seen_for := 0.0
var _unseen_for := 0.0
var _burst_left := BURST_ROUNDS
var _burst_pause := 0.0


## Advances the brain one tick. at_cover means the bot has reached its chosen cover point.
func update(delta: float, sees_player: bool, at_cover: bool) -> State:
	time_in_state += delta
	_burst_pause = maxf(0.0, _burst_pause - delta)
	if sees_player:
		_seen_for += delta
		_unseen_for = 0.0
	else:
		_seen_for = 0.0
		_unseen_for += delta

	match state:
		State.PATROL:
			if sees_player:
				_enter(State.ENGAGE)
		State.ENGAGE:
			if time_in_state >= ENGAGE_TIME or _unseen_for >= LOST_SIGHT_TIME:
				_enter(State.TAKE_COVER)
		State.TAKE_COVER:
			if at_cover and time_in_state >= COVER_TIME:
				_enter(State.PEEK)
		State.PEEK:
			if sees_player:
				_enter(State.ENGAGE)
			elif time_in_state >= PEEK_TIMEOUT:
				_enter(State.PATROL)
	return state


## True once the player has been in sight for the full reaction delay while engaging,
## and the current burst is not paused.
func can_fire() -> bool:
	return state == State.ENGAGE and _seen_for >= REACTION_TIME and _burst_pause <= 0.0


## Call after each round the bot actually fires. Ends the burst after BURST_ROUNDS.
func on_shot() -> void:
	_burst_left -= 1
	if _burst_left <= 0:
		_burst_left = BURST_ROUNDS
		_burst_pause = BURST_PAUSE


## Crouched behind cover while hiding; standing up again is the peek.
func wants_crouch() -> bool:
	return state == State.TAKE_COVER


## Called when the bot is shot: it knows where the player is and fights back.
func on_damaged() -> void:
	if state == State.PATROL:
		_enter(State.ENGAGE)


func reset() -> void:
	_enter(State.PATROL)
	_seen_for = 0.0
	_unseen_for = 0.0
	_burst_left = BURST_ROUNDS
	_burst_pause = 0.0


## Decides whether this shot is aimed on target. 70 percent of shots are.
static func shot_on_target(rng: RandomNumberGenerator) -> bool:
	return rng.randf() < ACCURACY


func _enter(next: State) -> void:
	state = next
	time_in_state = 0.0
