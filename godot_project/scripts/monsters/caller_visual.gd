extends MonsterVisual
## Ossomante da Fundição: o esqueleto mago do KayKit, esticado e escurecido, com óculos de latão,
## uma engrenagem no chapéu e um cajado com brasa.

const RUN_SPEED := 4.0
const EMBER := Color("#ff7a2a")
const GLOW := 0.04
const TINT := Color(0.62, 0.53, 0.45)
## O modelo é baixo e cabeçudo: aqui ele fica mais alto e estreito, com a cabeça menor e os braços do tamanho certo.
const BODY_SCALE := Vector3(0.66, 0.92, 0.66)
const BONE_SCALES: Dictionary[String, Vector3] = {
	"head": Vector3(0.84, 0.62, 0.84), "upperarm.l": Vector3(1.0, 1.25, 1.0), "upperarm.r": Vector3(1.0, 1.25, 1.0),
}

static var _library: AnimationLibrary
static var _meshes: Dictionary[String, ArrayMesh] = {}

var _busy := false
var _materials: Array[ShaderMaterial] = []
var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _orb: MeshInstance3D


func _ready() -> void:
	$Body.scale = BODY_SCALE
	_player = $Body.find_children("*", "AnimationPlayer", true, false)[0]
	_skeleton = $Body.find_children("*", "Skeleton3D", true, false)[0]
	if _library == null:
		_library = _loop_animations()
	_player.add_animation_library("mago", _library)
	for mesh: MeshInstance3D in _skeleton.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var original := mesh.mesh.surface_get_material(surface) as BaseMaterial3D
			if original.resource_name == "Glow":
				mesh.set_surface_override_material(surface, MeshKit.matte(EMBER, 2.2))
				continue
			var toon := ShaderMaterial.new()
			toon.shader = CharacterModel.TOON_SHADER
			toon.set_shader_parameter("albedo_color", TINT)
			toon.set_shader_parameter("albedo_texture", original.albedo_texture)
			mesh.set_surface_override_material(surface, toon)
			_materials.append(toon)
	var shape := BoneShape.new()
	shape.scales = BONE_SCALES
	_skeleton.add_child(shape)
	if _meshes.is_empty():
		_make_meshes()
	_add_gear()
	_set_glow(EMBER, GLOW)
	_play("Idle_Combat")
	_player.seek(randf())


func set_motion(speed: float) -> void:
	if _busy:
		return
	if speed < 0.2:
		_play("Idle_Combat")
	elif speed < 2.4:
		_play("Walking_D_Skeletons", maxf(0.6, speed / 1.3))
	else:
		_play("Running_C", speed / RUN_SPEED)


func wind_up(duration: float) -> void:
	_cast("Spellcast_Shoot", 0.5, duration)


## Ergue o cajado para levantar os ossos do chão.
func raise_up(duration: float) -> void:
	_cast("Spellcast_Raise", 0.6, duration)
	_orb.create_tween().tween_property(_orb, "scale", Vector3.ONE * 2.0, duration)


func strike() -> void:
	Sfx.play("fire", self, -12.0)
	_orb.create_tween().tween_property(_orb, "scale", Vector3.ONE, 0.3)
	create_tween().tween_callback(func() -> void: _busy = false).set_delay(0.5)


func set_stunned(stunned: bool) -> void:
	_busy = stunned
	_orb.scale = Vector3.ONE
	if stunned:
		_play("Hit_B", 0.6)


func flash() -> void:
	_set_glow(Color.WHITE, 0.8)
	create_tween().tween_callback(_set_glow.bind(EMBER, GLOW)).set_delay(0.09)


func die() -> float:
	_busy = true
	_play("Death_C_Skeletons", 1.2)
	_orb.create_tween().tween_property(_orb, "scale", Vector3.ONE * 0.05, 0.5)
	return 2.2


func _cast(animation: String, strike_point: float, duration: float) -> void:
	_busy = true
	_player.stop(true)
	_play(animation, _player.get_animation("mago/" + animation).length * strike_point / duration)


func _play(animation: String, speed := 1.0) -> void:
	_player.play("mago/" + animation, 0.12, speed)


func _set_glow(color: Color, amount: float) -> void:
	for material in _materials:
		material.set_shader_parameter("upgrade_glow_color", color)
		material.set_shader_parameter("upgrade_glow_intensity", amount)


func _loop_animations() -> AnimationLibrary:
	var library := AnimationLibrary.new()
	for original in _player.get_animation_list():
		var animation: Animation = _player.get_animation(original).duplicate()
		animation.loop_mode = Animation.LOOP_LINEAR if original in ["Idle_Combat", "Walking_D_Skeletons", "Running_C"] else Animation.LOOP_NONE
		library.add_animation(original, animation)
	return library


func _add_gear() -> void:
	var brass := Steampunk.metal_material(Steampunk.BRASS)
	var iron := Steampunk.metal_material(Steampunk.IRON)
	var light := MeshKit.matte(EMBER, 2.2)
	var hand := _hold("handslot.r")
	_part(hand, _meshes["shaft"], iron)
	_part(hand, _meshes["claw"], brass)
	var wheel := _part(hand, Steampunk.gear_mesh(0.24, 12, 0.05), brass)
	wheel.position.y = 1.3
	_orb = _part(hand, _meshes["orb"], light)
	_orb.position.y = 1.3
	var head := _hold("head")
	for side: float in [-1.0, 1.0]:
		var rim := _part(head, _meshes["rim"], brass)
		rim.position = Vector3(side * 0.2, 0.42, 0.5)
	var crest := _part(head, Steampunk.gear_mesh(0.2, 10, 0.06), brass)
	crest.position = Vector3(0.3, 0.92, 0.42)
	crest.rotation = Vector3(-0.35, 0.5, 0.2)


func _hold(bone: String) -> BoneAttachment3D:
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = bone
	_skeleton.add_child(attachment)
	return attachment


func _part(parent: Node3D, mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	parent.add_child(node)
	return node


static func _make_meshes() -> void:
	var shaft := MeshKit.begin()
	MeshKit.tube(shaft, [Vector3(0, -0.75, 0), Vector3(0, 1.08, 0)], [0.035, 0.035], 7)
	_meshes["shaft"] = shaft.commit()
	var claw := MeshKit.begin()
	MeshKit.lathe(claw, [Vector2(0.04, 0.98), Vector2(0.1, 1.04), Vector2(0.05, 1.12)], 8)
	MeshKit.lathe(claw, [Vector2(0.03, -0.8), Vector2(0.07, -0.72), Vector2(0.03, -0.62)], 8)
	_meshes["claw"] = claw.commit()
	var orb := MeshKit.begin()
	MeshKit.lathe(orb, [Vector2(0.0, -0.14), Vector2(0.1, -0.09), Vector2(0.14, 0.0), Vector2(0.1, 0.09), Vector2(0.0, 0.14)], 10)
	_meshes["orb"] = orb.commit()
	var rim := MeshKit.begin()
	MeshKit.hoop(rim, Vector3.ZERO, 0.17, 0.035, 0.0, TAU, Basis(Vector3.RIGHT, PI / 2.0))
	_meshes["rim"] = rim.commit()


## Muda o tamanho de alguns ossos depois da animação de cada quadro.
class BoneShape extends SkeletonModifier3D:
	var scales: Dictionary[String, Vector3] = {}

	func _process_modification_with_delta(_delta: float) -> void:
		var skeleton := get_skeleton()
		for bone in scales:
			skeleton.set_bone_pose_scale(skeleton.find_bone(bone), scales[bone])
