class_name CharacterRig
extends Node3D
## Visual body for the player and bots: the CC0 mannequin, its colours and which clip plays.
## Hit detection never touches this node; the tagged collision shapes on the body do that.

const BLEND := 0.15
const HAND_BONE := "DEF-hand.R"

## Scene placed in the right hand, such as the rifle. Attached at runtime to the hand bone.
@export var held_item: PackedScene
## Palm point in the hand bone's local frame, and the rotation that points the barrel along the
## character's forward axis in the aim pose. Solved from the skeleton, not eyeballed.
@export var palm_point := Vector3(0.0, 0.067, 0.003)
@export var grip_rotation_degrees := Vector3(79.2, -9.2, -6.7)
## Where the held item's handle sits in its own frame. The rig puts this point on the palm.
@export var item_grip_anchor := Vector3(0.0, -0.07, 0.03)

var _player: AnimationPlayer
var _current := ""
var _one_shot_left := 0.0


func _ready() -> void:
	_player = find_child("AnimationPlayer", true, false) as AnimationPlayer
	if held_item:
		_attach_to_hand(held_item.instantiate())


func _attach_to_hand(item: Node3D) -> void:
	var skeleton := find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null or skeleton.find_bone(HAND_BONE) < 0:
		push_warning("CharacterRig: no %s bone, held item not attached" % HAND_BONE)
		return
	var hand := BoneAttachment3D.new()
	hand.name = "RightHand"
	hand.bone_name = HAND_BONE
	skeleton.add_child(hand)
	item.rotation_degrees = grip_rotation_degrees
	item.position = palm_point - item.basis * item_grip_anchor
	hand.add_child(item)


## Recolours the two mannequin materials: the suit and the joint pads.
func set_colors(suit: Color, joints: Color) -> void:
	var mesh := find_child("Mannequin", true, false) as MeshInstance3D
	if mesh == null:
		return
	for i in mesh.mesh.get_surface_count():
		var src := mesh.mesh.surface_get_material(i)
		var m := StandardMaterial3D.new()
		m.roughness = 0.7
		m.albedo_color = joints if src and src.resource_name == "M_Joints" else suit
		mesh.set_surface_override_material(i, m)


## Called every physics frame with the body state.
func update(delta: float, speed: float, on_floor: bool, crouching: bool, aiming: bool, sprinting: bool, dead: bool) -> void:
	if _player == null:
		return
	_one_shot_left = maxf(0.0, _one_shot_left - delta)
	if _one_shot_left > 0.0 and not dead:
		return
	_play(AnimRules.pick(speed, on_floor, crouching, aiming, sprinting, dead))


## Plays a clip once over the top of locomotion, for hits and reloads.
func play_once(clip: String) -> void:
	if _player == null or not _player.has_animation(clip):
		return
	_current = clip
	_player.play(clip, 0.05)
	_one_shot_left = _player.get_animation(clip).length


func current_clip() -> String:
	return _current


func _play(clip: String) -> void:
	if clip == _current:
		return
	_current = clip
	_player.play(clip, BLEND)
