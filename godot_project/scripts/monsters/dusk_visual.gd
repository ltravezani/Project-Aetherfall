class_name DuskVisual
extends DressedVisual
## Os Semluz de Ysmerel e a corte de Ithravel: seiva escura, vidro de noite e prata manchada.
## "kind": blade, archer e weaver vivem no sul do reino; knight, maiden e statue, no castelo; castellan e naevra são chefes.

const NIGHT := Color("#8a6cff")
const MOON := Color("#a9c4ff")
const PALE := Color("#d8ccff")
const GLASS := Color("#54487a")
const TARNISH := Color("#7f889c")
const SAP := Color("#3a2c40")
const CLOTH := Color("#352a4a")
const TONES := {
	"blade": NIGHT, "archer": NIGHT, "weaver": Color("#c08cff"), "knight": MOON, "maiden": Color("#c4dcff"), "statue": Color("#8fd8ff"),
	"castellan": Color("#8fd8ff"), "naevra": Color("#b08cff"),
}

@export_enum("blade", "archer", "weaver", "knight", "maiden", "statue", "castellan", "naevra") var kind := "blade"

## Peças que giram devagar em volta do corpo: [nó, velocidade].
var _orbits: Array[Array] = []


func _init() -> void:
	_meshes = MeshKit.shelf("dusk")


func _ready() -> void:
	super()
	call("_dress_" + kind)


func _process(delta: float) -> void:
	for orbit in _orbits:
		(orbit[0] as Node3D).rotate_object_local(Vector3.UP, delta * float(orbit[1]))


func set_phase(phase: int) -> void:
	_light.light_energy = 1.5 + 0.8 * phase
	character.glow = 0.08 + 0.08 * phase
	character.set_flash(0.0)
	for orbit in _orbits:
		orbit[1] = signf(orbit[1]) * (0.5 + 0.7 * phase)


## A estátua para no meio do passo, com os olhos apagados.
func set_frozen(frozen: bool) -> void:
	if frozen:
		character.animation_player.pause()
	else:
		character.animation_player.play()
		Sfx.play("step", self, -10.0, 0.3)


func die() -> float:
	var tone: Color = TONES[kind]
	Vfx.shockwave(self, global_position, 1.7 * scale.x, Color(tone, 0.9), 0.45)
	# Os Semluz soltam uma luzinha que sobe: alguém, em Altacopa, vai cuidar dela.
	SkillFx.burst(self, global_position + Vector3.UP * scale.x, "star" if kind != "statue" else "smoke", ElfKit.DEW if kind in ["blade", "archer", "weaver"] else tone, 10)
	Sfx.play("crystal" if kind in ["maiden", "weaver", "naevra"] else "break", self, -8.0, 0.2)
	return super()


# --- Peças comuns ----------------------------------------------------------------------------


func _glow(strength := 1.6) -> Material:
	return MeshKit.matte(TONES[kind], strength)


func _hollow_heart(chest: Node3D) -> void:
	_part(chest, "hollow", _glow(1.4), func(tool: SurfaceTool) -> void:
		for i in 7:
			var way := Vector3.UP.rotated(Vector3.BACK, TAU * i / 7.0 + 0.3)
			var at := Vector3(0, 0.05, 0.155)
			MeshKit.tube(tool, [at + way * 0.02, at + way * 0.06 + Vector3(0.012, 0, 0.002), at + way * (0.1 + 0.05 * (i % 2)) + Vector3(-0.006, 0, -0.018)], [0.009, 0.007, 0.001], 4))


func _eyes(head: Node3D, strength := 2.2) -> void:
	_part(head, "eyes", _glow(strength), func(tool: SurfaceTool) -> void:
		for side: float in [-1.0, 1.0]:
			MeshKit.tube(tool, [Vector3(side * 0.022, 0.108, 0.148), Vector3(side * 0.05, 0.12, 0.146), Vector3(side * 0.08, 0.138, 0.128)], [0.004, 0.012, 0.002], 5))


## Orelhas compridas, para trás, que aparecem até por fora do capuz.
func _ears(head: Node3D) -> void:
	_part(head, "ears", MeshKit.matte(Color("#6c5674")), func(tool: SurfaceTool) -> void:
		for side: float in [-1.0, 1.0]:
			var foot := Vector3(side * 0.1, 0.1, -0.01)
			MeshKit.tube(tool, [foot + Vector3(-side * 0.03, -0.02, 0.01), foot + Vector3(side * 0.03, 0.008, -0.03), foot + Vector3(side * 0.09, 0.035, -0.095), foot + Vector3(side * 0.135, 0.06, -0.175)], [0.024, 0.034, 0.021, 0.001], 6))


