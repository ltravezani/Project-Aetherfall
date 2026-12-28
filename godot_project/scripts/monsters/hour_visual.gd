class_name HourVisual
extends DressedVisual
## Servos humanoides do Relógio sem Dono: ferro negro, mostradores e luz de hora parada.
## "kind": sentinel, smith, shade; hours, minutes e seconds são os três Ponteiros; ringer é o Sineiro das Três Horas.

const VIOLET := Color("#a96bff")
const EMBER := Color("#ff8a3a")
const TEAL := Color("#5cf2d6")
const NOON := Color("#ffd27a")
const BLACK_IRON := Color("#4b4860")
const STEEL := Color("#a9b2c8")
const TONES := {
	"sentinel": VIOLET, "smith": EMBER, "shade": Color("#8fb8ff"), "hours": EMBER, "minutes": TEAL, "seconds": Color("#d9c8ff"), "ringer": NOON,
}

@export_enum("sentinel", "smith", "shade", "hours", "minutes", "seconds", "ringer") var kind := "sentinel"

var _faces: Array[ClockFace] = []


func _init() -> void:
	_meshes = MeshKit.shelf("hour")


func _ready() -> void:
	super()
	call("_dress_" + kind)


func set_phase(phase: int) -> void:
	for face in _faces:
		face.pace = 1.0 + 1.6 * phase
	_light.light_energy = 1.5 + 0.8 * phase
	character.glow = 0.08 + 0.08 * phase
	character.set_flash(0.0)


func die() -> float:
	for face in _faces:
		face.set_process(false)
	var tone: Color = TONES[kind]
	Vfx.shockwave(self, global_position, 1.7 * scale.x, Color(tone, 0.9), 0.45)
	SkillFx.burst(self, global_position + Vector3.UP * scale.x, "star" if kind == "shade" else "gear", tone if kind == "shade" else Steampunk.BRASS, 10)
	Sfx.play("crystal" if kind in ["shade", "minutes"] else "break", self, -8.0, 0.2)
	return super()


# --- Peças comuns ----------------------------------------------------------------------------


func _glow(strength := 1.6) -> Material:
	return MeshKit.matte(TONES[kind], strength)


func _box(tool: SurfaceTool, at: Vector3, size: Vector3, turn := Vector3.ZERO) -> void:
	MeshKit.box(tool, Transform3D(Basis.from_euler(turn), at), size)


## Mostrador preso a uma peça; os ponteiros aceleram com as fases dos chefes.
func _dial(parent: Node3D, at: Vector3, radius: float, rim: Material, light: Material) -> ClockFace:
	var face := ClockFace.create(radius, rim, light)
	face.position = at
	parent.add_child(face)
	_faces.append(face)
	return face


## Couraça de placas sobrepostas e ombreiras altas.
func _armor(iron: Material, trim: Material) -> Node3D:
	var chest := _on_bone("spine_03")
	_part(chest, "cuirass", iron, func(tool: SurfaceTool) -> void:
		MeshKit.lathe(tool, [Vector2(0.17, -0.24), Vector2(0.215, -0.13), Vector2(0.23, 0.04), Vector2(0.18, 0.16), Vector2(0.1, 0.2)], 10))
	_part(chest, "pauldrons", iron, func(tool: SurfaceTool) -> void:
		for side: float in [-1.0, 1.0]:
			for k in 3:
				_box(tool, Vector3(side * (0.2 + k * 0.045), 0.17 - k * 0.055, -0.01), Vector3(0.17, 0.035, 0.24 - k * 0.02), Vector3(0, 0, -side * (0.35 + k * 0.28))))
	_part(chest, "trim", trim, func(tool: SurfaceTool) -> void:
		for y: float in [-0.16, 0.12]:
			MeshKit.hoop(tool, Vector3(0, y, 0), 0.215, 0.013, 0.0, TAU, FLAT))
	return chest


# --- Monstros --------------------------------------------------------------------------------


