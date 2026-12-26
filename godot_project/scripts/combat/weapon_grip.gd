class_name WeaponGrip
extends SkeletonModifier3D
## Faz a mão segurar a arma de verdade: fecha os dedos, mantém o cajado em pé e puxa a corda do arco.
## Roda depois da animação. No esqueleto do Quaternius, +Y da mão segue os dedos, +Z aponta para o lado do
## polegar e a palma fica em -X na mão direita e em +X na esquerda. O personagem olha para +Z.

enum Style { SWORD, STAFF, BOW }

const STYLES: Dictionary[String, Style] = {
	"blade_vanguard": Style.SWORD, "rune_gunblade": Style.SWORD,
	"aether_arcanist": Style.STAFF, "sylvan_ranger": Style.BOW,
}
## Quanto cada falange dobra, em radianos.
const CURL: Array[float] = [1.15, 1.5, 0.95]
const FINGERS: PackedStringArray = ["index", "middle", "ring", "pinky"]
## Quanto a lâmina se inclina para a frente dos dedos em cada animação: em repouso, a ponta desce.
const LEANS: Dictionary[StringName, float] = {&"Idle": 1.0, &"Walk": 1.0, &"Idle_Talking": 1.0, &"Sword_Idle": 0.2, &"Sword_Attack": 0.35, &"Jog_Fwd": 0.7}
const DEFAULT_LEAN := 0.5
## O braço do cajado repete a pose de quem segura uma tocha, menos nestas animações.
const TORCH_POSE := "Idle_Torch"
const TORCH_ARM: Dictionary[String, float] = {"upperarm_l": 0.45, "lowerarm_l": 0.95}
const FREE_ARM: Array[StringName] = [&"Roll", &"Death01", &"Jump", &"Spell_Simple_Shoot"]
const LOOSE_HAND: Array[StringName] = [&"Roll", &"Death01"]
const BOW_SHOT := &"Pistol_Shoot"
## Momento do disparo dentro da animação, de 0 a 1.
const RELEASE := 0.27
const PULL := 0.34

var style := Style.SWORD
## Magia de área: o cajado sobe acima da cabeça antes de descer.
var high := false

var _side := "r"
var _character: CharacterModel
var _weapon: WeaponVisual
var _hold: Node3D
var _lean := DEFAULT_LEAN
var _arm_weight := 1.0
var _aim_weight := 0.0
## [osso, rotação com a mão fechada]
var _fingers: Array[Array] = []
## [osso, rotação na pose da tocha, peso]
var _torch: Array[Array] = []


## Prende "item" na mão certa, já com a pegada do estilo.
static func equip(character: CharacterModel, item: Node3D, new_style := Style.SWORD) -> WeaponGrip:
	var grip := WeaponGrip.new()
	grip.style = new_style
	grip._side = "r" if new_style == Style.SWORD else "l"
	grip._character = character
	grip._weapon = item as WeaponVisual
	grip._hold = Node3D.new()
	grip._hold.add_child(item)
	character.attach_to_bone(grip._hold, "hand_" + grip._side)
	character.skeleton.add_child(grip)
	grip._prepare()
	return grip


## Posição da arma na mão. "lean" inclina a ponta; "slide" escorrega a pegada para cima do cabo.
static func hold(side: String, lean := 0.2, slide := 0.0) -> Transform3D:
	var palm := -1.0 if side == "r" else 1.0
	var up := Vector3(0.0, sin(lean), cos(lean))
	var edge := Vector3(0.0, cos(lean), -sin(lean))
	return Transform3D(Basis(edge, up, edge.cross(up)), Vector3(palm * 0.036, 0.082, 0.0) - up * slide)


func _prepare() -> void:
	var skeleton := _character.skeleton
	var turn := 1.0 if _side == "r" else -1.0
	for finger in FINGERS:
		var axis := Vector3.BACK
		for i in 3:
			var bone := skeleton.find_bone("%s_0%d_%s" % [finger, i + 1, _side])
			if bone < 0:
				break
			var rest := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
			_fingers.append([bone, Quaternion(axis, CURL[i] * turn) * rest])
			axis = rest.inverse() * axis
	match style:
		Style.SWORD:
			_hold.transform = hold(_side, _lean)
		Style.STAFF:
			_hold.transform = hold(_side, 0.0, 0.22)
			var torch := _character.animation_player.get_animation(TORCH_POSE)
			for bone_name in TORCH_ARM:
				var track := torch.find_track(NodePath(".:" + bone_name), Animation.TYPE_ROTATION_3D)
				if track >= 0:
					_torch.append([skeleton.find_bone(bone_name), torch.rotation_track_interpolate(track, 0.0), TORCH_ARM[bone_name]])
		Style.BOW:
			_hold.transform = hold(_side, 0.15) * Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3.ZERO)


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	var player := _character.animation_player
	var animation := StringName(player.current_animation)
	for finger in _fingers:
		skeleton.set_bone_pose_rotation(finger[0], finger[1])
	match style:
		Style.SWORD:
			_lean = lerpf(_lean, LEANS.get(animation, DEFAULT_LEAN), 1.0 - exp(-14.0 * delta))
			_hold.transform = hold(_side, _lean)
		Style.STAFF:
			_arm_weight = move_toward(_arm_weight, 0.0 if animation in FREE_ARM else 1.0, delta * 7.0)
			for arm in _torch:
				var bone: int = arm[0]
				skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(arm[1], arm[2] * _arm_weight))
			var casting := animation == &"Spell_Simple_Shoot"
			_aim_weight = move_toward(_aim_weight, 0.0 if animation in LOOSE_HAND else 1.0, delta * 7.0)
			var tilt := Vector3(0.12, 1.0, 0.1)
			if casting:
				var progress := player.current_animation_position / maxf(player.current_animation_length, 0.01)
				# Ergue o cajado, aponta com força e volta devagar.
				var push := smoothstep(0.22, 0.42, progress)
				var weight := smoothstep(0.0, 0.16, progress) * (1.0 - smoothstep(0.75, 1.0, progress))
				var raised := Vector3(0.24, 0.42, 0.16) if high else Vector3(0.3, 0.12, 0.0)
				var aimed := Vector3(0.16, 0.02, 0.5) if high else Vector3(0.12, 0.0, 0.6)
				_twist(skeleton, "spine_02", lerpf(0.35, -0.4, push) * weight)
				var chest := skeleton.get_bone_global_pose(skeleton.find_bone("neck_01")).origin
				_reach(skeleton, "l", chest + raised.lerp(aimed, push), Vector3(0.9, -0.3, -0.2), weight)
				tilt = tilt.lerp(Vector3(0.0, 1.0, lerpf(-0.45, 0.9, push)), weight)
			_turn_hand(skeleton, "l", tilt, _aim_weight)
		Style.BOW:
			_draw_bow(skeleton, delta, animation, player.current_animation_position / maxf(player.current_animation_length, 0.01) if player.is_playing() else 1.0)