func _glass_shoulders(chest: Node3D, sides: Array, amount := 4) -> void:
	_part(chest, "glass_%d_%d" % [sides.size(), amount], Surface.polished(GLASS), func(tool: SurfaceTool) -> void:
		for side: float in sides:
			for i in amount:
				var along := (i - (amount - 1) / 2.0) * 0.055
				MeshKit.crystal(tool, Vector3(side * 0.15, 0.12, along), Vector3(side * 0.95, 0.75 - absf(along) * 2.0, along * 6.0).normalized(), 0.3 - absf(along) * 1.2, 0.04, Color.WHITE))


## Capa de folhas mortas, com a barra desfiada.
func _leaf_cape(chest: Node3D, id: String, rows: int, wide: float, tones: Array) -> void:
	_part(chest, id, ElfKit.leaf(), func(tool: SurfaceTool) -> void:
		for row in rows:
			var count := 5 + row % 2
			for i in count:
				var side := (i - (count - 1) / 2.0) / ((count - 1) / 2.0)
				var t := float(row) / rows
				var at := Vector3(side * lerpf(0.17, wide, t), 0.2 - t * 0.95, -0.15 - t * 0.17 + absf(side) * 0.08)
				ElfKit.blade(tool, at, Vector3(side * 0.25, -1.0, -0.12).normalized(), Vector3(side * 0.35, 0.12, -1.0).normalized(), 0.34, 0.2, tones[(i + row) % tones.size()], 0.05))


func _curved_blade(id: String, reach: float, wide: float, turned := false) -> Node3D:
	var weapon := Node3D.new()
	var flip := -1.0 if turned else 1.0
	_part(weapon, id + "_edge", Surface.polished(GLASS.lightened(0.2)), func(tool: SurfaceTool) -> void:
		var outline := PackedVector2Array()
		for i in 9:
			var t := i / 8.0
			outline.append(Vector2(flip * (-0.03 + sin(t * PI * 0.62) * reach * 0.24), 0.12 + t * reach))
		for i in range(7, -1, -1):
			var t := i / 8.0
			outline.append(Vector2(flip * (-0.03 + sin(t * PI * 0.62) * reach * 0.24 + wide * sin(clampf(1.05 - t, 0.0, 1.0) * PI * 0.6)), 0.12 + t * reach))
		if not turned:
			outline.reverse()
		MeshKit.plate(tool, outline, 0.03, 0.014))
	_part(weapon, id + "_line", _glow(1.8), func(tool: SurfaceTool) -> void:
		var points := PackedVector3Array()
		var radii := PackedFloat32Array()
		for i in 8:
			var t := i / 7.0
			points.append(Vector3(flip * (-0.03 + sin(t * PI * 0.62) * reach * 0.24 + wide * 0.45 * (1.0 - t)), 0.14 + t * reach * 0.92, 0.0))
			radii.append(0.02 * (1.0 - t * 0.8))
		MeshKit.tube(tool, points, radii, 5))
	_part(weapon, id + "_grip", ElfKit.bark(true), func(tool: SurfaceTool) -> void:
		ElfKit.braid(tool, [Vector3(0, -0.22, 0), Vector3(0, 0.0, 0), Vector3(0, 0.16, 0)], 0.034, 2, 4.0, 1.0)
		MeshKit.tube(tool, [Vector3(-0.13, 0.17, 0), Vector3(0, 0.12, 0), Vector3(0.13, 0.17, 0)], [0.006, 0.026, 0.006], 6))
	return weapon


# --- Sul do reino ----------------------------------------------------------------------------


func _dress_blade() -> void:
	var head := _on_bone("Head")
	_eyes(head)
	_ears(head)
	_part(head, "blade_mask", Surface.polished(SAP.lightened(0.15)), func(tool: SurfaceTool) -> void:
		MeshKit.plate(tool, [Vector2(-0.07, 0.08), Vector2(-0.035, 0.02), Vector2(0.0, -0.01), Vector2(0.035, 0.02), Vector2(0.07, 0.08), Vector2(0.0, 0.1)], 0.02, 0.01, Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0, 0.14))))
	var chest := _on_bone("spine_03")
	_hollow_heart(chest)
	_glass_shoulders(chest, [1.0])
	_leaf_cape(chest, "blade_cape", 4, 0.24, [CLOTH, SAP.lightened(0.08), Color("#4a3358")])
	WeaponGrip.equip(character, _curved_blade("blade", 0.95, 0.12))


