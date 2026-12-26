extends SceneTree
## Cria em assets/environment/materials/ os materiais que todos os modelos de cenário
## compartilham. Rode antes de reimportar os modelos se mudar algum valor aqui:
##
##   godot --headless --path godot_project --script res://tools/gerar_materiais_cenario.gd

const OUTPUT := "res://assets/environment/materials"
const ENV := "res://assets/environment/"

## Nome do material no glTF -> textura.
const OPAQUE := {
	"MI_WoodTrim": "village/T_WoodTrim_BaseColor.png",
	"MI_WoodTrim_Wear": "village/T_WoodTrim_BaseColor.png",
	"MI_RockTrim": "village/T_RockTrim_BaseColor.png",
	"MI_UnevenBrick": "village/T_UnevenBrick_BaseColor.png",
	"MI_Brick": "village/T_Brick_BaseColor.png",
	"MI_Plaster": "village/T_Plaster_BaseColor.png",
	"MI_RoundTiles": "village/T_RoundTiles_BaseColor.png",
	"MI_MetalOrnaments": "village/T_MetalOrnaments_BaseColor.png",
	"MI_Trim_Furniture": "props/T_Trim_Furniture_BaseColor.png",
	"MI_Trim_Metal": "props/T_Trim_Metal_BaseColor.png",
	"MI_Trim_Metal_Vertex": "props/T_Trim_Metal_BaseColor.png",
	"MI_Trim_Props": "props/T_Trim_Props_BaseColor.png",
	"MI_Trim_Props_Vertex": "props/T_Trim_Props_BaseColor.png",
	"MI_Trim_Cloth": "props/T_Trim_Cloth_BaseColor.png",
	"MI_Page_Empty": "props/T_Page_Noise.png",
	"Bark_NormalTree": "nature/Bark_NormalTree.png",
	"Bark_DeadTree": "nature/Bark_DeadTree.png",
	"Mushrooms": "nature/Mushrooms.png",
	"Rocks": "nature/Rocks_Diffuse.png",
}

## Nome do material no glTF -> [textura, balanço, cor].
const WAVING := {
	"Leaves_NormalTree": ["nature/Leaves_NormalTree_C.png", 0.06, Color.WHITE],
	"Leaves_TwistedTree": ["nature/Leaves_NormalTree_C.png", 0.04, Color(0.86, 1.0, 0.9)],
	"Leaves_Pine": ["nature/Leaf_Pine_C.png", 0.05, Color.WHITE],
	"Leaves": ["nature/Leaves.png", 0.04, Color.WHITE],
	"Flowers": ["nature/Flowers.png", 0.04, Color.WHITE],
	"MI_Vine": ["village/T_VineLeaf_png.png", 0.01, Color(0.36, 0.63, 0.12)],
	"MI_Banner": ["props/T_Trim_Cloth_BaseColor.png", 0.05, Color.WHITE],
}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	for material_name: String in OPAQUE:
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(ENV + OPAQUE[material_name])
		material.roughness = 1.0
		material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		# O Quaternius pinta madeira, metal e tecido por vértice; sem cor, o Godot usa branco.
		material.vertex_color_use_as_albedo = true
		_save(material, material_name)
	for material_name: String in WAVING:
		var material := ShaderMaterial.new()
		material.shader = load("res://assets/shaders/leaves_wind.gdshader")
		material.set_shader_parameter("albedo_texture", load(ENV + WAVING[material_name][0]))
		material.set_shader_parameter("sway", WAVING[material_name][1])
		material.set_shader_parameter("tint", WAVING[material_name][2])
		_save(material, material_name)
	# Janelas opacas com brilho quente: mais barato que vidro e as casas parecem habitadas.
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("#6f5a3a")
	glass.emission_enabled = true
	glass.emission = Color("#ffb657")
	glass.emission_energy_multiplier = 1.5
	_save(glass, "MI_WindowGlass")
	quit()


func _save(material: Material, material_name: String) -> void:
	var path := "%s/%s.tres" % [OUTPUT, material_name.trim_prefix("MI_").to_snake_case()]
	material.resource_name = material_name
	var error := ResourceSaver.save(material, path)
	if error != OK:
		push_error("Não foi possível salvar %s (%d)" % [path, error])
