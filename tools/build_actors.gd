extends SceneTree
# Generates scenes/aegis_wall.tscn, rifle.tscn, player.tscn, hud.tscn and bot.tscn.
# Run first, then build_arena.gd:
#   godot --headless --import
#   godot --headless --script res://tools/build_actors.gd

func _initialize() -> void:
	# The player script preloads the wall scene and the rig holds the rifle, so both are built first.
	_save(_wall(), "res://scenes/aegis_wall.tscn")
	_save(_rifle(), RIFLE_SCENE)
	_save(_player(), "res://scenes/player.tscn")
	_save(_hud(), "res://scenes/hud.tscn")
	_save(_bot(), "res://scenes/bot.tscn")
	print("actors built")
	quit(0)


func _save(node: Node, path: String) -> void:
	_own(node, node)
	var p := PackedScene.new()
	assert(p.pack(node) == OK)
	assert(ResourceSaver.save(p, path) == OK)


## Sets the scene owner on every node this script created. Nodes inside an instanced scene, such as
## the imported mannequin, already have that scene as owner and are left alone so they stay an instance.
func _own(root: Node, n: Node) -> void:
	for c in n.get_children():
		if c.owner == null:
			c.owner = root
		_own(root, c)


func _mat(color: Color, rough := 0.75) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m


func _shape(n: String, shape: Shape3D, y: float, zone: String) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	cs.name = n
	cs.shape = shape
	cs.position.y = y
	cs.set_meta("hit_zone", zone)
	return cs


## Shared body for player and bot: capsule placeholder plus head, torso and leg hit shapes.
func humanoid(root: CharacterBody3D, body_color: Color) -> void:
	var head := SphereShape3D.new()
	head.radius = 0.16
	root.add_child(_shape("HeadShape", head, 1.62, "head"))
	var torso := BoxShape3D.new()
	torso.size = Vector3(0.46, 0.62, 0.3)
	root.add_child(_shape("TorsoShape", torso, 1.15, "body"))
	var legs := CapsuleShape3D.new()
	legs.radius = 0.18
	legs.height = 0.84
	root.add_child(_shape("LegsShape", legs, 0.42, "limb"))

	var model := Node3D.new()
	model.name = "Model"
	model.set_script(load("res://scripts/character_rig.gd"))
	# glTF characters face +Z; Godot bodies face -Z.
	model.rotation.y = PI
	root.add_child(model)
	var mannequin: Node3D = (load(MANNEQUIN) as PackedScene).instantiate()
	mannequin.name = "Body"
	model.add_child(mannequin)
	model.set("held_item", load(RIFLE_SCENE))


const MANNEQUIN := "res://models/characters/ual_mannequin.glb"
const RIFLE_SCENE := "res://scenes/rifle.tscn"


## Stand in rifle built from primitives until the weapon model milestone. About 200 triangles.
func _rifle() -> Node3D:
	var gun := Node3D.new()
	gun.name = "Rifle"
	var metal := _mat(Color(0.11, 0.12, 0.13), 0.45)
	metal.metallic = 0.6
	var polymer := _mat(Color(0.2, 0.19, 0.17), 0.8)
	for spec in [
			["Receiver", Vector3(0.055, 0.085, 0.36), Vector3(0, 0.02, -0.08), metal],
			["Handguard", Vector3(0.05, 0.06, 0.2), Vector3(0, 0.025, -0.34), polymer],
			["Barrel", Vector3(0.022, 0.022, 0.2), Vector3(0, 0.035, -0.53), metal],
			["Stock", Vector3(0.045, 0.1, 0.2), Vector3(0, 0.0, 0.18), polymer],
			["Magazine", Vector3(0.035, 0.14, 0.06), Vector3(0, -0.08, -0.12), metal],
			["Grip", Vector3(0.035, 0.1, 0.045), Vector3(0, -0.07, 0.03), polymer],
			["Sight", Vector3(0.03, 0.03, 0.08), Vector3(0, 0.08, -0.06), metal]]:
		var part := MeshInstance3D.new()
		part.name = spec[0]
		var box := BoxMesh.new()
		box.size = spec[1]
		part.mesh = box
		part.position = spec[2]
		part.material_override = spec[3]
		gun.add_child(part)
	return gun