func _dress_archer() -> void:
	var head := _on_bone("Head")
	_eyes(head)
	_ears(head)
	var chest := _on_bone("spine_03")
	_hollow_heart(chest)
	_leaf_cape(chest, "archer_cape", 3, 0.2, [CLOTH, Color("#5a3a52"), SAP.lightened(0.1)])
	_part(chest, "quiver", ElfKit.bark(true), func(tool: SurfaceTool) -> void:
		MeshKit.tube(tool, [Vector3(-0.12, -0.25, -0.22), Vector3(0.12, 0.2, -0.24)], [0.05, 0.065], 9))
	_part(chest, "arrows", _glow(1.3), func(tool: SurfaceTool) -> void:
		for i in 5:
			var at := Vector3(0.12 + 0.02 * (i - 2), 0.2 + 0.012 * (i % 2), -0.24 + 0.022 * (i % 3 - 1))
			MeshKit.crystal(tool, at, Vector3(0.45, 0.85, -0.04).normalized(), 0.17, 0.018, Color.WHITE))
	var bow := Node3D.new()
	_part(bow, "bow_limbs", ElfKit.bark(true), func(tool: SurfaceTool) -> void:
		for side: float in [-1.0, 1.0]:
			MeshKit.tube(tool, ElfKit.curve([Vector3(0, 0, -0.06), Vector3(0, side * 0.32, -0.13), Vector3(0, side * 0.62, 0.02), Vector3(0, side * 0.8, -0.02)], 3), [0.03, 0.032, 0.032, 0.03, 0.028, 0.026, 0.022, 0.018, 0.012, 0.004], 7)
			for k in 3:
				MeshKit.crystal(tool, Vector3(0, side * (0.24 + k * 0.15), -0.12 + k * 0.05), Vector3(0, side * 0.55, -1.0).normalized(), 0.15, 0.016, Color.WHITE))
	_part(bow, "bow_string", _glow(1.8), func(tool: SurfaceTool) -> void:
		MeshKit.tube(tool, [Vector3(0, -0.78, -0.01), Vector3(0, 0, 0.12), Vector3(0, 0.78, -0.01)], [0.005, 0.006, 0.005], 4))
	WeaponGrip.equip(character, bow, WeaponGrip.Style.BOW)


## Entoadora: canta para a noite. Coroa de lua partida, saia de véus e notas de vidro que giram em volta.
func _dress_weaver() -> void:
	var head := _on_bone("Head")
	_eyes(head)
	_ears(head)
	var veil := MonsterVisual.ethereal(Color("#2c1c4a"), Color("#c08cff"), 0.7)
	_part(head, "weaver_moon", ElfKit.silver(), func(tool: SurfaceTool) -> void:
		MeshKit.plate(tool, ElfKit.crescent(0.3, 0.24), 0.03, 0.012, Transform3D(Basis.IDENTITY, Vector3(0, 0.3, -0.08))))
	_part(head, "weaver_drops", _glow(1.8), func(tool: SurfaceTool) -> void:
		for i in 5:
			ElfKit.gem(tool, Vector3((i - 2) * 0.09, 0.05 + absf(i - 2) * 0.045, -0.08), 0.07, 0.018))
	var chest := _on_bone("spine_03")
	_hollow_heart(chest)
	_part(chest, "weaver_cape", veil, func(tool: SurfaceTool) -> void: _cape(tool, 0.2, 0.42, 1.1))
	_part(_on_bone("pelvis"), "weaver_skirt", ElfKit.leaf(), func(tool: SurfaceTool) -> void:
		for ring in 2:
			for i in 9:
				var way := Vector3.BACK.rotated(Vector3.UP, TAU * (i + 0.5 * ring) / 9.0)
				ElfKit.blade(tool, way * (0.13 + 0.02 * ring) + Vector3(0, 0.04 - 0.1 * ring, 0), (Vector3.DOWN + way * 0.32).normalized(), way, 0.62, 0.22, [CLOTH, Color("#5c3c74"), SAP.lightened(0.12)][(i + ring) % 3], -0.05))
	var ring := Node3D.new()
	ring.position.y = 1.25
	add_child(ring)
	_part(ring, "weaver_notes", _glow(1.7), func(tool: SurfaceTool) -> void:
		for i in 6:
			var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 6.0)
			ElfKit.gem(tool, way * 0.72 + Vector3.UP * sin(i * 2.0) * 0.2, 0.2, 0.045))
	_orbits.append([ring, 1.1])
	var staff := Node3D.new()
	_part(staff, "weaver_staff", ElfKit.bark(true), func(tool: SurfaceTool) -> void:
		ElfKit.braid(tool, ElfKit.curve([Vector3(0, -0.85, 0), Vector3(0.02, 0.0, 0), Vector3(-0.01, 0.7, 0), Vector3(0.0, 1.0, 0.0)], 5), 0.035, 2, 12.0, 0.7))
	_part(staff, "weaver_hook", ElfKit.silver(), func(tool: SurfaceTool) -> void:
		MeshKit.plate(tool, ElfKit.crescent(0.2, 0.15), 0.035, 0.014, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, 1.16, 0))))
	_part(staff, "weaver_star", _glow(2.2), func(tool: SurfaceTool) -> void: ElfKit.gem(tool, Vector3(0, 1.2, 0), 0.2, 0.05))
	WeaponGrip.equip(character, staff, WeaponGrip.Style.STAFF)
	Steampunk.add_halo(self, Vector3(0, 1.3, 0), TONES[kind], 1.9)