## Sentinela de Ferro Negro: elmo fechado com um risco violeta, mostrador no peito e lança de lâmina dupla.
func _dress_sentinel() -> void:
	var iron := _metal(BLACK_IRON)
	var brass := _metal(Steampunk.BRASS)
	var head := _on_bone("Head")
	_part(head, "sentinel_helm", iron, func(tool: SurfaceTool) -> void:
		MeshKit.lathe(tool, [Vector2(0.12, -0.05), Vector2(0.15, 0.0), Vector2(0.158, 0.14), Vector2(0.13, 0.24), Vector2(0.06, 0.3), Vector2(0.0, 0.31)], 8, Color.WHITE, Vector3(0, 0, 0.02))
		for side: float in [-1.0, 1.0]:
			_box(tool, Vector3(side * 0.15, 0.18, -0.02), Vector3(0.025, 0.2, 0.13), Vector3(-0.3, 0, side * 0.12)))
	_part(head, "sentinel_eye", _glow(2.0), func(tool: SurfaceTool) -> void:
		_box(tool, Vector3(0, 0.115, 0.172), Vector3(0.2, 0.026, 0.025))
		_box(tool, Vector3(0, 0.03, 0.17), Vector3(0.02, 0.12, 0.02)))
	var chest := _armor(iron, brass)
	_dial(chest, Vector3(0, 0.0, 0.225), 0.085, brass, _glow())
	var spear := Node3D.new()
	_part(spear, "sentinel_shaft", iron, func(tool: SurfaceTool) -> void: MeshKit.tube(tool, [Vector3(0, -0.95, 0), Vector3(0, 0.95, 0)], [0.024, 0.024], 7))
	_part(spear, "sentinel_blade", _metal(STEEL), func(tool: SurfaceTool) -> void:
		MeshKit.plate(tool, [Vector2(-0.05, 0.9), Vector2(-0.12, 1.12), Vector2(-0.03, 1.52), Vector2(-0.015, 1.0)], 0.028, 0.014)
		MeshKit.plate(tool, [Vector2(0.05, 0.9), Vector2(0.015, 1.0), Vector2(0.03, 1.38), Vector2(0.1, 1.08)], 0.028, 0.014))
	_part(spear, "sentinel_core", _glow(1.8), func(tool: SurfaceTool) -> void: MeshKit.crystal(tool, Vector3(0, 0.94, 0), Vector3.UP, 0.42, 0.018, Color.WHITE))
	WeaponGrip.equip(character, spear)


## Forjador sem Rosto: fornalha no lugar do peito, máscara lisa, chaminé nas costas e uma bigorna por martelo.
func _dress_smith() -> void:
	var iron := _metal(BLACK_IRON.lightened(0.05))
	var copper := _metal(Steampunk.COPPER)
	var head := _on_bone("Head")
	_part(head, "smith_mask", iron, func(tool: SurfaceTool) -> void:
		MeshKit.lathe(tool, [Vector2(0.13, -0.08), Vector2(0.165, 0.0), Vector2(0.17, 0.2), Vector2(0.13, 0.28), Vector2(0.0, 0.3)], 12, Color.WHITE, Vector3(0, 0, 0.02)))
	_part(head, "smith_bolts", copper, func(tool: SurfaceTool) -> void:
		MeshKit.hoop(tool, Vector3(0, 0.02, 0.02), 0.17, 0.016, 0.0, TAU, FLAT)
		MeshKit.hoop(tool, Vector3(0, 0.2, 0.02), 0.172, 0.012, 0.0, TAU, FLAT)
		_box(tool, Vector3(0, 0.11, 0.186), Vector3(0.022, 0.2, 0.02)))
	var chest := _on_bone("spine_03")
	_part(chest, "smith_furnace", iron, func(tool: SurfaceTool) -> void:
		MeshKit.lathe(tool, [Vector2(0.24, -0.32), Vector2(0.31, -0.16), Vector2(0.32, 0.06), Vector2(0.24, 0.2), Vector2(0.12, 0.24)], 12)
		for i in 5:
			_box(tool, Vector3((i - 2) * 0.065, -0.04, 0.325 - absf(i - 2) * 0.016), Vector3(0.018, 0.24, 0.03))
		MeshKit.tube(tool, [Vector3(0.13, 0.05, -0.26), Vector3(0.15, 0.45, -0.3), Vector3(0.15, 0.62, -0.3)], [0.075, 0.07, 0.09], 9))
	_part(chest, "smith_fire", _glow(2.2), func(tool: SurfaceTool) -> void:
		_box(tool, Vector3(0, -0.04, 0.292), Vector3(0.3, 0.22, 0.02))
		MeshKit.lathe(tool, [Vector2(0.0, 0.6), Vector2(0.07, 0.6), Vector2(0.0, 0.63)], 8, Color.WHITE, Vector3(0.15, 0, -0.3)))
	_part(chest, "smith_bands", copper, func(tool: SurfaceTool) -> void:
		for y: float in [-0.2, 0.12]:
			MeshKit.hoop(tool, Vector3(0, y, 0), 0.31, 0.022, 0.0, TAU, FLAT)
		for side: float in [-1.0, 1.0]:
			MeshKit.lathe(tool, [Vector2(0.16, -0.06), Vector2(0.17, 0.03), Vector2(0.1, 0.13), Vector2(0.0, 0.16)], 9, Color.WHITE, Vector3(side * 0.32, 0.12, 0)))
	Steampunk.add_plume(chest, Vector3(0.15, 0.7, -0.3), true)
	WeaponGrip.equip(character, _hammer(iron, _glow(1.4), 1.0))