func _player() -> Node:
	var p := CharacterBody3D.new()
	p.name = "Player"
	p.set_script(load("res://scripts/player.gd"))
	p.collision_layer = 2
	p.collision_mask = 1 | 8
	humanoid(p, Color(0.16, 0.3, 0.34))

	var pitch := Node3D.new()
	pitch.name = "CameraPitch"
	pitch.position.y = 1.55
	p.add_child(pitch)
	var arm := SpringArm3D.new()
	arm.name = "SpringArm3D"
	arm.position = Vector3(AimTuning.HIP_SHOULDER_OFFSET, 0, 0)
	arm.spring_length = 2.6
	arm.collision_mask = 1 | 8
	arm.margin = 0.15
	pitch.add_child(arm)
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.fov = 70
	cam.near = 0.05
	cam.far = 120
	arm.add_child(cam)

	var muzzle := Marker3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(0.3, 1.32, -0.55)
	p.add_child(muzzle)
	return p


func _round_style(color: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.border_color = Color(1, 1, 1, 0.55)
	s.set_border_width_all(2)
	return s


func _button(n: String, text: String, size: float, right: float, bottom: float, color: Color) -> Panel:
	var b := Panel.new()
	b.name = n
	b.anchor_left = 1.0
	b.anchor_right = 1.0
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = -right - size
	b.offset_right = -right
	b.offset_top = -bottom - size
	b.offset_bottom = -bottom
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("panel", _round_style(color, int(size / 2)))
	var l := Label.new()
	l.name = "Label"
	l.text = text
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 20 if size > 120 else 16)
	b.add_child(l)
	return b


func _label(n: String, text: String, preset: int, offset: Vector2, size := 22) -> Label:
	var l := Label.new()
	l.name = n
	l.text = text
	l.set_anchors_preset(preset)
	l.position += offset
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _hud() -> Node:
	var h := Control.new()
	h.name = "Hud"
	h.set_script(load("res://scripts/hud.gd"))
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE

	h.add_child(_button("FireButton", "FIRE", 150, 70, 70, Color(0.85, 0.22, 0.12, 0.45)))
	h.add_child(_button("JumpButton", "JUMP", 96, 40, 250, Color(0, 0, 0, 0.35)))
	h.add_child(_button("CrouchButton", "CROUCH", 96, 250, 40, Color(0, 0, 0, 0.35)))
	h.add_child(_button("WallButton", "WALL", 96, 250, 160, Color(0.15, 0.4, 0.75, 0.45)))
	h.add_child(_button("AimButton", "AIM", 96, 150, 250, Color(0, 0, 0, 0.35)))
	h.add_child(_button("ReloadButton", "RELOAD", 80, 360, 40, Color(0, 0, 0, 0.35)))

	var fps := _label("FpsLabel", "FPS 0", Control.PRESET_TOP_LEFT, Vector2(16, 10), 20)
	h.add_child(fps)
	var kills := _label("KillsLabel", "KILLS 0", Control.PRESET_TOP_RIGHT, Vector2(-140, 12))
	h.add_child(kills)
	# Sits above the reload button so it never overlaps a control.
	var ammo := _label("AmmoLabel", "30 / 30", Control.PRESET_BOTTOM_RIGHT, Vector2(-450, -170), 26)
	h.add_child(ammo)
	h.add_child(_settings_button())
	h.add_child(_settings_panel())

	var bar := ProgressBar.new()
	bar.name = "HpBar"
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = -170
	bar.offset_right = 170
	bar.offset_top = -46
	bar.offset_bottom = -22
	bar.max_value = 200
	bar.value = 200
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.3, 0.85, 0.35)
	fill.set_corner_radius_all(4)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.45)
	bg.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	var hpl := Label.new()
	hpl.name = "HpLabel"
	hpl.text = "200"
	hpl.set_anchors_preset(Control.PRESET_FULL_RECT)
	hpl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hpl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hpl.add_theme_font_size_override("font_size", 16)
	bar.add_child(hpl)
	h.add_child(bar)
	return h


const SLATE := Color(0.055, 0.078, 0.106)
const EMBER := Color(1.0, 0.549, 0.169)


func _settings_button() -> Panel:
	var b := Panel.new()
	b.name = "SettingsButton"
	b.position = Vector2(16, 44)
	b.size = Vector2(124, 40)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("panel", _round_style(Color(0, 0, 0, 0.45), 8))
	var l := Label.new()
	l.text = "SETTINGS"
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 15)
	b.add_child(l)
	return b