# --- Castelo de Ithravel ---------------------------------------------------------------------


## Armadura élfica: placas em folha, elmo com asas e a prata manchada pela noite.
func _elf_plate(metal: Material, trim: Material) -> Node3D:
	var chest := _on_bone("spine_03")
	_part(chest, "plate", metal, func(tool: SurfaceTool) -> void:
		MeshKit.lathe(tool, [Vector2(0.15, -0.24), Vector2(0.205, -0.12), Vector2(0.222, 0.04), Vector2(0.17, 0.16), Vector2(0.09, 0.2)], 12)
		for side: float in [-1.0, 1.0]:
			for k in 4:
				var way := Vector3(side, 0.35 - k * 0.42, 0).normalized()
				ElfKit.blade(tool, Vector3(side * 0.13, 0.19 - k * 0.022, 0), way, Vector3(side * 0.3, 1, 0).normalized(), 0.28 - k * 0.02, 0.25, Color.WHITE.darkened(0.06 * k), 0.1))
	_part(chest, "plate_trim", trim, func(tool: SurfaceTool) -> void:
		MeshKit.hoop(tool, Vector3(0, -0.13, 0), 0.208, 0.012, 0.0, TAU, FLAT)
		MeshKit.tube(tool, [Vector3(-0.12, 0.13, 0.15), Vector3(0, -0.02, 0.222), Vector3(0.12, 0.13, 0.15)], [0.008, 0.014, 0.008], 5))
	return chest


func _winged_helm(id: String, metal: Material, wing: float) -> Node3D:
	var head := _on_bone("Head")
	_part(head, id, metal, func(tool: SurfaceTool) -> void:
		MeshKit.lathe(tool, [Vector2(0.115, -0.04), Vector2(0.152, 0.0), Vector2(0.157, 0.14), Vector2(0.12, 0.25), Vector2(0.05, 0.33), Vector2(0.0, 0.4)], 12, Color.WHITE, Vector3(0, 0, 0.015))
		for side: float in [-1.0, 1.0]:
			for k in 4:
				ElfKit.blade(tool, Vector3(side * 0.145, 0.13 + k * 0.035, 0.03 - k * 0.02), Vector3(side * 0.3, 0.55 + k * 0.22, -0.75).normalized(), Vector3(side, 0.1, 0).normalized(), wing - k * 0.05, 0.085, Color.WHITE.darkened(0.05 * k), 0.0))
	_part(head, "helm_slit", _glow(2.0), func(tool: SurfaceTool) -> void:
		for side: float in [-1.0, 1.0]:
			MeshKit.box(tool, Transform3D(Basis(Vector3.BACK, side * 0.35), Vector3(side * 0.05, 0.11, 0.165)), Vector3(0.075, 0.018, 0.02)))
	return head