## Martelo de forja com a face em brasa.
func _hammer(iron: Material, fire: Material, size: float) -> Node3D:
	var hammer := Node3D.new()
	_part(hammer, "hammer_shaft", _metal(Color("#6a5240")), func(tool: SurfaceTool) -> void: MeshKit.tube(tool, [Vector3(0, -0.6, 0), Vector3(0, 0.95, 0)], [0.03, 0.034], 8))
	_part(hammer, "hammer_head", iron, func(tool: SurfaceTool) -> void:
		_box(tool, Vector3(0, 0.95, 0), Vector3(0.56, 0.28, 0.28))
		_box(tool, Vector3(0, 0.95, 0), Vector3(0.2, 0.36, 0.34)))
	_part(hammer, "hammer_fire", fire, func(tool: SurfaceTool) -> void:
		for side: float in [-1.0, 1.0]:
			_box(tool, Vector3(side * 0.285, 0.95, 0), Vector3(0.03, 0.22, 0.22)))
	hammer.scale = Vector3.ONE * size
	var holder := Node3D.new()
	holder.add_child(hammer)
	return holder


## Sombra da Hora Parada: quem ficou preso em um minuto. Capa de luz e um relógio de bolso no lugar do coração.
func _dress_shade() -> void:
	var veil := MonsterVisual.ethereal(Color("#241c52"), Color("#8fb8ff"), 0.9)
	var chest := _on_bone("spine_03")
	_part(chest, "shade_cape", veil, func(tool: SurfaceTool) -> void: _cape(tool, 0.2, 0.32, 0.95))
	_part(chest, "shade_ribbons", veil, func(tool: SurfaceTool) -> void:
		for i in 6:
			var angle := (i - 2.5) * 0.42
			var root := Vector3(sin(angle) * 0.19, 0.0, cos(angle) * 0.17)
			MeshKit.tube(tool, [root, root + Vector3(sin(angle) * 0.1, -0.4, 0.06), root + Vector3(sin(angle) * 0.04, -0.85, -0.02)], [0.035, 0.04, 0.004], 5))
	_dial(chest, Vector3(0, 0.02, 0.2), 0.11, _metal(Steampunk.BRASS), _glow(1.8))
	var head := _on_bone("Head")
	_part(head, "shade_eyes", _glow(2.4), func(tool: SurfaceTool) -> void:
		for side: float in [-1.0, 1.0]:
			_box(tool, Vector3(side * 0.05, 0.1, 0.15), Vector3(0.05, 0.016, 0.02), Vector3(0, 0, side * 0.25)))
	Steampunk.add_halo(self, Vector3(0, 1.2, 0), TONES[kind], 1.8)


# --- Ponteiros -------------------------------------------------------------------------------


