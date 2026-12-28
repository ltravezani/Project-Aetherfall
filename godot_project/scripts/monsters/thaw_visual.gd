class_name ThawVisual
extends DressedVisual
## O exército que o gelo guardou por quatrocentos anos: armadura antiga, algas e gelo que derrete.
## "kind" escolhe as peças: soldier, archer, breaker, guard ou prince (Alarico, o chefe do Capítulo 2).

const WATER := Color("#7ff0e0")
const ICE := Color("#a8e8ff")
const PATINA := Color("#5f8f86")
const OLD_IRON := Color("#4a5260")
const SILVER := Color("#aebccf")
const WEED := Color("#3f7a4a")
const ROYAL := Color("#2f5fb0")

@export_enum("soldier", "archer", "breaker", "guard", "prince") var kind := "soldier"


func _init() -> void:
	_meshes = MeshKit.shelf("thaw")


func _ready() -> void:
	super()
	match kind:
		"soldier":
			_dress_soldier()
		"archer":
			_dress_archer()
		"breaker":
			_dress_breaker()
		"guard":
			_dress_guard()
		"prince":
			_dress_prince()


## Desfaz-se em água.
func die() -> float:
	Vfx.shockwave(self, global_position, 1.8 * scale.x, Color(WATER, 0.9), 0.45)
	SkillFx.burst(self, global_position + Vector3.UP * scale.x, "shard", ICE, 10)
	Sfx.play("break" if kind == "breaker" else "crystal", self, -8.0, 0.2)
	return super()


func set_phase(phase: int) -> void:
	_light.light_energy = 1.4 + 0.7 * phase
	character.glow = 0.08 + 0.08 * phase
	character.set_flash(0.0)


# --- Peças -----------------------------------------------------------------------------------


func _cuirass(tool: SurfaceTool) -> void:
	MeshKit.lathe(tool, [Vector2(0.15, -0.2), Vector2(0.205, -0.12), Vector2(0.215, 0.04), Vector2(0.17, 0.15), Vector2(0.1, 0.19)], 12)


func _weeds(tool: SurfaceTool) -> void:
	for i in 7:
		var angle := -1.9 + i * 0.63
		var root := Vector3(sin(angle) * 0.2, 0.13, cos(angle) * 0.17)
		var tall := 0.3 + 0.12 * (i % 3)
		MeshKit.tube(tool, [root, root + Vector3(sin(angle) * 0.05, -tall * 0.5, cos(angle) * 0.05), root + Vector3(sin(angle) * 0.02, -tall, cos(angle) * 0.03)], [0.02, 0.026, 0.004], 5)


func _ice_shoulder(tool: SurfaceTool) -> void:
	for k in 5:
		MeshKit.crystal(tool, Vector3(0.15 + k * 0.022, 0.12, -0.05 + k * 0.025), Vector3(0.35 + k * 0.3, 1.0, 0.1 - k * 0.1).normalized(), 0.34 - k * 0.04, 0.05, Color.WHITE)


## Soldado raso: elmo de bronze esverdeado, escudo redondo nas costas e espada larga.
func _dress_soldier() -> void:
	var head := _on_bone("Head")
	_part(head, "soldier_helmet", _metal(PATINA), func(tool: SurfaceTool) -> void:
		MeshKit.lathe(tool, [Vector2(0.15, 0.06), Vector2(0.158, 0.14), Vector2(0.14, 0.22), Vector2(0.07, 0.3), Vector2(0.0, 0.33)], 12, Color.WHITE, Vector3(0, 0, 0.02))
		MeshKit.hoop(tool, Vector3(0, 0.07, 0.02), 0.158, 0.016, 0.0, TAU, FLAT)
		MeshKit.box(tool, Transform3D(Basis(), Vector3(0, 0.05, 0.178)), Vector3(0.028, 0.15, 0.02)))
	var chest := _on_bone("spine_03")
	_part(chest, "cuirass", _metal(PATINA), _cuirass)
	_part(chest, "weeds", MeshKit.matte(WEED), _weeds)
	_part(chest, "ice_shoulder", MeshKit.matte(ICE, 0.45), _ice_shoulder)
	var shield := _part(chest, "round_shield", _metal(Color("#7a5a3a")), func(tool: SurfaceTool) -> void:
		MeshKit.lathe(tool, [Vector2(0.3, 0.0), Vector2(0.31, 0.03), Vector2(0.2, 0.06), Vector2(0.07, 0.07), Vector2(0.06, 0.11), Vector2(0.0, 0.12)], 16))
	shield.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, -0.05, -0.2))
	var sword := Node3D.new()
	_part(sword, "old_sword", _metal(Color("#7f9a9a")), func(tool: SurfaceTool) -> void:
		MeshKit.plate(tool, [Vector2(-0.045, 0.1), Vector2(-0.055, 0.6), Vector2(0.0, 0.84), Vector2(0.06, 0.58), Vector2(0.035, 0.5), Vector2(0.05, 0.42), Vector2(0.045, 0.1)], 0.026, 0.014)
		MeshKit.box(tool, Transform3D(Basis(), Vector3(0, 0.08, 0)), Vector3(0.24, 0.04, 0.05))
		MeshKit.tube(tool, [Vector3(0, -0.13, 0), Vector3(0, 0.08, 0)], [0.02, 0.02], 7))
	WeaponGrip.equip(character, sword)