func _dress_knight() -> void:
	var metal := _metal(TARNISH)
	_winged_helm("knight_helm", metal, 0.3)
	var chest := _elf_plate(metal, ElfKit.gold())
	_leaf_cape(chest, "knight_cape", 4, 0.26, [Color("#3c4470"), Color("#4c5488"), Color("#2f3558")])
	# Raízes que cresceram por dentro da armadura.
	_part(chest, "knight_roots", ElfKit.bark(true), func(tool: SurfaceTool) -> void:
		MeshKit.tube(tool, [Vector3(-0.16, -0.22, 0.12), Vector3(-0.05, -0.05, 0.225), Vector3(0.1, 0.06, 0.2), Vector3(0.19, 0.16, 0.06)], [0.01, 0.024, 0.02, 0.006], 6)
		MeshKit.tube(tool, [Vector3(0.05, -0.02, 0.225), Vector3(0.12, -0.12, 0.2), Vector3(0.18, -0.2, 0.1)], [0.016, 0.014, 0.004], 5))
	var sword := Node3D.new()
	_part(sword, "knight_blade", metal, func(tool: SurfaceTool) -> void:
		MeshKit.plate(tool, [Vector2(-0.035, 0.12), Vector2(-0.06, 0.5), Vector2(-0.035, 0.85), Vector2(0.0, 1.12), Vector2(0.035, 0.85), Vector2(0.06, 0.5), Vector2(0.035, 0.12)], 0.035, 0.02))
	_part(sword, "knight_hilt", ElfKit.gold(), func(tool: SurfaceTool) -> void:
		MeshKit.tube(tool, [Vector3(-0.2, 0.2, 0), Vector3(-0.08, 0.1, 0), Vector3(0.08, 0.1, 0), Vector3(0.2, 0.2, 0)], [0.006, 0.026, 0.026, 0.006], 6)
		MeshKit.tube(tool, [Vector3(0, -0.2, 0), Vector3(0, 0.1, 0)], [0.02, 0.022], 7))
	WeaponGrip.equip(character, sword)
	var shield := _on_bone("lowerarm_l")
	var plate := _part(shield, "knight_shield", metal, func(tool: SurfaceTool) -> void:
		MeshKit.plate(tool, [Vector2(0, -0.42), Vector2(0.2, -0.16), Vector2(0.24, 0.16), Vector2(0.12, 0.34), Vector2(0, 0.42), Vector2(-0.12, 0.34), Vector2(-0.24, 0.16), Vector2(-0.2, -0.16)], 0.05, 0.03))
	var mark := _part(shield, "knight_mark", _glow(1.0), func(tool: SurfaceTool) -> void:
		MeshKit.plate(tool, ElfKit.crescent(0.12, 0.09), 0.02, 0.006, Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0.035))))
	for node: MeshInstance3D in [plate, mark]:
		node.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0.09, 0.14, 0))


## Dama do Espelho: um reflexo que saiu do vidro. Quase transparente, com cacos girando em volta.
func _dress_maiden() -> void:
	var veil := MonsterVisual.ethereal(Color("#4a5c94"), Color("#e8f2ff"), 0.9)
	var mirror := Surface.polished(Color("#dce8f8"))
	var head := _on_bone("Head")
	_part(head, "maiden_face", mirror, func(tool: SurfaceTool) -> void:
		MeshKit.plate(tool, [Vector2(0, -0.02), Vector2(0.06, 0.05), Vector2(0.075, 0.15), Vector2(0, 0.22), Vector2(-0.075, 0.15), Vector2(-0.06, 0.05)], 0.02, 0.014, Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0.14))))
	_part(head, "maiden_crown", ElfKit.silver(), func(tool: SurfaceTool) -> void:
		for i in 9:
			var angle := lerpf(-2.4, 2.4, i / 8.0) + PI
			MeshKit.crystal(tool, Vector3(sin(angle) * 0.11, 0.2, cos(angle) * 0.11), Vector3(sin(angle) * 0.5, 1.0, cos(angle) * 0.5).normalized(), 0.24 - absf(i - 4) * 0.02, 0.018, Color.WHITE))
	var chest := _on_bone("spine_03")
	_part(chest, "maiden_cape", veil, func(tool: SurfaceTool) -> void: _cape(tool, 0.18, 0.4, 1.15))
	_part(_on_bone("pelvis"), "maiden_skirt", veil, func(tool: SurfaceTool) -> void:
		for i in 11:
			var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 11.0)
			ElfKit.blade(tool, way * 0.13 + Vector3.UP * 0.04, (Vector3.DOWN + way * 0.34).normalized(), way, 0.78, 0.2, Color.WHITE, -0.05))
	for level in 2:
		var ring := Node3D.new()
		ring.position.y = 0.95 + 0.6 * level
		add_child(ring)
		_part(ring, "maiden_shards_%d" % level, mirror, func(tool: SurfaceTool) -> void:
			for i in 5:
				var turn := TAU * i / 5.0 + level
				var place := Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, 0.2), Vector3(sin(turn), 0.12 * sin(i * 2.3), cos(turn)) * (0.75 - 0.12 * level))
				MeshKit.plate(tool, [Vector2(0, -0.16), Vector2(0.07, 0.0), Vector2(0.03, 0.17), Vector2(-0.06, 0.06)], 0.015, 0.006, place))
		_orbits.append([ring, 0.9 if level == 0 else -1.3])
	Steampunk.add_halo(self, Vector3(0, 1.2, 0), TONES[kind], 1.7)


