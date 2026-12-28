extends SceneTree
## Cria em assets/environment/materials/ os materiais das peças futuristas (scripts/preparar_kit_futuro.py) e os
## das formas montadas por código em gerar_construcoes_vesper.gd:
##
##   godot --headless --path godot_project --script res://tools/gerar_materiais_futuro.gd

const OUTPUT := "res://assets/environment/materials/futuro_%s.tres"
const KIT := "res://assets/environment/future/%s.jpg"

## Nome -> [textura do kit, tom, metal, cor da luz].
const KIT_LOOKS := {
	"ferro": ["ferro", Color("#8d87aa"), 0.12, Color("#a96bff")],
	"aco": ["aco", Color("#9690ae"), 0.15, Color("#ffb257")],
	"latao": ["latao", Color("#b9824c"), 0.3, Color.BLACK],
	"escuro": ["latao", Color("#4c465e"), 0.1, Color.BLACK],
	"painel": ["painel", Color("#b9a8c8"), 0.0, Color.BLACK],
}
## Formas por código -> [tipo em Surface, tom, tamanho do desenho].
const SHAPES := {
	"chapa": ["ferro", Color("#4b4663"), 0.45], "ferrugem": ["ferro", Color("#6e4a42"), 0.6], "bronze": ["latao", Color("#a8743f"), 0.7],
	"cobre": ["latao", Color("#8a4433"), 0.7], "pedra": ["pedra", Color("#665f7b"), 0.8], "tijolo": ["tijolo", Color("#5e4a5c"), 0.8],
	"piso": ["piso", Color("#6f6a86"), 0.7], "grade": ["grade", Color("#4f4a60"), 0.8], "livro": ["madeira", Color("#6a4a5e"), 0.9], "lona": ["rocha", Color("#7d6252"), 0.9],
}
## Luzes -> [cor, força].
const LIGHTS := {"luz": [Color("#ffc27a"), 1.6], "brasa": [Color("#ff7a2a"), 2.0], "seiva": [Color("#5cf2d6"), 1.5], "hora": [Color("#8fb8ff"), 1.6], "violeta": [Color("#a96bff"), 1.7]}


func _initialize() -> void:
	for id: String in KIT_LOOKS:
		var look: Array = KIT_LOOKS[id]
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(KIT % look[0])
		material.albedo_color = look[1]
		material.normal_enabled = true
		material.normal_texture = load(KIT % (look[0] + "_relevo"))
		material.metallic = look[2]
		material.roughness = 0.55
		material.metallic_specular = 0.4
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		if look[3] != Color.BLACK:
			material.emission_enabled = true
			material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			material.emission = look[3]
			material.emission_texture = load(KIT % (look[0] + "_luz"))
			material.emission_energy_multiplier = 1.8
		_save(material, id)
	for id: String in SHAPES:
		var shape: Array = SHAPES[id]
		_save(Surface.create(shape[0], shape[1], shape[2]).duplicate(), id)
	for id: String in LIGHTS:
		_save(MeshKit.matte(LIGHTS[id][0], LIGHTS[id][1]).duplicate(), id)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.36, 0.86, 0.84, 0.34)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.roughness = 0.12
	glass.metallic_specular = 0.8
	glass.emission_enabled = true
	glass.emission = Color("#1f8f88")
	glass.emission_energy_multiplier = 0.35
	glass.rim_enabled = true
	glass.rim = 0.8
	_save(glass, "vidro")
	quit()


func _save(material: Material, id: String) -> void:
	material.resource_name = "MI_Futuro_" + id
	var error := ResourceSaver.save(material, OUTPUT % id)
	if error != OK:
		push_error("Não foi possível salvar %s (%d)" % [id, error])
