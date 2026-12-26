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

## Bastião de Valen: cidade industrial ao anoitecer, com fuligem na pedra e folhas de outono.
const VALEN := {
	"vegetation": Color(0.95, 0.52, 0.5),
	"ground": {"grama": Color(0.86, 0.62, 0.72), "terra": Color(0.68, 0.7, 0.76), "calcamento": Color(0.66, 0.69, 0.78), "rocha": Color(0.66, 0.68, 0.78)},
	"materials": {
		"leaves": Color(0.95, 0.7, 0.42), "leaves_normal_tree": Color(1.0, 0.6, 0.3), "leaves_pine": Color(0.75, 0.78, 0.7),
		"leaves_twisted_tree": Color(0.95, 0.55, 0.3), "flowers": Color(0.8, 0.6, 0.62),
		"plaster": Color(0.56, 0.5, 0.45), "round_tiles": Color(0.6, 0.62, 0.72), "uneven_brick": Color(0.68, 0.66, 0.7), "brick": Color(0.68, 0.6, 0.6),
		"wood_trim": Color(0.82, 0.8, 0.8), "wood_trim_wear": Color(0.82, 0.8, 0.8), "rocks": Color(0.85, 0.85, 0.92), "rock_trim": Color(0.75, 0.75, 0.82),
		"trim_props": Color(0.85, 0.82, 0.8), "trim_props_vertex": Color(0.85, 0.82, 0.8), "trim_furniture": Color(0.85, 0.82, 0.8), "trim_cloth": Color(0.8, 0.75, 0.75),
	},
}


## Bosque de Sylvara: noite azul-esverdeada, folhas frias e chão úmido, para os brilhos se destacarem.
const SYLVARA := {
	"vegetation": Color(0.58, 0.6, 0.85),
	"ground": {"grama": Color(0.66, 0.56, 0.82), "terra": Color(0.52, 0.55, 0.66), "calcamento": Color(0.52, 0.62, 0.72), "rocha": Color(0.5, 0.58, 0.72)},
	"materials": {
		"leaves": Color(0.42, 0.5, 0.72), "leaves_normal_tree": Color(0.4, 0.58, 0.72), "leaves_pine": Color(0.5, 0.72, 0.85),
		"leaves_twisted_tree": Color(0.6, 0.6, 0.9), "flowers": Color(0.8, 0.72, 0.95),
		"plaster": Color(0.5, 0.52, 0.55), "round_tiles": Color(0.5, 0.6, 0.72), "uneven_brick": Color(0.6, 0.66, 0.75), "brick": Color(0.6, 0.64, 0.72),
		"wood_trim": Color(0.72, 0.74, 0.8), "wood_trim_wear": Color(0.72, 0.74, 0.8), "rocks": Color(0.62, 0.72, 0.85), "rock_trim": Color(0.6, 0.68, 0.8),
		"trim_props": Color(0.8, 0.8, 0.84), "trim_props_vertex": Color(0.8, 0.8, 0.84), "trim_furniture": Color(0.8, 0.8, 0.84), "trim_cloth": Color(0.75, 0.78, 0.82),
	},
}


## Cidadela de Gelo Eterno: neve azulada ao anoitecer, contra o laranja dos braseiros.
const FROSTSPIRE := {
	"vegetation": Color(1.3, 1.5, 2.0),
	"ground": {"grama": Color(0.86, 0.92, 1.0), "terra": Color(0.72, 0.74, 0.86), "calcamento": Color(0.66, 0.74, 0.88), "rocha": Color(0.62, 0.7, 0.86)},
	"leaf_snow": 0.6,
	"snow": {"grama": 1.0, "terra": 0.55, "calcamento": 0.3, "rocha": 0.55},
	"materials": {
		"leaves": Color(1.0, 1.3, 1.7), "leaves_normal_tree": Color(1.0, 1.3, 1.7), "leaves_pine": Color(1.0, 1.35, 1.75),
		"leaves_twisted_tree": Color(1.0, 1.2, 1.6), "flowers": Color(0.8, 0.9, 1.2),
		"plaster": Color(0.6, 0.66, 0.76), "round_tiles": Color(0.55, 0.8, 1.25), "uneven_brick": Color(0.62, 0.7, 0.82), "brick": Color(0.6, 0.68, 0.8),
		"wood_trim": Color(0.62, 0.64, 0.74), "wood_trim_wear": Color(0.62, 0.64, 0.74), "rocks": Color(0.95, 1.1, 1.35), "rock_trim": Color(0.66, 0.76, 0.9),
		"trim_props": Color(0.76, 0.78, 0.86), "trim_props_vertex": Color(0.76, 0.78, 0.86), "trim_furniture": Color(0.76, 0.78, 0.86), "trim_cloth": Color(0.72, 0.78, 0.9),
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
	light.light_color = Color(1.0, 0.86, 0.68)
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