func _setting_row(n: String, title: String, lo: float, hi: float, step: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = n
	row.add_theme_constant_override("separation", 18)
	var t := Label.new()
	t.text = title
	t.custom_minimum_size = Vector2(120, 0)
	t.add_theme_font_size_override("font_size", 22)
	row.add_child(t)
	var s := HSlider.new()
	s.name = "Slider"
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.custom_minimum_size = Vector2(300, 48)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var grab := StyleBoxFlat.new()
	grab.bg_color = EMBER
	grab.set_corner_radius_all(3)
	s.add_theme_stylebox_override("grabber_area", grab)
	s.add_theme_stylebox_override("grabber_area_highlight", grab)
	row.add_child(s)
	var v := Label.new()
	v.name = "Value"
	v.custom_minimum_size = Vector2(70, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_theme_font_size_override("font_size", 22)
	row.add_child(v)
	return row


## Opaque slate panel so text stays readable in sunlight. Short labels only.
func _settings_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "SettingsPanel"
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -300
	p.offset_right = 300
	p.offset_top = -126
	p.offset_bottom = 126
	var bg := StyleBoxFlat.new()
	bg.bg_color = SLATE
	bg.set_corner_radius_all(12)
	bg.content_margin_left = 32
	bg.content_margin_right = 32
	bg.content_margin_top = 28
	bg.content_margin_bottom = 28
	p.add_theme_stylebox_override("panel", bg)
	var rows := VBoxContainer.new()
	rows.name = "Rows"
	rows.add_theme_constant_override("separation", 22)
	p.add_child(rows)
	rows.add_child(_setting_row("SensitivityRow", "LOOK", 0.5, 2.0, 0.05))
	rows.add_child(_setting_row("ScaleRow", "RENDER", 0.6, 1.0, 0.05))
	var close := Button.new()
	close.name = "CloseButton"
	close.text = "CLOSE"
	close.custom_minimum_size = Vector2(0, 56)
	close.add_theme_font_size_override("font_size", 22)
	var cs := StyleBoxFlat.new()
	cs.bg_color = EMBER
	cs.set_corner_radius_all(8)
	close.add_theme_stylebox_override("normal", cs)
	close.add_theme_stylebox_override("hover", cs)
	close.add_theme_stylebox_override("pressed", cs)
	close.add_theme_color_override("font_color", SLATE)
	close.add_theme_color_override("font_hover_color", SLATE)
	close.add_theme_color_override("font_pressed_color", SLATE)
	rows.add_child(close)
	return p


func _bot() -> Node:
	var b := CharacterBody3D.new()
	b.name = "Bot"
	b.set_script(load("res://scripts/bot.gd"))
	b.collision_layer = 4
	b.collision_mask = 1 | 2 | 8
	humanoid(b, Color(0.62, 0.16, 0.1))
	var agent := NavigationAgent3D.new()
	agent.name = "NavigationAgent3D"
	agent.radius = 0.35
	agent.height = 1.8
	agent.path_desired_distance = 0.6
	agent.target_desired_distance = 0.6
	b.add_child(agent)
	var muzzle := Marker3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(0.25, 1.32, -0.55)
	b.add_child(muzzle)
	return b


func _wall() -> Node:
	var w := StaticBody3D.new()
	w.name = "AegisWall"
	w.set_script(load("res://scripts/aegis_wall.gd"))
	w.collision_layer = 8
	w.collision_mask = 0
	var size := Vector3(3.2, 2.1, 0.24)
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position.y = size.y / 2
	w.add_child(cs)
	var panel := MeshInstance3D.new()
	panel.name = "Panel"
	var mesh := BoxMesh.new()
	mesh.size = size
	panel.mesh = mesh
	panel.position.y = size.y / 2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.07, 0.46, 0.58)
	mat.metallic = 0.1
	mat.roughness = 0.45
	mat.resource_local_to_scene = true
	panel.set_surface_override_material(0, mat)
	w.add_child(panel)
	# Dark frame along the top and sides so the edge reads against bright sky.
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.06, 0.08, 0.1)
	frame_mat.roughness = 0.6
	for spec in [[Vector3(size.x + 0.08, 0.1, 0.3), Vector3(0, size.y, 0)],
			[Vector3(0.1, size.y, 0.3), Vector3(-size.x / 2, size.y / 2, 0)],
			[Vector3(0.1, size.y, 0.3), Vector3(size.x / 2, size.y / 2, 0)]]:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = spec[0]
		bar.mesh = bm
		bar.position = spec[1]
		bar.material_override = frame_mat
		panel.add_child(bar)
		bar.position -= panel.position
	return w