## Arqueira que afundou primeiro: véu de algas, conchas e o arco vivo de Sylvara.
func _dress_archer() -> void:
	var head := _on_bone("Head")
	_part(head, "archer_veil", MeshKit.matte(WEED.lightened(0.1)), func(tool: SurfaceTool) -> void:
		for i in 9:
			var angle := PI + (i - 4) * 0.36
			var root := Vector3(sin(angle) * 0.13, 0.17, cos(angle) * 0.13)
			MeshKit.tube(tool, [root, root + Vector3(sin(angle) * 0.07, -0.18, cos(angle) * 0.07), root + Vector3(sin(angle) * 0.05, -0.42 - 0.08 * (i % 3), cos(angle) * 0.06)], [0.024, 0.026, 0.004], 5))
	_part(head, "archer_pearls", MeshKit.matte(WATER, 1.4), func(tool: SurfaceTool) -> void:
		for i in 7:
			var angle := (i - 3) * 0.36
			MeshKit.lathe(tool, [Vector2(0, -0.02), Vector2(0.02, 0.0), Vector2(0, 0.02)], 6, Color.WHITE, Vector3(sin(angle) * 0.155, 0.19, cos(angle) * 0.155)))
	var chest := _on_bone("spine_03")
	_part(chest, "weeds", MeshKit.matte(WEED), _weeds)
	_part(chest, "archer_shells", _metal(Color("#c8b8d8")), func(tool: SurfaceTool) -> void:
		for side: float in [-1.0, 1.0]:
			MeshKit.lathe(tool, [Vector2(0.115, 0.0), Vector2(0.1, 0.06), Vector2(0.05, 0.11), Vector2(0.0, 0.13)], 7, Color.WHITE, Vector3(side * 0.2, 0.08, 0)))
	var bow := WeaponVisual.new()
	WeaponGrip.equip(character, bow, WeaponGrip.Style.BOW)
	bow.show_item({"item_id": "wpn_sylvara_longbow", "level": 0})


## Gigante de cerco: placas de ferro negro, olhos acesos e um aríete transformado em martelo.
func _dress_breaker() -> void:
	var iron := _metal(OLD_IRON)
	var light := MeshKit.matte(WATER, 1.7)
	var head := _on_bone("Head")
	_part(head, "breaker_helm", iron, func(tool: SurfaceTool) -> void:
		MeshKit.lathe(tool, [Vector2(0.15, -0.05), Vector2(0.175, 0.0), Vector2(0.17, 0.24), Vector2(0.12, 0.29), Vector2(0.0, 0.3)], 8, Color.WHITE, Vector3(0, 0, 0.02))
		for side: float in [-1.0, 1.0]:
			MeshKit.tube(tool, [Vector3(side * 0.14, 0.2, 0.02), Vector3(side * 0.28, 0.26, 0.04), Vector3(side * 0.31, 0.42, 0.08)], [0.045, 0.035, 0.004], 7))
	_part(head, "breaker_eyes", light, func(tool: SurfaceTool) -> void: MeshKit.box(tool, Transform3D(Basis(), Vector3(0, 0.115, 0.186)), Vector3(0.18, 0.028, 0.02)))
	var chest := _on_bone("spine_03")
	_part(chest, "breaker_plate", iron, func(tool: SurfaceTool) -> void:
		MeshKit.lathe(tool, [Vector2(0.2, -0.26), Vector2(0.26, -0.14), Vector2(0.28, 0.05), Vector2(0.2, 0.18), Vector2(0.1, 0.22)], 10)
		for side: float in [-1.0, 1.0]:
			MeshKit.lathe(tool, [Vector2(0.17, -0.06), Vector2(0.18, 0.02), Vector2(0.12, 0.12), Vector2(0.0, 0.16)], 8, Color.WHITE, Vector3(side * 0.28, 0.1, 0))
			for k in 3:
				MeshKit.crystal(tool, Vector3(side * (0.22 + k * 0.07), 0.2 - k * 0.03, 0), Vector3(side * (0.2 + k * 0.4), 1, 0).normalized(), 0.2, 0.03, Color.WHITE))
	_part(chest, "breaker_bands", _metal(Steampunk.BRASS), func(tool: SurfaceTool) -> void:
		for y: float in [-0.13, 0.05]:
			MeshKit.hoop(tool, Vector3(0, y, 0), 0.275, 0.02, 0.0, TAU, FLAT))
	_part(chest, "breaker_ice", MeshKit.matte(ICE, 0.45), func(tool: SurfaceTool) -> void:
		for k in 6:
			MeshKit.crystal(tool, Vector3(-0.15 + k * 0.06, 0.1 - 0.05 * (k % 2), -0.24), Vector3((k - 2.5) * 0.2, 0.7, -0.8).normalized(), 0.36, 0.055, Color.WHITE))
	var hammer := Node3D.new()
	_part(hammer, "breaker_shaft", _metal(Color("#5a4636")), func(tool: SurfaceTool) -> void: MeshKit.tube(tool, [Vector3(0, -0.6, 0), Vector3(0, 0.95, 0)], [0.032, 0.032], 8))
	var ram := _part(hammer, "breaker_ram", iron, func(tool: SurfaceTool) -> void:
		MeshKit.lathe(tool, [Vector2(0.0, -0.42), Vector2(0.1, -0.4), Vector2(0.15, -0.3), Vector2(0.13, -0.26), Vector2(0.13, 0.22), Vector2(0.18, 0.26), Vector2(0.18, 0.36), Vector2(0.0, 0.4)], 10))
	ram.transform = Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, 0.92, 0))
	WeaponGrip.equip(character, hammer)


