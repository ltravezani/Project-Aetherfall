class_name MapLook
extends RefCounted
## Clima visual de cada mapa: tons da vegetação, do chão e das construções, e a moldura escura da tela.
## Os materiais são compartilhados entre os mapas, então cada mapa define todos os tons ao abrir.

const MATERIALS := "res://assets/environment/materials/%s.tres"
const VEGETATION := preload("res://assets/terrain/vegetacao.tres")
const VIGNETTE := preload("res://assets/shaders/vignette.gdshader")
const LEAVES: PackedStringArray = ["leaves", "leaves_normal_tree", "leaves_pine", "leaves_twisted_tree", "flowers"]

## Texturas do chão na ordem de assets/terrain/terrain_assets.tres.
const GROUND: PackedStringArray = ["grama", "terra", "calcamento", "rocha"]

## Bastião de Valen: cidade industrial no pôr do sol, com pedra violeta e árvores carmim.
const VALEN := {
	"vegetation": Color(0.5, 0.62, 0.86),
	"ground": {"grama": Color(0.6, 0.6, 1.0), "terra": Color(0.6, 0.64, 0.84), "calcamento": Color(0.6, 0.66, 0.84), "rocha": Color(0.6, 0.62, 0.82)},
	"materials": {
		"leaves": Color(1.0, 0.42, 1.5), "leaves_normal_tree": Color(1.0, 0.36, 1.5), "leaves_pine": Color(0.45, 0.72, 0.9),
		"leaves_twisted_tree": Color(0.85, 0.46, 0.78), "flowers": Color(0.6, 1.0, 1.05),
		"plaster": Color(0.56, 0.5, 0.56), "round_tiles": Color(0.56, 0.52, 0.8), "uneven_brick": Color(0.64, 0.62, 0.76), "brick": Color(0.68, 0.58, 0.66),
		"wood_trim": Color(0.82, 0.8, 0.8), "wood_trim_wear": Color(0.82, 0.8, 0.8), "rocks": Color(0.74, 0.76, 0.98), "rock_trim": Color(0.68, 0.68, 0.88),
		"trim_props": Color(0.85, 0.82, 0.8), "trim_props_vertex": Color(0.85, 0.82, 0.8), "trim_furniture": Color(0.85, 0.82, 0.8), "trim_cloth": Color(0.82, 0.68, 0.82),
	},
}


## Bosque de Sylvara: noite violeta, copas magenta e azuis, para os brilhos azul-esverdeados se destacarem.
const SYLVARA := {
	"vegetation": Color(0.48, 0.66, 0.98),
	"ground": {"grama": Color(0.5, 0.58, 0.92), "terra": Color(0.48, 0.54, 0.74), "calcamento": Color(0.5, 0.6, 0.8), "rocha": Color(0.48, 0.56, 0.8)},
	"materials": {
		"leaves": Color(0.72, 0.42, 0.86), "leaves_normal_tree": Color(0.95, 0.42, 0.7), "leaves_pine": Color(0.4, 0.78, 0.9),
		"leaves_twisted_tree": Color(0.78, 0.48, 1.0), "flowers": Color(1.0, 0.66, 1.05),
		"plaster": Color(0.5, 0.52, 0.55), "round_tiles": Color(0.56, 0.46, 0.84), "uneven_brick": Color(0.6, 0.66, 0.75), "brick": Color(0.6, 0.64, 0.72),
		"wood_trim": Color(0.72, 0.74, 0.8), "wood_trim_wear": Color(0.72, 0.74, 0.8), "rocks": Color(0.6, 0.68, 0.94), "rock_trim": Color(0.6, 0.62, 0.86),
		"trim_props": Color(0.8, 0.8, 0.84), "trim_props_vertex": Color(0.8, 0.8, 0.84), "trim_furniture": Color(0.8, 0.8, 0.84), "trim_cloth": Color(0.75, 0.78, 0.82),
	},
}


## Cidadela de Gelo Eterno: neve lilás ao anoitecer, contra o laranja dos braseiros.
const FROSTSPIRE := {
	"vegetation": Color(1.3, 1.4, 2.0),
	"ground": {"grama": Color(0.88, 0.92, 1.03), "terra": Color(0.72, 0.72, 0.9), "calcamento": Color(0.66, 0.72, 0.9), "rocha": Color(0.62, 0.68, 0.88)},
	"leaf_snow": 0.6,
	"snow": {"grama": 1.0, "terra": 0.55, "calcamento": 0.3, "rocha": 0.55},
	"materials": {
		"leaves": Color(1.4, 1.0, 1.7), "leaves_normal_tree": Color(1.4, 1.0, 1.7), "leaves_pine": Color(1.05, 1.2, 1.8),
		"leaves_twisted_tree": Color(1.35, 1.0, 1.65), "flowers": Color(0.8, 0.9, 1.2),
		"plaster": Color(0.6, 0.66, 0.76), "round_tiles": Color(0.72, 0.6, 1.25), "uneven_brick": Color(0.62, 0.7, 0.82), "brick": Color(0.6, 0.68, 0.8),
		"wood_trim": Color(0.62, 0.64, 0.74), "wood_trim_wear": Color(0.62, 0.64, 0.74), "rocks": Color(0.98, 1.06, 1.38), "rock_trim": Color(0.7, 0.74, 0.94),
		"trim_props": Color(0.76, 0.78, 0.86), "trim_props_vertex": Color(0.76, 0.78, 0.86), "trim_furniture": Color(0.76, 0.78, 0.86), "trim_cloth": Color(0.72, 0.78, 0.9),
	},
}


