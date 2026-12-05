extends Control
## Touch controls and on screen readouts.
##
## Each finger is tracked by its touch index and given one role when it lands:
##   joystick: lands in the left half, moves the player
##   fire: lands on the fire button, fires while held, and dragging it turns the camera (drag to aim)
##   look: lands anywhere else on the right half, turns the camera
##   jump, crouch, wall: tap buttons
## The player reads these through the public functions below, so game logic never touches raw input.

signal jump_pressed
signal crouch_pressed
signal wall_pressed

const JOYSTICK_RADIUS := 110.0

var _roles := {}  # touch index to role name
var _joy_center := Vector2.ZERO
var _joy_vector := Vector2.ZERO
var _look_delta := Vector2.ZERO
var _fire_held := false
var _marker_time := 0.0
var _marker_head := false

@onready var fire_button: Control = $FireButton
@onready var jump_button: Control = $JumpButton
@onready var crouch_button: Control = $CrouchButton
@onready var wall_button: Control = $WallButton
@onready var fps_label: Label = $FpsLabel
@onready var hp_bar: ProgressBar = $HpBar
@onready var hp_label: Label = $HpBar/HpLabel
@onready var ammo_label: Label = $AmmoLabel
@onready var kills_label: Label = $KillsLabel


func _enter_tree() -> void:
	# Joined on enter so the player finds the HUD whatever the ready order is.
	add_to_group("hud")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	fps_label.text = "FPS %d" % Engine.get_frames_per_second()
	_marker_time = maxf(0.0, _marker_time - delta)
	queue_redraw()


# Input reading for the player

func get_move_vector() -> Vector2:
	return _joy_vector


func take_look_delta() -> Vector2:
	var d := _look_delta
	_look_delta = Vector2.ZERO
	return d


func is_fire_held() -> bool:
	return _fire_held


# Readouts

func set_health(current: float, maximum: float) -> void:
	hp_bar.max_value = maximum
	hp_bar.value = current
	hp_label.text = "%d" % ceili(current)


func set_ammo(in_mag: int, mag_size: int, reloading: bool) -> void:
	ammo_label.text = "RELOADING" if reloading else "%d / %d" % [in_mag, mag_size]


func set_kills(kills: int) -> void:
	kills_label.text = "KILLS %d" % kills


func show_hit_marker(is_head: bool) -> void:
	_marker_time = 0.18
	_marker_head = is_head


# Touch handling

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_on_touch_down(event.index, event.position)
		else:
			_on_touch_up(event.index)
	elif event is InputEventScreenDrag:
		_on_drag(event.index, event.position, event.relative)


func _on_touch_down(index: int, pos: Vector2) -> void:
	if fire_button.get_global_rect().has_point(pos):
		_roles[index] = "fire"
		_fire_held = true
	elif jump_button.get_global_rect().has_point(pos):
		_roles[index] = "button"
		jump_pressed.emit()
	elif crouch_button.get_global_rect().has_point(pos):
		_roles[index] = "button"
		crouch_pressed.emit()
	elif wall_button.get_global_rect().has_point(pos):
		_roles[index] = "button"
		wall_pressed.emit()
	elif pos.x < get_viewport_rect().size.x * 0.5:
		_roles[index] = "joystick"
		_joy_center = pos
		_joy_vector = Vector2.ZERO
	else:
		_roles[index] = "look"


func _on_touch_up(index: int) -> void:
	var role: String = _roles.get(index, "")
	_roles.erase(index)
	if role == "joystick":
		_joy_vector = Vector2.ZERO
	elif role == "fire":
		_fire_held = "fire" in _roles.values()


func _on_drag(index: int, pos: Vector2, relative: Vector2) -> void:
	var role: String = _roles.get(index, "")
	match role:
		"joystick":
			var offset := pos - _joy_center
			_joy_vector = offset.limit_length(JOYSTICK_RADIUS) / JOYSTICK_RADIUS
		"look":
			_look_delta += relative * AimTuning.SWIPE_DEGREES_PER_PIXEL
		"fire":
			_look_delta += relative * AimTuning.DRAG_DEGREES_PER_PIXEL


# Drawing: joystick, crosshair and hit marker

func _draw() -> void:
	if "joystick" in _roles.values():
		draw_circle(_joy_center, JOYSTICK_RADIUS, Color(1, 1, 1, 0.12))
		draw_arc(_joy_center, JOYSTICK_RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.35), 2.0)
		draw_circle(_joy_center + _joy_vector * JOYSTICK_RADIUS, 42, Color(1, 1, 1, 0.45))

	var c := get_viewport_rect().size * 0.5
	var col := Color(1, 1, 1, 0.9)
	for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(c + dir * 6, c + dir * 16, col, 2.0)
	draw_circle(c, 1.6, col)

	if _marker_time > 0.0:
		var mcol := Color(1.0, 0.18, 0.12) if _marker_head else Color(1, 1, 1)
		var s := 9.0 + (0.18 - _marker_time) * 30.0
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + d * s, c + d * (s + 9.0), mcol, 3.0)
