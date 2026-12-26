class_name RunLegs
extends SkeletonModifier3D
## Pernas correndo por baixo de um golpe ou de uma magia: o tronco segue a ação e o quadril vira para onde o herói anda.
## Precisa vir antes do WeaponGrip na lista de filhos do esqueleto.

const RUN := "Jog_Fwd"
const LEGS: PackedStringArray = ["thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]
const MAX_TWIST := 1.2
const FADE_SPEED := 9.0

## Velocidade do herói no mundo; nula quando as pernas ficam com a animação da ação.
var velocity := Vector3.ZERO
## Ponto da corrida, em segundos, para a animação normal continuar dele.
var phase := 0.0

var _weight := 0.0
var _twist := 0.0
var _run: Animation
var _pelvis := -1
var _spine := -1
var _pelvis_place := -1
## [osso, trilha de rotação na corrida]
var _bones: Array[Vector2i] = []


static func add_to(character: CharacterModel) -> RunLegs:
	var legs := RunLegs.new()
	legs._run = character.animation_player.get_animation(RUN)
	var skeleton := character.skeleton
	legs._pelvis = skeleton.find_bone("pelvis")
	legs._spine = skeleton.find_bone("spine_01")
	legs._pelvis_place = legs._run.find_track(NodePath(".:pelvis"), Animation.TYPE_POSITION_3D)
	for bone_name in PackedStringArray(["pelvis"]) + LEGS:
		var track := legs._run.find_track(NodePath(".:" + bone_name), Animation.TYPE_ROTATION_3D)
		if track >= 0:
			legs._bones.append(Vector2i(skeleton.find_bone(bone_name), track))
	skeleton.add_child(legs)
	for child in skeleton.get_children():
		if child is WeaponGrip:
			skeleton.move_child(legs, child.get_index())
			break
	return legs


func is_running() -> bool:
	return _weight > 0.0


func _process_modification_with_delta(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	_weight = move_toward(_weight, clampf(speed / 2.5, 0.0, 1.0), delta * FADE_SPEED)
	if _weight <= 0.0:
		_twist = 0.0
		return
	var skeleton := get_skeleton()
	if speed > 0.3:
		var way := skeleton.global_basis.inverse() * velocity
		var angle := atan2(way.x, way.z)
		# Para trás, a corrida toca ao contrário.
		var direction := 1.0
		if absf(angle) > 1.75:
			angle = wrapf(angle + PI, -PI, PI)
			direction = -1.0
		_twist = lerpf(_twist, clampf(angle, -MAX_TWIST, MAX_TWIST), 1.0 - exp(-14.0 * delta))
		phase = fposmod(phase + delta * direction * speed / Player.JOG_ANIMATION_SPEED, _run.length)
	var chest := skeleton.get_bone_global_pose(_spine).basis
	if _pelvis_place >= 0:
		skeleton.set_bone_pose_position(_pelvis, skeleton.get_bone_pose_position(_pelvis).lerp(_run.position_track_interpolate(_pelvis_place, phase), _weight))
	for pair in _bones:
		skeleton.set_bone_pose_rotation(pair.x, skeleton.get_bone_pose_rotation(pair.x).slerp(_run.rotation_track_interpolate(pair.y, phase), _weight))
	var hip := skeleton.get_bone_global_pose(_pelvis)
	hip.basis = Basis(Vector3.UP, _twist * _weight) * hip.basis
	skeleton.set_bone_global_pose(_pelvis, hip)
	# O tronco continua com a pose da ação.
	skeleton.set_bone_global_pose(_spine, Transform3D(chest, skeleton.get_bone_global_pose(_spine).origin))