## Primor: o mais pesado dos três. Fornalha, coroa de chaminés e o ponteiro das horas virado em malho.
func _dress_hours() -> void:
	_dress_smith()
	var brass := _metal(Steampunk.BRASS)
	var head := _on_bone("Head")
	_part(head, "hours_crown", brass, func(tool: SurfaceTool) -> void:
		MeshKit.hoop(tool, Vector3(0, 0.24, 0.02), 0.15, 0.022, 0.0, TAU, FLAT)
		for i in 7:
			var angle := TAU * i / 7.0
			var root := Vector3(sin(angle) * 0.15, 0.24, cos(angle) * 0.15 + 0.02)
			MeshKit.tube(tool, [root, root + Vector3(sin(angle) * 0.03, 0.2, cos(angle) * 0.03)], [0.032, 0.026], 7))
	_part(head, "hours_flames", _glow(2.2), func(tool: SurfaceTool) -> void:
		for i in 7:
			var angle := TAU * i / 7.0
			MeshKit.crystal(tool, Vector3(sin(angle) * 0.18, 0.43, cos(angle) * 0.18 + 0.02), Vector3.UP, 0.12, 0.025, Color.WHITE)
		_box(tool, Vector3(0, 0.12, 0.196), Vector3(0.2, 0.03, 0.02)))
	var chest := _on_bone("spine_03")
	var back := _dial(chest, Vector3(0, 0.15, -0.42), 0.55, brass, _glow(1.2))
	back.rotation.y = PI
	_part(chest, "hours_cape", MeshKit.matte(Color("#3a1712")), func(tool: SurfaceTool) -> void: _cape(tool, 0.3, 0.42, 0.95))
	_add_own_light(TONES[kind], 1.6)


## Verdana: a jardineira de vidro. Saia de folhas, coroa de pétalas e uma foice fina como um ponteiro.
func _dress_minutes() -> void:
	var glass := MonsterVisual.ethereal(Color("#15686c"), Color("#d2fff6"), 0.85)
	var silver := _metal(STEEL)
	var head := _on_bone("Head")
	_part(head, "minutes_crown", glass, func(tool: SurfaceTool) -> void:
		for i in 11:
			var angle := PI * (i - 5) / 6.5
			MeshKit.crystal(tool, Vector3(sin(angle) * 0.12, 0.17, cos(angle) * 0.1), Vector3(sin(angle) * 0.8, 1.0, cos(angle) * 0.35 - 0.2).normalized(), 0.36 - absf(i - 5) * 0.03, 0.034, Color.WHITE))
	_part(head, "minutes_mask", silver, func(tool: SurfaceTool) -> void:
		MeshKit.lathe(tool, [Vector2(0.09, -0.06), Vector2(0.135, 0.02), Vector2(0.14, 0.15), Vector2(0.1, 0.22), Vector2(0.0, 0.25)], 12, Color.WHITE, Vector3(0, 0, 0.025)))
	_part(head, "minutes_eyes", _glow(2.2), func(tool: SurfaceTool) -> void:
		for side: float in [-1.0, 1.0]:
			_box(tool, Vector3(side * 0.055, 0.1, 0.16), Vector3(0.06, 0.014, 0.02), Vector3(0, side * 0.35, side * 0.3)))
	var hips := _on_bone("pelvis")
	_part(hips, "minutes_skirt", glass, func(tool: SurfaceTool) -> void:
		for i in 18:
			var angle := TAU * i / 18.0
			var way := Vector3(sin(angle), 0, cos(angle))
			MeshKit.crystal(tool, way * 0.15, (way * (0.42 if i % 2 == 0 else 0.62) + Vector3.DOWN).normalized(), 0.68 if absf(angle_difference(angle, 0.0)) > 0.5 else 0.34, 0.06, Color.WHITE))
	var chest := _on_bone("spine_03")
	_part(chest, "minutes_bodice", silver, func(tool: SurfaceTool) -> void:
		MeshKit.lathe(tool, [Vector2(0.13, -0.24), Vector2(0.17, -0.12), Vector2(0.19, 0.04), Vector2(0.14, 0.14), Vector2(0.09, 0.18)], 12))
	_part(chest, "minutes_leaves", glass, func(tool: SurfaceTool) -> void:
		for side: float in [-1.0, 1.0]:
			for k in 6:
				MeshKit.crystal(tool, Vector3(side * (0.15 + k * 0.012), 0.14 - k * 0.03, -0.12), Vector3(side * (0.6 + k * 0.25), 1.1 - k * 0.3, -0.5).normalized(), 0.75 - k * 0.07, 0.07, Color.WHITE))
	_dial(chest, Vector3(0, 0.0, 0.2), 0.09, _metal(Steampunk.BRASS), _glow())
	var scythe := Node3D.new()
	_part(scythe, "minutes_shaft", silver, func(tool: SurfaceTool) -> void: MeshKit.tube(tool, [Vector3(0, -0.95, 0), Vector3(0, 1.1, 0)], [0.018, 0.022], 7))
	_part(scythe, "minutes_blade", _glow(1.3), func(tool: SurfaceTool) -> void:
		MeshKit.plate(tool, [Vector2(-0.05, 1.0), Vector2(0.3, 1.22), Vector2(0.72, 1.2), Vector2(1.05, 0.98), Vector2(0.68, 1.1), Vector2(0.3, 1.08)], 0.026, 0.014)
		MeshKit.crystal(tool, Vector3(0, 1.08, 0), Vector3.UP, 0.5, 0.03, Color.WHITE))
	WeaponGrip.equip(character, scythe)
	_add_own_light(TONES[kind], 1.6)


