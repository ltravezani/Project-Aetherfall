class_name RidePose
extends SkeletonModifier3D
## Pernas de quem monta: abertas em volta da sela, com os joelhos dobrados e os pés nos estribos.
## Trabalha nos eixos do esqueleto, em que o personagem olha para +Z.

const SPREAD := 0.62
const THIGH_LIFT := 0.95
const FADE := 7.0

## Ligado enquanto o herói está montado.
var riding := false

var _weight := 0.0


static func add_to(character: CharacterModel) -> RidePose:
	var pose := RidePose.new()
	character.skeleton.add_child(pose)
	for child in character.skeleton.get_children():
		if child is WeaponGrip:
			character.skeleton.move_child(pose, child.get_index())
			break
	return pose


func _process_modification_with_delta(delta: float) -> void:
	_weight = move_toward(_weight, 1.0 if riding else 0.0, delta * FADE)
	if _weight <= 0.0:
		return
	var skeleton := get_skeleton()
	for side: String in ["l", "r"]:
		var out := 1.0 if side == "l" else -1.0
		var thigh := Vector3(out * sin(SPREAD), -cos(THIGH_LIFT) * cos(SPREAD), sin(THIGH_LIFT) * cos(SPREAD)).normalized()
		_point(skeleton, "thigh_" + side, "calf_" + side, thigh)
		_point(skeleton, "calf_" + side, "foot_" + side, Vector3(out * -0.05, -1.0, -0.22).normalized())
		_point(skeleton, "foot_" + side, "ball_" + side, Vector3(out * 0.18, -0.28, 1.0).normalized())


## Gira um osso para que o seguinte fique na direção "way".
func _point(skeleton: Skeleton3D, bone_name: String, next_name: String, way: Vector3) -> void:
	var bone := skeleton.find_bone(bone_name)
	var pose := skeleton.get_bone_global_pose(bone)
	var now := (skeleton.get_bone_global_pose(skeleton.find_bone(next_name)).origin - pose.origin).normalized()
	var turn := Quaternion.IDENTITY.slerp(Quaternion(now, way), _weight)
	pose.basis = Basis(turn) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)
