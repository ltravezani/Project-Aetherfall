class_name ElfGear
extends RefCounted
## O que faz de uma pessoa um elfo de Ysmerel: orelhas em folha, a luz no peito e enfeites de prata, folha e pétala.
## Os Semluz têm o peito vazio, a orelha rachada e cacos de vidro escuro.

const GLASS := Color("#8a6cff")
const ON_BROW: PackedStringArray = ["circlet", "circlet_gem", "crown", "crown_gems", "flowers"]
const HEART := Vector3(0, 0.1, 0.125)


static func dress(character: CharacterModel, pieces: Array, cape := Color.WHITE) -> void:
	for piece: String in pieces:
		match piece:
			"ears", "ears_dusk":
				_part(_hang(character, "Head"), "ears", _skin(character.parts_tint), _ears)
			"heart":
				var chest := _hang(character, "spine_03")
				_part(chest, "heart", ElfKit.glow(ElfKit.DEW, 2.2), _heart)
				Steampunk.add_halo(chest, HEART + Vector3(0, 0, 0.05), ElfKit.DEW, 0.5)
			"hollow":
				_part(_hang(character, "spine_03"), "hollow", ElfKit.glow(GLASS, 0.5), _hollow)
			"circlet":
				var head := _hang(character, "Head")
				_part(head, "circlet", ElfKit.silver(), _circlet)
				_part(head, "circlet_gem", ElfKit.glow(ElfKit.DEW, 1.6), _circlet_gem)
			"crown":
				var head := _hang(character, "Head")
				_part(head, "crown", ElfKit.silver(), _crown)
				_part(head, "crown_gems", ElfKit.glow(ElfKit.DAWN, 1.7), _crown_gems)
			"flowers":
				_part(_hang(character, "Head"), "flowers", ElfKit.leaf(), _flowers)
			"petals":
				_part(_hang(character, "spine_03"), "petals", ElfKit.leaf(), _petals)
			"leaves":
				_part(_hang(character, "spine_03"), "leaves", ElfKit.leaf(), _leaves)
			"shards":
				var chest := _hang(character, "spine_03")
				_part(chest, "shards", Surface.polished(Color("#4a4068")), _shards)
				_part(chest, "shard_edges", ElfKit.glow(GLASS, 1.1), _shard_edges)
			"cape":
				_part(_hang(character, "spine_03"), "cape", MeshKit.matte(cape), _cape)


static func _hang(character: CharacterModel, bone: String) -> Node3D:
	var holder := Node3D.new()
	character.attach_to_bone(holder, bone)
	return holder


static func _skin(tone: Color) -> Material:
	return MeshKit.matte(Color("#d9a07c") * tone)


static func _part(parent: Node3D, id: String, material: Material, shape: Callable) -> void:
	var shelf := MeshKit.shelf("elf")
	if not shelf.has("gear_" + id):
		var tool := MeshKit.begin()
		shape.call(tool)
		shelf["gear_" + id] = tool.commit()
	var node := MeshInstance3D.new()
	node.mesh = shelf["gear_" + id]
	node.material_override = material
	if id in ON_BROW:
		# Assentado na testa, por fora do cabelo.
		node.transform = Transform3D(Basis.from_scale(Vector3(1.05, 1.0, 1.05)), Vector3(0, -0.05, 0.004))
	parent.add_child(node)


static func _ears(tool: SurfaceTool) -> void:
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(side * 0.078, 0.095, 0.0)
		MeshKit.tube(tool, [foot + Vector3(-side * 0.02, -0.012, 0.012), foot + Vector3(side * 0.018, 0.006, -0.012), foot + Vector3(side * 0.05, 0.03, -0.05), foot + Vector3(side * 0.078, 0.058, -0.098)], [0.014, 0.023, 0.015, 0.001], 6)


static func _heart(tool: SurfaceTool) -> void:
	ElfKit.gem(tool, HEART, 0.075, 0.022)


static func _hollow(tool: SurfaceTool) -> void:
	for i in 5:
		var way := Vector3.UP.rotated(Vector3.BACK, TAU * i / 5.0 + 0.3)
		MeshKit.tube(tool, [HEART + way * 0.012, HEART + way * 0.04 + Vector3(0.006, 0, -0.004), HEART + way * 0.075 + Vector3(-0.004, 0, -0.014)], [0.006, 0.005, 0.001], 4)


static func _circlet(tool: SurfaceTool) -> void:
	MeshKit.hoop(tool, Vector3(0, 0.215, 0.005), 0.118, 0.008, 0.0, TAU, Basis(Vector3.RIGHT, PI / 2.0 - 0.18), 5)
	MeshKit.tube(tool, [Vector3(-0.05, 0.232, 0.112), Vector3(0, 0.205, 0.13), Vector3(0.05, 0.232, 0.112)], [0.004, 0.008, 0.004], 5)


static func _circlet_gem(tool: SurfaceTool) -> void:
	ElfKit.gem(tool, Vector3(0, 0.226, 0.134), 0.042, 0.012)


