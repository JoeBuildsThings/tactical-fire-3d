extends SceneTree
# Generates materials/*.tres and scenes/arena.tscn, including the offline baked bot navmesh.
# Run after build_actors.gd so the player, bot and HUD scenes are instanced:
#   godot --headless --import
#   godot --headless --script res://tools/build_arena.gd

const TEX := "res://textures/%s/%s_%s_1k.jpg"

var arena_root: Node3D


func _initialize() -> void:
	# The root viewport enters the tree after _initialize starts; the navmesh bake needs it there.
	await process_frame
	var mats := {
		"concrete_floor": _material("concrete_floor_worn_001", 0.0, Vector3(14, 10.5, 1), false, Color(0.66, 0.66, 0.65)),
		"concrete_wall": _material("concrete_wall_008", 0.0, Vector3(0.7, 0.7, 0.7), true, Color(0.6, 0.6, 0.6)),
		"crate_metal": _material("blue_metal_plate", 0.15, Vector3(0.6, 0.6, 0.6), true, Color(1, 1, 1)),
		"rusty_pipe": _material("rusty_metal_02", 0.45, Vector3(1, 3, 1), false, Color(0.7, 0.7, 0.7)),
		"catwalk_grate": _material("metal_grate_rusty", 0.6, Vector3(0.7, 0.7, 0.7), true, Color(0.8, 0.8, 0.8)),
		"corrugated_iron": _material("corrugated_iron_02", 0.55, Vector3(0.3, 0.3, 0.3), true, Color(0.8, 0.8, 0.8)),
	}
	for key in mats:
		var err := ResourceSaver.save(mats[key], "res://materials/%s.tres" % key)
		assert(err == OK)
		mats[key] = load("res://materials/%s.tres" % key)

	arena_root = Node3D.new()
	arena_root.name = "Arena"
	arena_root.set_script(load("res://scripts/arena.gd"))

	_environment()
	_lights()

	# Ground and the corner it sits in
	var ground := _box("Ground", Vector3(40, 0.2, 30), Vector3(0, -0.1, 0), mats.concrete_floor)
	ground.get_node("Mesh").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box("BackWall", Vector3(40, 7, 0.3), Vector3(0, 3.5, -15.15), mats.corrugated_iron)
	_box("LeftWall", Vector3(0.4, 5, 30), Vector3(-20.2, 2.5, 0), mats.concrete_wall)
	_invisible_wall("BoundEast", Vector3(0.4, 8, 30), Vector3(20.2, 4, 0))
	_invisible_wall("BoundSouth", Vector3(40, 8, 0.4), Vector3(0, 4, 15.2))

	# Raised catwalk along the back wall, with a ramp up from the east end
	var cat := _group("Catwalk")
	_box("Deck", Vector3(22, 0.15, 2.2), Vector3(-7, 2.925, -12.6), mats.catwalk_grate, cat)
	_box("RailTop", Vector3(22, 0.06, 0.06), Vector3(-7, 4.0, -11.52), mats.rusty_pipe, cat, false)
	_box("RailMid", Vector3(22, 0.05, 0.05), Vector3(-7, 3.5, -11.52), mats.rusty_pipe, cat, false)
	_invisible_wall("RailBlock", Vector3(22, 1.1, 0.1), Vector3(-7, 3.55, -11.52), cat)
	for i in range(8):
		var x := -17.5 + i * 3.0
		_box("Post%d" % i, Vector3(0.07, 1.0, 0.07), Vector3(x, 3.5, -11.52), mats.rusty_pipe, cat, false)
	for i in range(6):
		var x := -17.0 + i * 4.0
		_cylinder("Support%d" % i, 0.11, 2.85, Vector3(x, 1.425, -11.6), Vector3.ZERO, mats.rusty_pipe, cat)
	var ramp := _box("Ramp", Vector3(6.7, 0.15, 1.6), Vector3(7.0, 1.5, -12.6), mats.catwalk_grate, cat)
	ramp.rotation_degrees = Vector3(0, 0, -26.6)

	# Pipe runs on the walls
	var pipes := _group("Pipes")
	_cylinder("WallPipeLow", 0.3, 28, Vector3(-19.55, 0.9, 0), Vector3(90, 0, 0), mats.rusty_pipe, pipes)
	_cylinder("WallPipeHigh", 0.18, 28, Vector3(-19.6, 1.75, 0), Vector3(90, 0, 0), mats.rusty_pipe, pipes)
	_cylinder("RiserA", 0.24, 7, Vector3(-19.5, 3.5, -8), Vector3.ZERO, mats.rusty_pipe, pipes)
	_cylinder("RiserB", 0.24, 7, Vector3(-19.5, 3.5, 6), Vector3.ZERO, mats.rusty_pipe, pipes)
	_cylinder("OverheadPipe", 0.3, 38, Vector3(0, 5.6, -14.55), Vector3(0, 0, 90), mats.rusty_pipe, pipes)

	# Crates and a container
	var crates := _group("Crates")
	_box("CrateA", Vector3(1.5, 1.5, 1.5), Vector3(8, 0.75, 3), mats.crate_metal, crates)
	var cb := _box("CrateB", Vector3(1.5, 1.5, 1.5), Vector3(9.6, 0.75, 3.2), mats.crate_metal, crates)
	cb.rotation_degrees.y = 8
	_box("CrateC", Vector3(1.5, 1.5, 1.5), Vector3(8.8, 2.25, 3.1), mats.crate_metal, crates)
	_box("CrateD", Vector3(1.5, 1.5, 1.5), Vector3(-10, 0.75, 5), mats.crate_metal, crates)
	var ce := _box("CrateE", Vector3(1.2, 1.2, 1.2), Vector3(-11.5, 0.6, 5.9), mats.crate_metal, crates)
	ce.rotation_degrees.y = -14
	_box("CrateF", Vector3(1.5, 1.5, 1.5), Vector3(14, 0.75, -6), mats.crate_metal, crates)
	_box("CrateG", Vector3(1.5, 1.5, 1.5), Vector3(-3, 0.75, -8.6), mats.crate_metal, crates)
	_box("Container", Vector3(6, 2.6, 2.4), Vector3(14, 1.3, 9), mats.corrugated_iron, crates)
	var barrel_spots := [Vector3(-17.8, 0.45, -9.5), Vector3(-17.1, 0.45, -9.0), Vector3(-17.6, 0.45, -8.3), Vector3(11.2, 0.45, -6.6), Vector3(-1.4, 0.45, -8.9)]
	for i in barrel_spots.size():
		_cylinder("Barrel%d" % i, 0.3, 0.9, barrel_spots[i], Vector3.ZERO, mats.rusty_pipe, crates)

	# Two low cover walls: standing shows the head, crouching hides it
	var cover := _group("CoverWalls")
	_box("CoverWallA", Vector3(4, 1.3, 0.5), Vector3(-3, 0.65, 3), mats.concrete_wall, cover)
	var wb := _box("CoverWallB", Vector3(4, 1.3, 0.5), Vector3(4, 0.65, -4), mats.concrete_wall, cover)
	wb.rotation_degrees.y = 15

	# Bot cover points sit on the far side of cover, away from the player spawn
	var points := _group("CoverPoints")
	var spots := [Vector3(4.3, 0, -5.4), Vector3(-3, 0, 1.8), Vector3(-10, 0, 3.6), Vector3(8.8, 0, 1.6), Vector3(14, 0, -7.4)]
	for i in spots.size():
		var m := Marker3D.new()
		m.name = "Cover%d" % i
		m.position = spots[i]
		points.add_child(m)

	for spawn in [["PlayerSpawn", Vector3(0, 0, 12)], ["BotSpawn", Vector3(-8, 0, -7)]]:
		var m := Marker3D.new()
		m.name = spawn[0]
		m.position = spawn[1]
		m.add_to_group(spawn[0].to_snake_case(), true)
		arena_root.add_child(m)

	var walls := Node3D.new()
	walls.name = "DeployedWalls"
	arena_root.add_child(walls)

	_instance_if_exists("res://scenes/player.tscn", "Player", Vector3(0, 0, 12))
	_instance_if_exists("res://scenes/bot.tscn", "Bot", Vector3(-8, 0, -7))
	var layer := CanvasLayer.new()
	layer.name = "HudLayer"
	arena_root.add_child(layer)
	arena_root.move_child(layer, 0)
	_instance_if_exists("res://scenes/hud.tscn", "Hud", Vector3.ZERO, layer)

	_bake_navigation()

	_set_owner(arena_root)
	var packed := PackedScene.new()
	assert(packed.pack(arena_root) == OK)
	assert(ResourceSaver.save(packed, "res://scenes/arena.tscn") == OK)
	print("arena built")
	quit(0)


