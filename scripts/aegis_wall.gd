class_name AegisWall
extends StaticBody3D
## Deployable cover. Blocks bullets and sight on its own physics layer, soaks damage, then shatters.

signal broken

var hp := WallRules.MAX_HP
var is_broken := false

@onready var panel: MeshInstance3D = $Panel


func apply_damage(amount: float, _zone: String) -> void:
	if is_broken:
		return
	hp = WallRules.after_hit(hp, amount)
	_show_wear()
	if hp <= 0.0:
		_break()


func _show_wear() -> void:
	# Panel darkens as it weakens so the player can read its health at a glance.
	var mat := panel.get_surface_override_material(0) as StandardMaterial3D
	if mat:
		var t := hp / WallRules.MAX_HP
		mat.albedo_color = Color(0.07, 0.46, 0.58).lerp(Color(0.05, 0.16, 0.2), 1.0 - t)


func _break() -> void:
	is_broken = true
	collision_layer = 0
	broken.emit()
	panel.visible = false
	if is_inside_tree():
		_shatter()
		get_tree().create_timer(0.5).timeout.connect(queue_free)
	else:
		queue_free()


## A handful of panel shards that fly apart and shrink. Cheap: 8 boxes, one shared material, tweens only.
func _shatter() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.85, 1.0)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in 8:
		var shard := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(rng.randf_range(0.25, 0.6), rng.randf_range(0.25, 0.6), WallRules.THICKNESS)
		shard.mesh = box
		shard.material_override = mat
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shard)
		shard.position = Vector3(rng.randf_range(-1.4, 1.4), rng.randf_range(0.3, 1.9), 0)
		var fly := shard.position + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.6, 0.4), rng.randf_range(-1.2, 1.2))
		var tw := create_tween().set_parallel()
		tw.tween_property(shard, "position", fly, 0.45).set_ease(Tween.EASE_OUT)
		tw.tween_property(shard, "scale", Vector3.ONE * 0.05, 0.45)
		tw.tween_property(shard, "rotation", Vector3(rng.randf() * 3, rng.randf() * 3, 0), 0.45)