func _stone_armor(size: float) -> Node3D:
	var rock := ElfKit.stone(true) if kind == "castellan" else ElfKit.stone()
	var chest := _on_bone("spine_03")
	_part(chest, "stone_plate", rock, func(tool: SurfaceTool) -> void:
		MeshKit.lathe(tool, [Vector2(0.17, -0.28), Vector2(0.225, -0.13), Vector2(0.24, 0.05), Vector2(0.18, 0.18), Vector2(0.1, 0.22)], 9)
		for side: float in [-1.0, 1.0]:
			for k in 3:
				MeshKit.box(tool, Transform3D(Basis(Vector3.BACK, -side * (0.3 + k * 0.3)), Vector3(side * (0.2 + k * 0.05), 0.18 - k * 0.06, 0)), Vector3(0.19, 0.05, 0.27 - k * 0.03)))
	_part(chest, "stone_cape", rock, func(tool: SurfaceTool) -> void: _cape(tool, 0.21, 0.31, 0.95))
	_part(_on_bone("pelvis"), "stone_skirt", rock, func(tool: SurfaceTool) -> void:
		for i in 8:
			var way := Vector3.BACK.rotated(Vector3.UP, TAU * (i + 0.5) / 8.0)
			MeshKit.box(tool, Transform3D(Basis(Vector3.UP, TAU * (i + 0.5) / 8.0) * Basis(Vector3.RIGHT, -0.2), way * 0.2 + Vector3.DOWN * 0.16), Vector3(0.15, 0.4, 0.045)))
	_part(chest, "stone_cracks", _glow(1.5), func(tool: SurfaceTool) -> void:
		for line: Array in [[Vector3(-0.1, 0.12, 0.2), Vector3(-0.02, 0.02, 0.246), Vector3(-0.07, -0.08, 0.236), Vector3(0.03, -0.2, 0.2)], [Vector3(-0.02, 0.02, 0.246), Vector3(0.09, 0.05, 0.228), Vector3(0.15, 0.13, 0.17)]]:
			var radii := PackedFloat32Array()
			for i in line.size():
				radii.append(0.004 if i in [0, line.size() - 1] else 0.012 * size)
			MeshKit.tube(tool, PackedVector3Array(line), radii, 5))
	return chest


## Estátua Desperta: guarda de pedra clara, com luar nas rachaduras e uma lança de lâmina em folha.
func _dress_statue() -> void:
	_winged_helm("statue_helm", ElfKit.stone(), 0.36)
	_stone_armor(1.0)
	var spear := Node3D.new()
	_part(spear, "statue_spear", ElfKit.stone(), func(tool: SurfaceTool) -> void:
		MeshKit.tube(tool, [Vector3(0, -0.9, 0), Vector3(0, 1.0, 0)], [0.032, 0.032], 7)
		MeshKit.plate(tool, [Vector2(0.0, 0.92), Vector2(0.13, 1.18), Vector2(0.09, 1.42), Vector2(0.0, 1.72), Vector2(-0.09, 1.42), Vector2(-0.13, 1.18)], 0.06, 0.03))
	WeaponGrip.equip(character, spear)