## Instante: magro e veloz, com um rastro de fitas, um olho só e duas agulhas.
func _dress_seconds() -> void:
	var silver := _metal(Color("#d5daea"))
	var veil := MonsterVisual.ethereal(Color("#3a2a7a"), Color("#efe6ff"), 0.95)
	var head := _on_bone("Head")
	_part(head, "seconds_helm", silver, func(tool: SurfaceTool) -> void:
		MeshKit.lathe(tool, [Vector2(0.1, -0.07), Vector2(0.14, 0.0), Vector2(0.142, 0.16), Vector2(0.1, 0.25), Vector2(0.0, 0.29)], 14, Color.WHITE, Vector3(0, 0, 0.02))
		MeshKit.plate(tool, [Vector2(-0.12, 0.13), Vector2(-0.3, 0.3), Vector2(-0.5, 0.36), Vector2(-0.3, 0.42), Vector2(-0.06, 0.33), Vector2(0.1, 0.17)], 0.03, 0.012, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3.ZERO)))
	_part(head, "seconds_eye", _glow(2.6), func(tool: SurfaceTool) -> void:
		MeshKit.lathe(tool, [Vector2(0.0, -0.045), Vector2(0.045, 0.0), Vector2(0.0, 0.045)], 12, Color.WHITE, Vector3(0, 0.09, 0.15)))
	var chest := _on_bone("spine_03")
	_part(chest, "seconds_plate", silver, func(tool: SurfaceTool) -> void:
		MeshKit.lathe(tool, [Vector2(0.12, -0.24), Vector2(0.16, -0.12), Vector2(0.185, 0.05), Vector2(0.13, 0.15), Vector2(0.09, 0.19)], 12))
	_part(chest, "seconds_scarf", veil, func(tool: SurfaceTool) -> void:
		MeshKit.hoop(tool, Vector3(0, 0.18, 0), 0.12, 0.045, 0.0, TAU, FLAT)
		for i in 5:
			var x := (i - 2) * 0.09
			MeshKit.tube(tool, [Vector3(x * 0.4, 0.18, -0.13), Vector3(x, 0.08, -0.5), Vector3(x * 1.6, 0.1 - absf(x), -0.95), Vector3(x * 2.0, -0.1, -1.35)], [0.03, 0.045, 0.035, 0.004], 5))
	_dial(chest, Vector3(0, 0.02, 0.195), 0.1, _metal(Steampunk.BRASS), _glow(1.8))
	for side: String in ["r", "l"]:
		var needle := Node3D.new()
		_part(needle, "seconds_needle", silver, func(tool: SurfaceTool) -> void:
			MeshKit.tube(tool, [Vector3(0, -0.12, 0), Vector3(0, 0.1, 0)], [0.022, 0.024], 7)
			MeshKit.lathe(tool, [Vector2(0.03, 0.08), Vector2(0.07, 0.11), Vector2(0.03, 0.14)], 10)
			MeshKit.crystal(tool, Vector3(0, 0.12, 0), Vector3.UP, 1.1, 0.03, Color.WHITE))
		if side == "r":
			WeaponGrip.equip(character, needle)
		else:
			var holder := Node3D.new()
			needle.transform = WeaponGrip.hold("l", 0.6)
			holder.add_child(needle)
			character.attach_to_bone(holder, "hand_l")
	_add_own_light(TONES[kind], 1.6)


