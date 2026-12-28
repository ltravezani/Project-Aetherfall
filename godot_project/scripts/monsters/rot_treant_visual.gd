extends "res://scripts/monsters/treant_visual.gd"
## Carvalho Oco: o ent da noite de Ysmerel. Casca escura de breu, seiva violeta e cogumelos que acendem.

const SAP_LIGHT := Color("#a070ff")


func _build() -> void:
	super()
	var bark := ElfKit.bark(true)
	var sap := MeshKit.matte(SAP_LIGHT, 1.5)
	for part in _parts:
		if part in _gears:
			part.hide()
		elif part.material_override == _glow:
			part.material_override = sap
		else:
			part.material_override = bark
	var shelf := MeshKit.shelf("rot_treant")
	if shelf.is_empty():
		var caps := MeshKit.begin()
		for i in 13:
			var angle := i * 2.4
			var tall := 0.8 + 0.13 * i
			var way := Vector3(cos(angle), 0, sin(angle))
			var at := way * (0.5 if tall < 2.0 else 0.42) + Vector3.UP * tall
			MeshKit.lathe(caps, [Vector2(0.19 - 0.006 * i, 0.0), Vector2(0.15 - 0.005 * i, 0.06), Vector2(0.0, 0.1)], 8, Color.WHITE, at + way * 0.08)
		shelf["caps"] = caps.commit()
		var leaves := MeshKit.begin()
		for i in 34:
			var angle := i * 2.4
			var way := Vector3(cos(angle), 0, sin(angle))
			ElfKit.blade(leaves, way * (0.5 + 0.5 * fmod(i * 0.37, 1.0)) + Vector3.UP * (2.9 + 0.6 * fmod(i * 0.61, 1.0)), (way + Vector3.DOWN * 0.5).normalized(), Vector3.UP, 0.42, 0.2, [Color("#4a3a62"), Color("#5e4470"), Color("#3a3050")][i % 3])
		shelf["leaves"] = leaves.commit()
	_part(_body, shelf["caps"], MeshKit.matte(Color("#7ce0d0"), 0.8))
	_part(_body, shelf["leaves"], ElfKit.leaf())