## Bakes the bot navmesh now, offline, so the phone never spends time baking at startup.
func _bake_navigation() -> void:
	var region := NavigationRegion3D.new()
	region.name = "NavRegion"
	var nav := NavigationMesh.new()
	nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav.geometry_collision_mask = 1
	nav.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	nav.geometry_source_group_name = "nav_source"
	nav.agent_radius = 0.35
	nav.agent_height = 1.8
	nav.agent_max_climb = 0.25
	nav.agent_max_slope = 40.0
	nav.cell_size = 0.25
	nav.cell_height = 0.25
	region.navigation_mesh = nav
	arena_root.add_child(region)
	arena_root.add_to_group("nav_source", true)
	# Parsing needs the nodes inside a tree; bake synchronously, then detach before packing.
	root.add_child(arena_root)
	NavigationServer3D.map_force_update(region.get_navigation_map())
	region.bake_navigation_mesh(false)
	print("navmesh polygons ", nav.get_polygon_count(), " vertices ", nav.get_vertices().size())
	root.remove_child(arena_root)


func _material(set_name: String, metallic: float, uv: Vector3, triplanar: bool, tint: Color) -> ORMMaterial3D:
	var m := ORMMaterial3D.new()
	m.albedo_color = tint
	m.albedo_texture = load(TEX % [set_name, set_name, "diff"])
	m.normal_enabled = true
	m.normal_texture = load(TEX % [set_name, set_name, "nor_gl"])
	m.orm_texture = load(TEX % [set_name, set_name, "arm"])
	m.metallic = metallic
	m.roughness = 1.0
	m.uv1_scale = uv
	if triplanar:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _environment() -> void:
	var sky_mat := PanoramaSkyMaterial.new()
	sky_mat.panorama = load("res://textures/sky/abandoned_tank_farm_01_1k.hdr")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.95
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.6, 0.56)
	env.fog_density = 0.006
	env.fog_sky_affect = 0.25
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	arena_root.add_child(we)


