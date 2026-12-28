class_name Outline
extends RefCounted
## Contorno escuro nos personagens e nos monstros, ligado em Esc, Vídeo.
## Vai por cima de cada malha (material_overlay), sem tocar nos materiais do jogo. Desligado, não custa nada.

const LOOK: ShaderMaterial = preload("res://assets/shaders/outline.tres")
## O herói já usa a silhueta de quando algo o cobre; nele, o contorno entra como segundo passe dela.
const HERO_LOOK: ShaderMaterial = preload("res://assets/shaders/hidden_hero.tres")
const TOON := preload("res://assets/shaders/semi_anime_toon.gdshader")
const ETHEREAL := preload("res://assets/shaders/ethereal_toon.gdshader")
const FUR := preload("res://assets/shaders/luma_fur.gdshader")
const GROUP := "outlined"
## Peças etéreas mais brilhantes que isto são fogo ou magia, e ficam sem contorno.
const MOST_GLOW := 1.0


static func is_on() -> bool:
	return GraphicsQuality.options["outline"]


## Marca "root" para receber o contorno agora e sempre que a opção mudar.
static func dress(root: Node3D) -> void:
	root.add_to_group(GROUP)
	if is_on():
		update(root)


static func refresh(tree: SceneTree) -> void:
	HERO_LOOK.set_next_pass(LOOK if is_on() else null)
	for root in tree.get_nodes_in_group(GROUP):
		update(root)


static func update(root: Node) -> void:
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if (mesh.material_overlay == null or mesh.material_overlay == LOOK) and _is_solid(mesh):
			mesh.material_overlay = overlay()


## O que uma malha comum usa por cima quando nada a está destacando.
static func overlay() -> Material:
	return LOOK if is_on() else null


static func _is_solid(mesh: MeshInstance3D) -> bool:
	if mesh.mesh == null or mesh.mesh.get_surface_count() == 0:
		return false
	var material := mesh.get_active_material(0)
	if material is ShaderMaterial:
		return material.shader in [TOON, FUR] or material.shader == ETHEREAL and float(material.get_shader_parameter("glow")) < MOST_GLOW
	return material is BaseMaterial3D and material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and material.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED
