extends "res://scripts/monsters/stalker_visual.gd"
## Espreitadora de Vidro: a aranha das lapidadoras, soprada em vidro azul-esverdeado, com a luz passando por dentro.

const LIGHT := Color("#5cf2d6")

static var _glass: ShaderMaterial
static var _core: StandardMaterial3D


func _build() -> void:
	super()
	if _glass == null:
		_glass = MonsterVisual.ethereal(Color("#0f5a5e"), Color("#a6fff0"), 0.75)
		_core = MeshKit.matte(LIGHT, 1.5)
	for part in _parts:
		if part.material_override == Steampunk.metal_material(Steampunk.IRON):
			part.material_override = _glass
		elif part.material_override != Steampunk.metal_material(Steampunk.BRASS) and part != _gear:
			part.material_override = _core
	# Cacos nas costas, no lugar do ferrão.
	var shards := MeshKit.shelf("glass_stalker")
	if shards.is_empty():
		var tool := MeshKit.begin()
		for i in 9:
			var way := Vector3(sin(i * 2.4) * 0.8, 1.0, cos(i * 2.4) * 0.8 + 0.3).normalized()
			MeshKit.crystal(tool, way * 0.32, way, 0.55 - 0.03 * i, 0.09, Color.WHITE)
		shards["back"] = tool.commit()
	_part(_body, shards["back"], _glass, Transform3D(Basis(), Vector3(0, 0.12, 0.62)))