## Ruínas do Amanhã: pedra cinza e fuligem sob um céu partido. O tom de cada bioma vem pintado no próprio terreno.
const TOMORROW := {
	"vegetation": Color(0.42, 0.5, 0.66),
	"ground": {"grama": Color(0.5, 0.5, 0.66), "terra": Color(0.52, 0.5, 0.62), "calcamento": Color(0.6, 0.58, 0.72), "rocha": Color(0.5, 0.48, 0.64)},
	"materials": {
		"leaves": Color(0.5, 0.62, 0.8), "leaves_normal_tree": Color(0.5, 0.62, 0.8), "leaves_pine": Color(0.4, 0.55, 0.7),
		"leaves_twisted_tree": Color(0.5, 0.45, 0.7), "flowers": Color(0.5, 1.0, 1.0),
		"plaster": Color(0.46, 0.43, 0.52), "round_tiles": Color(0.46, 0.42, 0.62), "uneven_brick": Color(0.5, 0.48, 0.62), "brick": Color(0.52, 0.45, 0.55),
		"wood_trim": Color(0.62, 0.58, 0.62), "wood_trim_wear": Color(0.62, 0.58, 0.62), "rocks": Color(0.5, 0.48, 0.68), "rock_trim": Color(0.52, 0.5, 0.66),
		"trim_props": Color(0.72, 0.68, 0.7), "trim_props_vertex": Color(0.72, 0.68, 0.7), "trim_furniture": Color(0.72, 0.68, 0.7), "trim_cloth": Color(0.74, 0.6, 0.62),
	},
}


## Ysmerel: verde de manhã cedo ao norte; ao sul, o tom escuro vem pintado no terreno e na luz.
const YSMEREL := {
	"vegetation": Color(0.72, 0.86, 0.6),
	"ground": {"grama": Color(0.74, 0.84, 0.66), "terra": Color(0.9, 0.86, 0.94), "calcamento": Color(0.84, 0.86, 0.84), "rocha": Color(0.74, 0.76, 0.82)},
	"materials": {
		"leaves": Color(0.78, 0.98, 0.62), "leaves_normal_tree": Color(0.72, 0.95, 0.55), "leaves_pine": Color(0.6, 0.9, 0.7),
		"leaves_twisted_tree": Color(0.95, 0.6, 0.85), "flowers": Color(1.1, 0.95, 1.05),
		"plaster": Color(0.8, 0.8, 0.74), "round_tiles": Color(0.6, 0.82, 0.7), "uneven_brick": Color(0.78, 0.78, 0.76), "brick": Color(0.74, 0.72, 0.7),
		"wood_trim": Color(0.86, 0.82, 0.76), "wood_trim_wear": Color(0.86, 0.82, 0.76), "rocks": Color(0.76, 0.8, 0.78), "rock_trim": Color(0.74, 0.76, 0.76),
		"trim_props": Color(0.9, 0.87, 0.8), "trim_props_vertex": Color(0.9, 0.87, 0.8), "trim_furniture": Color(0.9, 0.87, 0.8), "trim_cloth": Color(0.72, 0.88, 0.8),
	},
}


static func apply(look: Dictionary, terrain: Terrain3D) -> void:
	VEGETATION.set_shader_parameter("tint", look["vegetation"])
	for material_name: String in look["materials"]:
		var material: Material = load(MATERIALS % material_name)
		var tint: Color = look["materials"][material_name]
		if material is ShaderMaterial:
			material.set_shader_parameter("tint", tint)
			material.set_shader_parameter("snow", look.get("leaf_snow", 0.0) if material_name.begins_with("leaves") else 0.0)
		else:
			(material as StandardMaterial3D).albedo_color = tint
	if terrain != null:
		var tints := PackedVector3Array()
		tints.resize(8)
		tints.fill(Vector3.ONE)
		for i in GROUND.size():
			var color: Color = look["ground"][GROUND[i]].srgb_to_linear()
			tints[i] = Vector3(color.r, color.g, color.b)
		terrain.material.set_shader_param("ground_tint", tints)
		var snow := PackedFloat32Array()
		snow.resize(8)
		for i in GROUND.size():
			snow[i] = look.get("snow", {}).get(GROUND[i], 0.0)
		terrain.material.set_shader_param("ground_snow", snow)


static func add_vignette(parent: Node) -> void:
	var layer := CanvasLayer.new()
	layer.name = "Vignette"
	layer.layer = -1
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = VIGNETTE
	rect.material = material
	layer.add_child(rect)
	parent.add_child(layer)


## Luz suave que acompanha o herói, para ele e os inimigos próximos se destacarem no escuro.
static func add_hero_light(player: Player) -> void:
	var light := OmniLight3D.new()
	light.name = "HeroLight"
	light.light_color = Color(1.0, 0.82, 0.72)
	light.light_energy = 1.35
	light.light_specular = 0.0
	light.omni_range = 9.0
	light.position = Vector3(0, 3.0, 2.2)
	player.add_child(light)


## Pedra assentada com a textura presa ao mundo, para as peças feitas por código.
static func stone_material(color: Color, scale := 0.3) -> StandardMaterial3D:
	var material: StandardMaterial3D = preload("res://assets/environment/materials/uneven_brick.tres").duplicate()
	material.albedo_color = color
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * scale
	return material