## Morvane: o castelão que virou parte do castelo. Ameias na cabeça, molho de chaves e uma chave do tamanho de um homem.
func _dress_castellan() -> void:
	var rock := ElfKit.stone(true)
	var gold := ElfKit.gold()
	var head := _winged_helm("castellan_helm", rock, 0.42)
	_part(head, "castellan_crown", rock, func(tool: SurfaceTool) -> void:
		for i in 8:
			var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 8.0)
			MeshKit.box(tool, Transform3D(Basis(Vector3.UP, TAU * i / 8.0), way * 0.15 + Vector3(0, 0.3, 0.01)), Vector3(0.085, 0.14, 0.05))
		MeshKit.lathe(tool, [Vector2(0.17, 0.2), Vector2(0.175, 0.26), Vector2(0.14, 0.26)], 10))
	var chest := _stone_armor(1.5)
	_part(chest, "castellan_towers", rock, func(tool: SurfaceTool) -> void:
		for side: float in [-1.0, 1.0]:
			var at := Vector3(side * 0.27, 0.16, 0)
			MeshKit.lathe(tool, [Vector2(0.12, -0.06), Vector2(0.1, 0.0), Vector2(0.1, 0.2), Vector2(0.13, 0.22), Vector2(0.13, 0.27), Vector2(0.0, 0.27)], 8, Color.WHITE, at)
			MeshKit.lathe(tool, [Vector2(0.11, 0.27), Vector2(0.0, 0.5)], 8, Color(0.6, 0.66, 0.9), at))
	_part(chest, "castellan_windows", _glow(2.0), func(tool: SurfaceTool) -> void:
		for side: float in [-1.0, 1.0]:
			for i in 4:
				var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 4.0 + 0.4)
				MeshKit.box(tool, Transform3D(Basis(Vector3.UP, TAU * i / 4.0 + 0.4), Vector3(side * 0.27, 0.27, 0) + way * 0.1), Vector3(0.03, 0.07, 0.02)))
	_part(_on_bone("pelvis"), "castellan_keys", gold, func(tool: SurfaceTool) -> void:
		MeshKit.hoop(tool, Vector3(0.2, -0.05, 0.12), 0.09, 0.012, 0.0, TAU, Basis(Vector3.UP, 0.5))
		for i in 5:
			_key(tool, Vector3(0.2 + (i - 2) * 0.03, -0.14, 0.12), Vector3((i - 2) * 0.18, -1.0, 0.1).normalized(), 0.2))
	var key := Node3D.new()
	_part(key, "castellan_key", gold, func(tool: SurfaceTool) -> void:
		MeshKit.tube(tool, [Vector3(0, -0.75, 0), Vector3(0, 1.15, 0)], [0.036, 0.04], 8)
		MeshKit.hoop(tool, Vector3(0, -0.92, 0), 0.16, 0.034, 0.0, TAU)
		for i in 3:
			MeshKit.lathe(tool, [Vector2(0.036, -0.04), Vector2(0.065, 0.0), Vector2(0.036, 0.04)], 8, Color.WHITE, Vector3(0, 0.55 + i * 0.11, 0))
		for step: Array in [[1.08, 0.34], [0.94, 0.2], [0.8, 0.3]]:
			MeshKit.box(tool, Transform3D(Basis.IDENTITY, Vector3(float(step[1]) / 2.0, step[0], 0)), Vector3(step[1], 0.09, 0.07)))
	_part(key, "castellan_key_glow", _glow(1.8), func(tool: SurfaceTool) -> void: ElfKit.gem(tool, Vector3(0, -0.92, 0), 0.2, 0.05))
	WeaponGrip.equip(character, key)
	_add_own_light(TONES[kind], 1.5, 7.0)


static func _key(tool: SurfaceTool, at: Vector3, way: Vector3, length: float) -> void:
	var side := way.cross(Vector3.BACK).normalized()
	MeshKit.tube(tool, [at, at + way * length], [0.008, 0.008], 5)
	for t: float in [0.75, 0.95]:
		MeshKit.tube(tool, [at + way * length * t, at + way * length * t + side * length * 0.22], [0.009, 0.009], 5)