func _lights() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_color = Color(1.0, 0.94, 0.86)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 25.0
	sun.shadow_blur = 1.0
	arena_root.add_child(sun)

	var lm := LightmapGI.new()
	lm.name = "LightmapGI"
	lm.visible = false
	lm.process_mode = Node.PROCESS_MODE_DISABLED
	lm.editor_description = "Unbaked and disabled on purpose. CI has no GPU, so baking happens later on a capable machine. Enable it and bake from the editor when that is possible."
	arena_root.add_child(lm)


func _group(n: String) -> Node3D:
	var g := Node3D.new()
	g.name = n
	arena_root.add_child(g)
	return g


func _box(n: String, size: Vector3, pos: Vector3, mat: Material, parent: Node = null, collide := true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = n
	body.position = pos
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = mesh
	mi.material_override = mat
	body.add_child(mi)
	if collide:
		var shape := BoxShape3D.new()
		shape.size = size
		var cs := CollisionShape3D.new()
		cs.name = "Shape"
		cs.shape = shape
		body.add_child(cs)
	(parent if parent else arena_root).add_child(body)
	return body


func _cylinder(n: String, radius: float, height: float, pos: Vector3, rot: Vector3, mat: Material, parent: Node) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = n
	body.position = pos
	body.rotation_degrees = rot
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = mesh
	mi.material_override = mat
	body.add_child(mi)
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)
	return body


func _invisible_wall(n: String, size: Vector3, pos: Vector3, parent: Node = null) -> void:
	var body := StaticBody3D.new()
	body.name = n
	body.position = pos
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	cs.shape = shape
	body.add_child(cs)
	(parent if parent else arena_root).add_child(body)


func _instance_if_exists(path: String, n: String, pos: Vector3, parent: Node = null) -> void:
	if not ResourceLoader.exists(path):
		return
	var inst := (load(path) as PackedScene).instantiate()
	inst.name = n
	if inst is Node3D:
		inst.position = pos
	(parent if parent else arena_root).add_child(inst)


func _set_owner(node: Node) -> void:
	for child in node.get_children():
		child.owner = arena_root
		if child.scene_file_path.is_empty():
			_set_owner(child)