## Guarda pessoal: prata polida, penacho e tabardo azul, com uma alabarda.
func _dress_guard() -> void:
	var silver := _metal(SILVER)
	var cloth := MeshKit.matte(ROYAL)
	var head := _on_bone("Head")
	_part(head, "guard_helmet", silver, func(tool: SurfaceTool) -> void:
		MeshKit.lathe(tool, [Vector2(0.12, -0.04), Vector2(0.155, 0.0), Vector2(0.158, 0.15), Vector2(0.12, 0.25), Vector2(0.04, 0.33), Vector2(0.0, 0.36)], 14, Color.WHITE, Vector3(0, 0, 0.02)))
	_part(head, "guard_visor", MeshKit.matte(WATER, 1.5), func(tool: SurfaceTool) -> void: MeshKit.box(tool, Transform3D(Basis(), Vector3(0, 0.11, 0.176)), Vector3(0.15, 0.022, 0.02)))
	_part(head, "guard_plume", cloth, func(tool: SurfaceTool) -> void:
		MeshKit.tube(tool, [Vector3(0, 0.33, 0.04), Vector3(0, 0.46, -0.02), Vector3(0, 0.42, -0.18), Vector3(0, 0.2, -0.26)], [0.02, 0.05, 0.055, 0.008], 7))
	var chest := _on_bone("spine_03")
	_part(chest, "cuirass", silver, _cuirass)
	_part(chest, "guard_trim", _metal(Steampunk.BRASS), func(tool: SurfaceTool) -> void:
		MeshKit.hoop(tool, Vector3(0, -0.12, 0), 0.208, 0.014, 0.0, TAU, FLAT)
		for side: float in [-1.0, 1.0]:
			MeshKit.lathe(tool, [Vector2(0.12, -0.03), Vector2(0.115, 0.04), Vector2(0.07, 0.11), Vector2(0.0, 0.13)], 10, Color.WHITE, Vector3(side * 0.225, 0.1, 0)))
	_part(chest, "guard_cape", cloth, func(tool: SurfaceTool) -> void: _cape(tool, 0.2, 0.3, 0.85))
	var halberd := Node3D.new()
	_part(halberd, "guard_shaft", _metal(Color("#5a4636")), func(tool: SurfaceTool) -> void: MeshKit.tube(tool, [Vector3(0, -0.95, 0), Vector3(0, 1.1, 0)], [0.024, 0.024], 7))
	_part(halberd, "guard_blade", silver, func(tool: SurfaceTool) -> void:
		MeshKit.plate(tool, [Vector2(0.02, 0.8), Vector2(0.2, 0.68), Vector2(0.28, 0.88), Vector2(0.22, 1.08), Vector2(0.02, 0.98)], 0.03, 0.018)
		MeshKit.plate(tool, [Vector2(-0.02, 0.84), Vector2(-0.2, 0.9), Vector2(-0.02, 0.95)], 0.03, 0.016)
		MeshKit.crystal(tool, Vector3(0, 1.05, 0), Vector3.UP, 0.42, 0.04, Color.WHITE))
	WeaponGrip.equip(character, halberd)


