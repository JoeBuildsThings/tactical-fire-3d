class_name WeaponFx
extends RefCounted
## Short lived muzzle flash and tracer visuals. Cheap meshes only, safe for the Compatibility renderer.

const TRACER_LIFETIME := 0.06
const FLASH_LIFETIME := 0.05

static var _tracer_material: StandardMaterial3D


static func _material() -> StandardMaterial3D:
	if _tracer_material == null:
		_tracer_material = StandardMaterial3D.new()
		_tracer_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tracer_material.albedo_color = Color(1.0, 0.78, 0.4)
	return _tracer_material


## Draws a thin streak from the muzzle to the impact point and frees it shortly after.
static func tracer(parent: Node, from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < 0.2:
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.025, 0.025, length)
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = _material()
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inst)
	inst.look_at_from_position((from + to) * 0.5, to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT)
	parent.get_tree().create_timer(TRACER_LIFETIME).timeout.connect(inst.queue_free)


## Shows a muzzle flash node for one frame burst.
static func flash(node: Node3D) -> void:
	node.visible = true
	node.rotation.z = randf() * TAU
	node.get_tree().create_timer(FLASH_LIFETIME).timeout.connect(func(): node.visible = false)


## Builds the hidden billboard quad used as a muzzle flash.
static func make_flash() -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.28, 0.28)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color(1.0, 0.7, 0.3, 0.9)
	quad.material = mat
	var m := MeshInstance3D.new()
	m.name = "MuzzleFlash"
	m.mesh = quad
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	return m