## Coroa de galhos de prata, aberta na frente.
static func _crown(tool: SurfaceTool) -> void:
	_circlet(tool)
	for i in 7:
		var angle := lerpf(-2.0, 2.0, i / 6.0) + PI
		var way := Vector3(sin(angle), 0, cos(angle))
		var foot := Vector3(0, 0.235, 0.0) + way * 0.112
		var tall := 0.1 + 0.07 * cos((i - 3) * 0.45)
		MeshKit.tube(tool, [foot, foot + way * 0.03 + Vector3.UP * tall * 0.6, foot + way * 0.015 + Vector3.UP * tall], [0.009, 0.006, 0.001], 5)
		MeshKit.tube(tool, [foot + way * 0.02 + Vector3.UP * tall * 0.4, foot + way * 0.075 + Vector3.UP * tall * 0.66], [0.005, 0.001], 4)


static func _crown_gems(tool: SurfaceTool) -> void:
	_circlet_gem(tool)
	for i in 7:
		var angle := lerpf(-2.0, 2.0, i / 6.0) + PI
		var way := Vector3(sin(angle), 0, cos(angle))
		ElfKit.gem(tool, Vector3(0, 0.245 + 0.1 + 0.07 * cos((i - 3) * 0.45), 0.0) + way * 0.127, 0.03, 0.009)


static func _flowers(tool: SurfaceTool) -> void:
	for i in 11:
		var angle := TAU * i / 11.0
		var way := Vector3(sin(angle), 0, cos(angle))
		var at := Vector3(0, 0.222 + 0.02 * cos(angle + PI), 0.0) + way * 0.116
		if i % 3 == 2:
			ElfKit.blade(tool, at, (way + Vector3.UP * 0.8).normalized(), way, 0.09, 0.04, ElfKit.LEAF)
		else:
			ElfKit.flower(tool, at, (way + Vector3.UP * 0.5).normalized(), 0.1, [ElfKit.ROSE, Color("#fff4e8"), ElfKit.DAWN][i % 3])


static func _petals(tool: SurfaceTool) -> void:
	for ring in 2:
		for i in 9:
			var way := Vector3.BACK.rotated(Vector3.UP, TAU * (i + 0.5 * ring) / 9.0)
			ElfKit.blade(tool, Vector3(0, 0.2 - ring * 0.02, 0.0) + way * 0.07 * Vector3(1.1, 1, 0.9), (way + Vector3.DOWN * (0.35 + 0.3 * ring)).normalized(), (Vector3.UP + way * 0.5).normalized(), 0.14 + 0.03 * ring, 0.085, Color("#fff0f2") if ring == 0 else Color("#f4c4d4"), 0.12)


static func _leaves(tool: SurfaceTool) -> void:
	for side: float in [-1.0, 1.0]:
		for i in 4:
			var way := Vector3(side, -0.25 - i * 0.22, (i - 1.5) * 0.32).normalized()
			ElfKit.blade(tool, Vector3(side * 0.1, 0.175 - i * 0.012, (i - 1.5) * 0.03), way, (Vector3.UP + Vector3(side * 0.5, 0, 0)).normalized(), 0.2, 0.1, ElfKit.LEAF.lightened(0.12 * (i % 3)), 0.14)


static func _shards(tool: SurfaceTool) -> void:
	for side: float in [-1.0, 1.0]:
		for i in 4:
			MeshKit.crystal(tool, Vector3(side * 0.14, 0.13, (i - 1.5) * 0.05), Vector3(side * 0.9, 0.8 - i * 0.12, (i - 1.5) * 0.45).normalized(), 0.2 - absf(i - 1.5) * 0.03, 0.026, Color.WHITE)


static func _shard_edges(tool: SurfaceTool) -> void:
	for side: float in [-1.0, 1.0]:
		for i in 3:
			MeshKit.crystal(tool, Vector3(side * 0.15, 0.14, (i - 1.0) * 0.06), Vector3(side * 0.7, 1.0, (i - 1.0) * 0.5).normalized(), 0.14, 0.012, Color.WHITE)


## Capa curta em forma de folha, presa nos ombros.
static func _cape(tool: SurfaceTool) -> void:
	const ROWS := 6
	for face in 2:
		for row in ROWS:
			for column in 4:
				var quad := [_cape_point(row, column), _cape_point(row, column + 1), _cape_point(row + 1, column + 1), _cape_point(row + 1, column)]
				if face == 1:
					quad.reverse()
				MeshKit.quad(tool, quad[0], quad[1], quad[2], quad[3], Color.WHITE.darkened(0.05 * row + (0.22 if face == 1 else 0.0)))


static func _cape_point(row: int, column: int) -> Vector3:
	var t := row / 6.0
	var side := (column - 2) / 2.0
	var width := lerpf(0.17, 0.27, minf(1.0, t * 1.6)) * (1.0 - maxf(0.0, t - 0.7) * 1.5)
	return Vector3(side * width, 0.19 - t * 0.86 + absf(side) * 0.05 * t, -0.115 - t * 0.13 - (1.0 - side * side) * 0.03)
