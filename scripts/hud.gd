extends Control
## Touch controls and on screen readouts.
##
## Each finger is tracked by its touch index and given one role when it lands:
##   joystick: lands in the left half, moves the player, pushed to the rim forward it sprints
##   fire: lands on the fire button, fires while held, and dragging it turns the camera (drag to aim)
##   look: lands anywhere else on the right half, turns the camera
##   button: a tap button such as jump, crouch, aim, reload, wall or settings
## The player reads these through the public functions below, so game logic never touches raw input.

signal jump_pressed
signal crouch_pressed
signal wall_pressed
signal aim_pressed
signal reload_pressed

const JOYSTICK_RADIUS := 110.0

var _roles := {}  # touch index to role name
var _joy_center := Vector2.ZERO
var _joy_vector := Vector2.ZERO
var _look_delta := Vector2.ZERO
var _fire_held := false
var _marker_time := 0.0
var _marker_head := false
var _aiming := false
var _tap_buttons: Array = []  # pairs of [Control, Callable]

@onready var fire_button: Control = $FireButton
@onready var fps_label: Label = $FpsLabel
@onready var hp_bar: ProgressBar = $HpBar
@onready var hp_label: Label = $HpBar/HpLabel
@onready var ammo_label: Label = $AmmoLabel
@onready var kills_label: Label = $KillsLabel
@onready var settings_panel: Control = $SettingsPanel
@onready var sensitivity_slider: HSlider = $SettingsPanel/Rows/SensitivityRow/Slider
@onready var sensitivity_value: Label = $SettingsPanel/Rows/SensitivityRow/Value
@onready var scale_slider: HSlider = $SettingsPanel/Rows/ScaleRow/Slider
@onready var scale_value: Label = $SettingsPanel/Rows/ScaleRow/Value


func _enter_tree() -> void:
	# Joined on enter so the player finds the HUD whatever the ready order is.
	add_to_group("hud")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tap_buttons = [
		[$JumpButton, jump_pressed.emit],
		[$CrouchButton, crouch_pressed.emit],
		[$WallButton, wall_pressed.emit],
		[$AimButton, _toggle_aim],
		[$ReloadButton, reload_pressed.emit],
		[$SettingsButton, open_settings],
	]
	var s := GameSettings.current()
	sensitivity_slider.value = s.look_sensitivity
	scale_slider.value = s.render_scale
	sensitivity_slider.value_changed.connect(_on_sensitivity)
	scale_slider.value_changed.connect(_on_render_scale)
	$SettingsPanel/Rows/CloseButton.pressed.connect(close_settings)
	_refresh_setting_labels()
	settings_panel.visible = false


func _process(delta: float) -> void:
	fps_label.text = "FPS %d" % Engine.get_frames_per_second()
	_marker_time = maxf(0.0, _marker_time - delta)
	queue_redraw()


# Input reading for the player

func get_move_vector() -> Vector2:
	return _joy_vector


func take_look_delta() -> Vector2:
	var d := _look_delta * GameSettings.current().look_sensitivity
	_look_delta = Vector2.ZERO
	return d


func is_fire_held() -> bool:
	return _fire_held


func is_aiming() -> bool:
	return _aiming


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


# Settings

func open_settings() -> void:
	_release_all()
	settings_panel.visible = true
	get_tree().paused = true


func close_settings() -> void:
	settings_panel.visible = false
	get_tree().paused = false
	GameSettings.current().save_to(GameSettings.PATH)


func _on_sensitivity(v: float) -> void:
	GameSettings.current().look_sensitivity = v
	_refresh_setting_labels()


func _on_render_scale(v: float) -> void:
	var s := GameSettings.current()
	s.render_scale = v
	s.apply(get_viewport())
	_refresh_setting_labels()


func _refresh_setting_labels() -> void:
	sensitivity_value.text = "%.2f" % sensitivity_slider.value
	scale_value.text = "%d%%" % roundi(scale_slider.value * 100.0)


func _toggle_aim() -> void:
	_aiming = not _aiming
	aim_pressed.emit()


func _release_all() -> void:
	_roles.clear()
	_joy_vector = Vector2.ZERO
	_fire_held = false
	_look_delta = Vector2.ZERO


# Touch handling

func _input(event: InputEvent) -> void:
	# While settings are open the sliders take the touches through normal GUI input.
	if settings_panel.visible:
		return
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
		return
	for pair in _tap_buttons:
		if (pair[0] as Control).get_global_rect().has_point(pos):
			_roles[index] = "button"
			(pair[1] as Callable).call()
			return
	if pos.x < get_viewport_rect().size.x * 0.5:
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
		var rim := Color(1.0, 0.55, 0.17, 0.8) if MovementRules.stick_wants_sprint(_joy_vector) else Color(1, 1, 1, 0.35)
		draw_circle(_joy_center, JOYSTICK_RADIUS, Color(1, 1, 1, 0.12))
		draw_arc(_joy_center, JOYSTICK_RADIUS, 0, TAU, 48, rim, 3.0)
		draw_circle(_joy_center + _joy_vector * JOYSTICK_RADIUS, 42, Color(1, 1, 1, 0.45))

	var c := get_viewport_rect().size * 0.5
	var col := Color(1, 1, 1, 0.9)
	var gap := 4.0 if _aiming else 6.0
	var arm := 7.0 if _aiming else 10.0
	for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(c + dir * gap, c + dir * (gap + arm), col, 2.0)
	draw_circle(c, 1.6, col)

	if _marker_time > 0.0:
		var mcol := Color(1.0, 0.18, 0.12) if _marker_head else Color(1, 1, 1)
		var s := 9.0 + (0.18 - _marker_time) * 30.0
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + d * s, c + d * (s + 9.0), mcol, 3.0)