## Alarico: armadura de prata e gelo, coroa partida com brotos, manto comprido e a espada do juramento.
func _dress_prince() -> void:
	var silver := _metal(SILVER)
	var brass := _metal(Steampunk.BRASS)
	var ice := MeshKit.matte(WATER, 0.6)
	var head := _on_bone("Head")
	_part(head, "prince_crown", brass, func(tool: SurfaceTool) -> void:
		MeshKit.hoop(tool, Vector3(0, 0.19, 0.01), 0.128, 0.02, 0.0, TAU, FLAT)
		for i in 8:
			var angle := TAU * i / 8.0
			# Duas pontas se partiram no caminho.
			var tall := 0.06 if i in [2, 3] else 0.2
			var root := Vector3(sin(angle) * 0.128, 0.2, cos(angle) * 0.128 + 0.01)
			MeshKit.tube(tool, [root, root + Vector3(sin(angle) * 0.03, tall, cos(angle) * 0.03)], [0.022, 0.004], 6))
	_part(head, "prince_sprouts", MeshKit.matte(Color("#8dff9a"), 0.7), func(tool: SurfaceTool) -> void:
		for i: int in [2, 3]:
			var angle := TAU * i / 8.0
			var root := Vector3(sin(angle) * 0.13, 0.24, cos(angle) * 0.13)
			for side: float in [-1.0, 1.0]:
				MeshKit.crystal(tool, root, Vector3(sin(angle + side * 0.6), 1.1, cos(angle + side * 0.6)).normalized(), 0.14, 0.025, Color.WHITE))
	var chest := _on_bone("spine_03")
	_part(chest, "cuirass", silver, _cuirass)
	_part(chest, "prince_trim", brass, func(tool: SurfaceTool) -> void:
		for y: float in [-0.13, 0.1]:
			MeshKit.hoop(tool, Vector3(0, y, 0), 0.208, 0.015, 0.0, TAU, FLAT)
		for side: float in [-1.0, 1.0]:
			MeshKit.lathe(tool, [Vector2(0.15, -0.05), Vector2(0.14, 0.04), Vector2(0.08, 0.13), Vector2(0.0, 0.15)], 12, Color.WHITE, Vector3(side * 0.24, 0.1, 0)))
	_part(chest, "prince_heart", MeshKit.matte(WATER, 1.7), func(tool: SurfaceTool) -> void: MeshKit.crystal(tool, Vector3(0, -0.06, 0.2), Vector3.UP, 0.17, 0.045, Color.WHITE))
	_part(chest, "prince_shoulders", ice, func(tool: SurfaceTool) -> void:
		for side: float in [-1.0, 1.0]:
			for k in 5:
				MeshKit.crystal(tool, Vector3(side * (0.2 + k * 0.025), 0.17, -0.06 + k * 0.03), Vector3(side * (0.35 + k * 0.3), 1.0, 0.1 - k * 0.1).normalized(), 0.34 - k * 0.04, 0.045, Color.WHITE))
	_part(chest, "prince_cape", MeshKit.matte(Color("#274a8c")), func(tool: SurfaceTool) -> void: _cape(tool, 0.24, 0.46, 1.12))
	var sword := Node3D.new()
	_part(sword, "prince_blade", ice, func(tool: SurfaceTool) -> void:
		MeshKit.plate(tool, [Vector2(-0.06, 0.14), Vector2(-0.075, 0.95), Vector2(0.0, 1.32), Vector2(0.075, 0.95), Vector2(0.06, 0.14)], 0.05, 0.03))
	_part(sword, "prince_hilt", brass, func(tool: SurfaceTool) -> void:
		MeshKit.tube(tool, [Vector3(-0.24, 0.2, 0), Vector3(-0.14, 0.1, 0), Vector3(0.14, 0.1, 0), Vector3(0.24, 0.2, 0)], [0.012, 0.035, 0.035, 0.012], 7)
		MeshKit.tube(tool, [Vector3(0, -0.24, 0), Vector3(0, 0.12, 0)], [0.024, 0.026], 8)
		MeshKit.lathe(tool, [Vector2(0.0, -0.32), Vector2(0.045, -0.27), Vector2(0.0, -0.22)], 8))
	WeaponGrip.equip(character, sword)
	_light = OmniLight3D.new()
	_light.light_color = WATER
	_light.light_energy = 1.4
	_light.omni_range = 6.0
	_light.position.y = 1.2
	add_child(_light)
