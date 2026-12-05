class_name GameSettings
extends Resource
## Player settings saved on the device. Values are clamped on load so a bad file cannot break the game.

const PATH := "user://settings.tres"
# Plain floats, not Vector2: Vector2 stores 32 bit floats and would turn 0.6 into 0.60000002.
const SENSITIVITY_MIN := 0.5
const SENSITIVITY_MAX := 2.0
const RENDER_SCALE_MIN := 0.6
const RENDER_SCALE_MAX := 1.0

@export var look_sensitivity := 1.0
@export var render_scale := 0.8

static var _current: GameSettings


static func current() -> GameSettings:
	if _current == null:
		_current = load_from(PATH)
	return _current


static func load_from(path: String) -> GameSettings:
	var s: GameSettings = null
	if ResourceLoader.exists(path):
		s = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as GameSettings
	if s == null:
		s = GameSettings.new()
	s.clamp_values()
	return s


func clamp_values() -> void:
	look_sensitivity = clampf(look_sensitivity, SENSITIVITY_MIN, SENSITIVITY_MAX)
	render_scale = clampf(render_scale, RENDER_SCALE_MIN, RENDER_SCALE_MAX)


func save_to(path: String) -> Error:
	clamp_values()
	return ResourceSaver.save(self, path)


## Applies the settings that live outside gameplay code.
func apply(viewport: Viewport) -> void:
	viewport.scaling_3d_scale = render_scale