## O Sineiro: um gigante curvado sob o sino da cidade. O sino cobre a cabeça, e a luz sai das rachaduras.
func _dress_ringer() -> void:
	var bronze := _metal(Color("#b98a4a"))
	var iron := _metal(BLACK_IRON)
	var chest := _on_bone("spine_03")
	_part(chest, "ringer_bell", bronze, func(tool: SurfaceTool) -> void:
		MeshKit.lathe(tool, [Vector2(0.5, -0.32), Vector2(0.52, -0.26), Vector2(0.42, -0.12), Vector2(0.34, 0.12), Vector2(0.3, 0.36), Vector2(0.24, 0.5), Vector2(0.12, 0.57), Vector2(0.0, 0.58)], 22)
		MeshKit.hoop(tool, Vector3(0, 0.66, 0), 0.09, 0.03))
	_part(chest, "ringer_bands", iron, func(tool: SurfaceTool) -> void:
		for band: Array in [[-0.27, 0.515], [0.02, 0.375], [0.36, 0.305]]:
			MeshKit.hoop(tool, Vector3(0, band[0], 0), band[1], 0.022, 0.0, TAU, FLAT)
		for side: float in [-1.0, 1.0]:
			MeshKit.tube(tool, [Vector3(side * 0.1, 0.62, 0), Vector3(side * 0.42, 0.42, -0.05), Vector3(side * 0.5, 0.1, -0.05)], [0.035, 0.04, 0.03], 7))
	_part(chest, "ringer_cracks", _glow(2.2), func(tool: SurfaceTool) -> void:
		# Dois olhos rasgados e uma rachadura que desce até a boca do sino.
		for side: float in [-1.0, 1.0]:
			MeshKit.tube(tool, [Vector3(side * 0.05, 0.28, 0.315), Vector3(side * 0.12, 0.32, 0.29), Vector3(side * 0.18, 0.31, 0.25)], [0.01, 0.026, 0.005], 6)
		MeshKit.tube(tool, [Vector3(0.0, 0.18, 0.34), Vector3(0.05, 0.05, 0.375), Vector3(-0.03, -0.06, 0.41), Vector3(0.04, -0.18, 0.46), Vector3(0.0, -0.3, 0.52)], [0.006, 0.018, 0.014, 0.02, 0.012], 5))
	_dial(chest, Vector3(0, 0.0, -0.44), 0.26, _metal(Steampunk.BRASS), _glow(1.2)).rotation = Vector3(0.35, PI, 0)
	var hips := _on_bone("pelvis")
	_part(hips, "ringer_chains", iron, func(tool: SurfaceTool) -> void:
		for i in 9:
			var angle := TAU * i / 9.0
			for k in 4:
				MeshKit.hoop(tool, Vector3(sin(angle) * (0.24 + k * 0.012), -0.02 - k * 0.1, cos(angle) * (0.22 + k * 0.012)), 0.045, 0.014, 0.0, TAU, Basis(Vector3.UP, angle + PI / 2.0 * (k % 2)), 5))
	var club := Node3D.new()
	_part(club, "ringer_shaft", iron, func(tool: SurfaceTool) -> void: MeshKit.tube(tool, [Vector3(0, -0.5, 0), Vector3(0, 0.85, 0)], [0.03, 0.036], 8))
	_part(club, "ringer_clapper", bronze, func(tool: SurfaceTool) -> void:
		MeshKit.lathe(tool, [Vector2(0.03, 0.62), Vector2(0.11, 0.78), Vector2(0.18, 0.96), Vector2(0.17, 1.1), Vector2(0.09, 1.2), Vector2(0.0, 1.22)], 14))
	_part(club, "ringer_ring", _glow(1.6), func(tool: SurfaceTool) -> void: MeshKit.hoop(tool, Vector3(0, 0.99, 0), 0.182, 0.014, 0.0, TAU, FLAT))
	WeaponGrip.equip(character, club)
	_add_own_light(TONES[kind], 1.8, 8.0)
