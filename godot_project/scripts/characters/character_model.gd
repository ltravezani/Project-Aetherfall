class_name CharacterModel
extends Node3D
## Monta um personagem a partir de peças que usam o mesmo esqueleto (Quaternius),
## aplica o shader semi-anime e toca as animações.

const TOON_SHADER := preload("res://assets/shaders/semi_anime_toon.gdshader")
const BLEND_TIME := 0.15
const HIP_BONE := "pelvis"
## Altura do quadril do corpo para o qual as animações foram feitas.
const HUMAN_HIP_HEIGHT := 0.958

## Cena com o traje. O esqueleto dela é usado por todas as peças.
@export var outfit: PackedScene
## Cabeça, cabelo e outros itens presos ao mesmo esqueleto.
@export var parts: Array[PackedScene] = []
## Cena importada que contém as animações.
@export var animation_source: PackedScene
## Multiplica a cor do traje.
@export var outfit_tint := Color.WHITE
## Quanto o traje perde a cor da textura e fica pálido, como coberto de geada.
@export_range(0.0, 1.0) var outfit_frost := 0.0
## Cor de cabelo, barba e sobrancelhas (a textura original é cinza).
@export var hair_color := Color("#3a2416")
## Multiplica a cor da cabeça e das outras peças (pele dos goblins).
@export var parts_tint := Color.WHITE
## Brilho próprio, como o das criaturas da Cripta. O clarão de quem é atingido volta para ele.
@export var glow_color := Color.WHITE
@export_range(0.0, 1.0) var glow := 0.0

var skeleton: Skeleton3D
var animation_player: AnimationPlayer
## Tamanho das pernas em relação às humanas.
var hip_scale := 1.0

## Animações já convertidas, compartilhadas por todos os personagens.
static var _libraries: Dictionary[String, AnimationLibrary] = {}


func _ready() -> void:
	var body := outfit.instantiate()
	add_child(body)
	skeleton = _find_skeleton(body)
	for mesh: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		_apply_toon(mesh, outfit_tint, outfit_frost)
	for part in parts:
		_attach_part(part)
	_setup_animations()
	if glow > 0.0:
		set_flash(0.0)
	# Espera o herói pôr a silhueta dele e os outros receberem as armas.
	_dress.call_deferred()


func _dress() -> void:
	Outline.dress(self)


func play(animation: StringName, speed := 1.0) -> void:
	animation_player.play(animation, BLEND_TIME, speed)


## Prende um objeto a um osso, como a espada na mão direita ("hand_r").
func attach_to_bone(item: Node3D, bone: String) -> void:
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	attachment.add_child(item)


## Clarão dos personagens atingidos, de 0 a 1.
func set_flash(amount: float) -> void:
	for mesh: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.get_surface_override_material_count():
			var toon := mesh.get_surface_override_material(surface) as ShaderMaterial
			if toon != null:
				toon.set_shader_parameter("upgrade_glow_color", glow_color.lerp(Color.WHITE, amount))
				toon.set_shader_parameter("upgrade_glow_intensity", maxf(glow, amount))


func _attach_part(part: PackedScene) -> void:
	var source := part.instantiate()
	for mesh: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
		mesh.owner = null
		mesh.reparent(skeleton, false)
		mesh.skeleton = NodePath("..")
		_apply_toon(mesh, parts_tint)
	source.free()


func _apply_toon(mesh: MeshInstance3D, tint: Color, frost := 0.0) -> void:
	for surface in mesh.mesh.get_surface_count():
		var original := mesh.mesh.surface_get_material(surface) as BaseMaterial3D
		var toon := ShaderMaterial.new()
		toon.shader = TOON_SHADER
		if frost > 0.0:
			toon.set_shader_parameter("frost", frost)
		if original != null:
			var is_hair := original.resource_name.begins_with("MI_Hair")
			toon.set_shader_parameter("albedo_color", original.albedo_color * (hair_color if is_hair else tint))
			toon.set_shader_parameter("albedo_texture", original.albedo_texture)
		mesh.set_surface_override_material(surface, toon)


func _setup_animations() -> void:
	hip_scale = _hip_scale()
	var key := "%s|%.2f" % [animation_source.resource_path, hip_scale]
	if not _libraries.has(key):
		_libraries[key] = _convert_animations()
	animation_player = AnimationPlayer.new()
	add_child(animation_player)
	animation_player.root_node = animation_player.get_path_to(skeleton)
	animation_player.add_animation_library("", _libraries[key])


## Criaturas de pernas mais curtas usam as mesmas animações, com a altura do quadril proporcional.
## Entre os humanos a diferença é pequena e não precisa de ajuste.
func _hip_scale() -> float:
	var hip := skeleton.find_bone(HIP_BONE)
	var ratio := skeleton.get_bone_rest(hip).origin.length() / HUMAN_HIP_HEIGHT if hip >= 0 else 1.0
	return ratio if absf(ratio - 1.0) > 0.1 else 1.0


## As trilhas apontam para o esqueleto do arquivo de animações; aqui elas passam a apontar para o nosso.
func _convert_animations() -> AnimationLibrary:
	var source := animation_source.instantiate()
	var source_player: AnimationPlayer = source.find_children("*", "AnimationPlayer", true, false)[0]
	var library := AnimationLibrary.new()
	for animation_name in source_player.get_animation_list():
		var animation: Animation = source_player.get_animation(animation_name).duplicate(true)
		for track in animation.get_track_count():
			var bone := animation.track_get_path(track).get_concatenated_subnames()
			animation.track_set_path(track, NodePath(".:%s" % bone))
			if hip_scale != 1.0 and bone == HIP_BONE and animation.track_get_type(track) == Animation.TYPE_POSITION_3D:
				for key in animation.track_get_key_count(track):
					animation.track_set_key_value(track, key, animation.track_get_key_value(track, key) * hip_scale)
		library.add_animation(animation_name, animation)
	source.free()
	return library


func _find_skeleton(node: Node) -> Skeleton3D:
	return node.find_children("*", "Skeleton3D", true, false)[0]