## Tronco de lado, arco à frente e a mão direita na corda até o disparo.
func _draw_bow(skeleton: Skeleton3D, delta: float, animation: StringName, progress: float) -> void:
	var shooting := animation == BOW_SHOT
	_aim_weight = move_toward(_aim_weight, 1.0 if shooting or animation == &"Spell_Simple_Shoot" else 0.0, delta * (16.0 if shooting else 6.0))
	var pull := 0.0
	if _aim_weight > 0.0:
		if shooting:
			_twist(skeleton, "spine_01", -0.75 * _aim_weight)
			_twist(skeleton, "neck_01", 0.7 * _aim_weight)
			var chest := skeleton.get_bone_global_pose(skeleton.find_bone("neck_01")).origin
			_reach(skeleton, "l", chest + Vector3(0.1, -0.06, 0.62), Vector3(0.6, -0.6, 0.0), _aim_weight)
		_turn_hand(skeleton, "l", Vector3(-0.12, 1.0, 0.0), _aim_weight)
		if shooting:
			var hand := skeleton.get_bone_global_pose(skeleton.find_bone("hand_l"))
			pull = PULL * clampf(progress / (RELEASE * 0.75), 0.0, 1.0) if progress < RELEASE else 0.0
			var nock := hand * _hold.transform * Vector3(0.0, 0.0, WeaponVisual.STRING_REST + (pull if progress < RELEASE else PULL * 1.15))
			# Depois do disparo a mão volta devagar para o lado do corpo.
			var weight := _aim_weight * (1.0 - smoothstep(0.55, 0.95, progress))
			_reach(skeleton, "r", nock - Vector3(0.0, 0.0, 0.1), Vector3(-0.8, 0.1, -0.6), weight)
			_turn_hand(skeleton, "r", Vector3.UP, weight)
	if _weapon != null:
		_weapon.pull_string(pull)


func _twist(skeleton: Skeleton3D, bone_name: String, angle: float) -> void:
	var bone := skeleton.find_bone(bone_name)
	var pose := skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(Vector3.UP, angle) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)


## Vira a mão para o polegar apontar para "up", com os dedos seguindo o antebraço.
func _turn_hand(skeleton: Skeleton3D, side: String, up: Vector3, weight: float) -> void:
	var bone := skeleton.find_bone("hand_" + side)
	var pose := skeleton.get_bone_global_pose(bone)
	var forearm := pose.origin - skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone)).origin
	var thumb := up.normalized()
	var fingers := (forearm - thumb * forearm.dot(thumb)).normalized()
	if weight <= 0.0 or fingers == Vector3.ZERO:
		return
	pose.basis = pose.basis.orthonormalized().slerp(Basis(fingers.cross(thumb), fingers, thumb), weight)
	skeleton.set_bone_global_pose(bone, pose)


## Leva a mão até "target" dobrando o cotovelo para o lado de "pole".
func _reach(skeleton: Skeleton3D, side: String, target: Vector3, pole: Vector3, weight: float) -> void:
	if weight <= 0.0:
		return
	var upper := skeleton.find_bone("upperarm_" + side)
	var lower := skeleton.find_bone("lowerarm_" + side)
	var hand := skeleton.find_bone("hand_" + side)
	var shoulder := skeleton.get_bone_global_pose(upper).origin
	var elbow := skeleton.get_bone_global_pose(lower).origin
	var wrist := skeleton.get_bone_global_pose(hand).origin
	var first := shoulder.distance_to(elbow)
	var second := elbow.distance_to(wrist)
	var way := wrist.lerp(target, weight) - shoulder
	var length := clampf(way.length(), absf(first - second) + 0.01, first + second - 0.005)
	way = way.normalized()
	var side_way := (pole - way * pole.dot(way)).normalized()
	var along := (first * first - second * second + length * length) / (2.0 * length)
	var bent := shoulder + way * along + side_way * sqrt(maxf(0.0, first * first - along * along))
	_point(skeleton, upper, elbow - shoulder, bent - shoulder, weight)
	elbow = skeleton.get_bone_global_pose(lower).origin
	_point(skeleton, lower, skeleton.get_bone_global_pose(hand).origin - elbow, shoulder + way * length - elbow, weight)


func _point(skeleton: Skeleton3D, bone: int, from: Vector3, to: Vector3, weight: float) -> void:
	var pose := skeleton.get_bone_global_pose(bone)
	var turn := Quaternion(from.normalized(), to.normalized())
	pose.basis = Basis(Quaternion.IDENTITY.slerp(turn, clampf(weight * 1.5, 0.0, 1.0))) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)