## Naevra: a rainha que ficou. Coroa de galhos secos, meia-lua apagada nas costas e um manto de céu sem estrelas.
func _dress_naevra() -> void:
	var silver := ElfKit.silver()
	var veil := MonsterVisual.ethereal(Color("#1a1238"), Color("#b08cff"), 0.75)
	var head := _on_bone("Head")
	_eyes(head, 2.6)
	_ears(head)
	_part(head, "naevra_crown", ElfKit.bark(true), func(tool: SurfaceTool) -> void:
		MeshKit.hoop(tool, Vector3(0, 0.215, 0.005), 0.122, 0.018, 0.0, TAU, FLAT)
		for i in 9:
			var angle := lerpf(-2.5, 2.5, i / 8.0) + PI
			var way := Vector3(sin(angle), 0, cos(angle))
			var root := Vector3(0, 0.22, 0) + way * 0.12
			var tall := 0.46 - absf(i - 4) * 0.055
			MeshKit.tube(tool, [root, root + way * 0.08 + Vector3.UP * tall * 0.4, root + way * 0.05 + Vector3.UP * tall * 0.75, root + way * 0.12 + Vector3.UP * tall], [0.022, 0.017, 0.011, 0.001], 6)
			MeshKit.tube(tool, [root + way * 0.07 + Vector3.UP * tall * 0.45, root + way * 0.2 + Vector3.UP * tall * 0.62], [0.011, 0.001], 5))
	_part(head, "naevra_thorn_glow", _glow(2.0), func(tool: SurfaceTool) -> void:
		ElfKit.gem(tool, Vector3(0, 0.24, 0.13), 0.09, 0.022)
		for i: int in [1, 3, 5, 7]:
			var angle := lerpf(-2.5, 2.5, i / 8.0) + PI
			ElfKit.gem(tool, Vector3(sin(angle) * 0.17, 0.34, cos(angle) * 0.17), 0.06, 0.014))
	var chest := _on_bone("spine_03")
	_hollow_heart(chest)
	_part(chest, "naevra_bodice", silver, func(tool: SurfaceTool) -> void:
		for side: float in [-1.0, 1.0]:
			for k in 5:
				ElfKit.blade(tool, Vector3(side * 0.12, 0.16 - k * 0.015, 0.02 - k * 0.012), Vector3(side, 0.85 - k * 0.36, -0.25).normalized(), Vector3(0, 0.6, 0.7).normalized(), 0.36 - k * 0.03, 0.12, Color.WHITE.darkened(0.05 * k), 0.0))
	_part(chest, "naevra_cape", veil, func(tool: SurfaceTool) -> void: _cape(tool, 0.24, 0.7, 1.25))
	_part(chest, "naevra_stars", _glow(1.6), func(tool: SurfaceTool) -> void:
		for i in 26:
			var t := fmod(i * 0.381, 1.0)
			var side := sin(i * 2.4) * lerpf(0.18, 0.6, t)
			ElfKit.gem(tool, Vector3(side, 0.1 - t * 1.15, -0.235 - t * 0.16 + absf(side) * 0.12), 0.04 + 0.02 * (i % 3), 0.01))
	var moon := Node3D.new()
	moon.position = Vector3(0, 0.32, -0.34)
	chest.add_child(moon)
	_part(moon, "naevra_moon", silver, func(tool: SurfaceTool) -> void:
		MeshKit.plate(tool, ElfKit.crescent(0.62, 0.52), 0.045, 0.02))
	_part(moon, "naevra_moon_rim", _glow(1.8), func(tool: SurfaceTool) -> void:
		MeshKit.hoop(tool, Vector3.ZERO, 0.66, 0.01, PI / 3.0 + PI, PI / 3.0 + PI + TAU * 0.8, Basis.IDENTITY, 5))
	_part(_on_bone("pelvis"), "naevra_skirt", ElfKit.leaf(), func(tool: SurfaceTool) -> void:
		for ring in 3:
			for i in 11:
				var way := Vector3.BACK.rotated(Vector3.UP, TAU * (i + 0.5 * ring) / 11.0)
				ElfKit.blade(tool, way * (0.13 + 0.03 * ring) + Vector3(0, 0.05 - 0.13 * ring, 0), (Vector3.DOWN + way * (0.26 + 0.08 * ring)).normalized(), way, 0.58, 0.22, [Color("#2c2450"), Color("#46367a"), Color("#1f1a38")][(i + ring) % 3], -0.05))
	var scythe := Node3D.new()
	_part(scythe, "naevra_staff", ElfKit.bark(true), func(tool: SurfaceTool) -> void:
		ElfKit.braid(tool, ElfKit.curve([Vector3(0, -0.95, 0), Vector3(0.02, 0, 0), Vector3(-0.02, 0.8, 0), Vector3(0, 1.2, 0)], 5), 0.038, 3, 14.0, 0.8))
	_part(scythe, "naevra_blade", silver, func(tool: SurfaceTool) -> void:
		MeshKit.plate(tool, ElfKit.crescent(0.4, 0.33), 0.04, 0.02, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, 1.45, 0))))
	_part(scythe, "naevra_core", _glow(2.4), func(tool: SurfaceTool) -> void: ElfKit.gem(tool, Vector3(0, 1.45, 0), 0.34, 0.075))
	WeaponGrip.equip(character, scythe)
	_add_own_light(TONES[kind], 1.6, 8.0)
	Steampunk.add_halo(self, Vector3(0, 1.4, 0), TONES[kind], 2.4)
