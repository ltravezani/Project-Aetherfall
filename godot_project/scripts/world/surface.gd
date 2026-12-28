class_name Surface
extends RefCounted
## Materiais com textura das peças montadas por código: latão, ferro, metal polido, pedra, madeira, placas, tijolo e grade.
## As texturas (material_maker/ e scripts/preparar_materiais.py) são quase sem cor; quem dá o tom é cada peça. A projeção é pelos três
## lados, porque essas malhas não têm mapa de textura, e fica presa à peça: a mancha gira junto com a engrenagem.

const TEXTURES := "res://assets/textures/superficies/%s.jpg"
const RELIEFS := "res://assets/textures/superficies/%s_relevo.jpg"
## Quanto clarear o tom para compensar o que a textura escurece, e repetições por metro.
const KINDS := {
	"latao": [1.5, 0.5], "ferro": [1.65, 0.5], "pedra": [1.55, 0.42], "madeira": [1.7, 0.8], "placas": [1.6, 0.6],
	"tijolo": [1.9, 0.4], "grade": [1.8, 0.8], "rocha": [1.7, 0.3], "piso": [1.6, 0.45], "polido": [1.3, 1.1],
}

static var _made: Dictionary[String, StandardMaterial3D] = {}


## Metal gasto. Os tons quentes criam zinabre; os frios, ferrugem.
static func metal(color: Color) -> StandardMaterial3D:
	return create("latao" if color.r > color.b + 0.15 else "ferro", color)


## Metal cuidado, só com riscos: o que o herói veste e monta.
static func polished(color: Color) -> StandardMaterial3D:
	return create("polido", color)


static func stone(color: Color, scale := 1.0) -> StandardMaterial3D:
	return create("pedra", color, scale)


static func wood(color: Color, scale := 1.0) -> StandardMaterial3D:
	return create("madeira", color, scale)


## Material pronto, um só para cada tipo, tom e tamanho. "scale" acima de 1 deixa o desenho menor.
static func create(kind: String, color: Color, scale := 1.0) -> StandardMaterial3D:
	var key := "%s %s %s" % [kind, color.to_html(), scale]
	if _made.has(key):
		return _made[key]
	var material := StandardMaterial3D.new()
	var gain: float = KINDS[kind][0]
	material.albedo_color = Color(color.r * gain, color.g * gain, color.b * gain, color.a)
	material.albedo_texture = load(TEXTURES % kind)
	material.normal_enabled = true
	material.normal_texture = load(RELIEFS % kind)
	material.normal_scale = 0.7
	material.uv1_triplanar = true
	material.uv1_triplanar_sharpness = 4.0
	material.uv1_scale = Vector3.ONE * float(KINDS[kind][1]) * scale
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	if kind in ["latao", "ferro", "polido", "placas", "grade"]:
		material.metallic = 0.45
		material.roughness = 0.45
		material.rim_enabled = true
		material.rim = 0.5
		material.rim_tint = 0.6
	else:
		material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		material.roughness = 0.9
	_made[key] = material
	return material
