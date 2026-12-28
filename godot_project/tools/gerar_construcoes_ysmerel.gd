extends "res://tools/gerar_construcoes_vesper.gd"
## Monta as construções de Ysmerel: a cidade viva de Altacopa, feita de pedra clara, casca e telhados de folha; as
## árvores dos dois lados do rio; as tendas de vidro e cinza dos Semluz; e o que se vê do castelo de Ithravel.
##
##   godot --headless --path godot_project --script res://tools/gerar_construcoes_ysmerel.gd
##
## Como nas outras, a frente olha para +Z e cada construção vira uma malha só. Cria também os materiais ysmerel_*.tres.

const ELF_LOOK := "res://assets/environment/materials/ysmerel_%s.tres"
## Formas -> [tipo em Surface, tom, tamanho do desenho].
const ELF_SHAPES := {
	"casca": ["madeira", Color("#9c8d7c"), 0.45], "breu": ["madeira", Color("#463a50"), 0.6], "pedra": ["pedra", Color("#a3a294"), 0.55], "pedra_noite": ["pedra", Color("#625c7c"), 0.7],
	"prata": ["polido", Color("#b6c8c8"), 1.0], "ouro": ["polido", Color("#d0a658"), 1.0], "madeira": ["madeira", Color("#8a6248"), 0.8], "piso": ["piso", Color("#918f7e"), 0.7],
	"vidro_noite": ["polido", Color("#3c325c"), 1.0], "rocha": ["rocha", Color("#8d9488"), 0.8], "casca_grande": ["madeira", Color("#9c8d7c"), 0.14],
}
const ELF_LIGHTS := {
	"orvalho": [Color("#8cf5d2"), 1.5], "aurora": [Color("#ffd28a"), 1.5], "lua": [Color("#a9c4ff"), 1.5], "noite": [Color("#7a55e6"), 1.15], "seiva": [Color("#5c3fd0"), 1.0],
}
## Copas: cor da folha.
const CROWNS := {"copa_verde": Color("#86b45e"), "copa_rosa": Color("#e58fb0"), "copa_ouro": Color("#e2b050"), "copa_noite": Color("#5a478f")}
const GREEN := Color("#6f9f5c")
const TEAL := Color("#4c9a8a")
const ROSE := Color("#c4809a")
const GOLD := Color("#cf9f52")
const IVORY := Color("#f2ead6")
const ELF_NEARBY := {
	"ysm_lamp": 75.0, "ysm_garland": 75.0, "ysm_bed": 65.0, "ysm_planter": 60.0, "ysm_bench": 55.0, "ysm_stall": 80.0, "ysm_statue": 85.0, "ysm_fence": 65.0, "ysm_sapling": 75.0,
	"brk_thorns": 75.0, "brk_glass": 70.0, "smb_banner": 75.0, "smb_fire": 80.0, "smb_barricade": 80.0, "smb_cache": 60.0, "rui_lamp": 65.0, "rui_column": 80.0, "ysm_reeds": 60.0,
	"ysm_tree_a": 100.0, "ysm_tree_b": 100.0, "ysm_tree_c": 100.0, "brk_tree_a": 95.0, "brk_tree_b": 95.0,
}


func _initialize() -> void:
	_make_materials()
	var wanted := OS.get_cmdline_user_args()
	for id: String in [
		"ysm_house_a", "ysm_house_b", "ysm_house_c", "ysm_tree_house", "ysm_forge", "ysm_shop", "ysm_loom", "ysm_archive", "ysm_fountain", "ysm_arch", "ysm_lamp", "ysm_garland",
		"ysm_tree_a", "ysm_tree_b", "ysm_tree_c", "ysm_sapling", "ysm_bed", "ysm_planter", "ysm_bench", "ysm_stall", "ysm_cascade", "ysm_pavilion", "ysm_statue", "ysm_tower", "ysm_fence", "ysm_tent", "ysm_crown", "ysm_pier", "ysm_reeds", "ysm_workshop",
		"brk_tree_a", "brk_tree_b", "brk_thorns", "brk_glass", "smb_tent", "smb_hall", "smb_banner", "smb_fire", "smb_barricade", "smb_cache", "rui_arch", "rui_column", "rui_wall", "rui_house", "rui_lamp",
		"ith_tower", "ith_wall", "ith_keep",
	]:
		if not wanted.is_empty() and not id in wanted:
			continue
		_rng.seed = hash(id)
		call("_" + id)
		for tool: SurfaceTool in _tools.values():
			tool.index()
		reach = ELF_NEARBY.get(id, 0.0)
		_save(id)
	quit()


func _make_materials() -> void:
	for id: String in ELF_SHAPES:
		var shape: Array = ELF_SHAPES[id]
		_keep(Surface.create(shape[0], shape[1], shape[2]).duplicate(), id)
	for id: String in ELF_LIGHTS:
		_keep(MeshKit.matte(ELF_LIGHTS[id][0], ELF_LIGHTS[id][1]).duplicate(), id)
	for id: String in ["folha", "pano"]:
		var leaf: StandardMaterial3D = MeshKit.matte(Color.WHITE).duplicate()
		leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
		_keep(leaf, id)
	# Fibra de folha: a textura da madeira por baixo da cor de cada pétala.
	var fiber: StandardMaterial3D = Surface.create("madeira", Color(0.74, 0.74, 0.74), 0.32).duplicate()
	fiber.cull_mode = BaseMaterial3D.CULL_DISABLED
	_keep(fiber, "telha")
	var water := ShaderMaterial.new()
	water.shader = load("res://assets/shaders/elf_water.gdshader")
	_keep(water, "agua")
	for id: String in CROWNS:
		var crown: ShaderMaterial = load("res://assets/environment/materials/leaves_normal_tree.tres").duplicate()
		crown.set_shader_parameter("tint", CROWNS[id])
		crown.set_shader_parameter("repaint", 1.0)
		_keep(crown, id)


func _keep(material: Material, id: String) -> void:
	ResourceSaver.save(material, ELF_LOOK % id)
	material.take_over_path(ELF_LOOK % id)
	_looks[id] = material


var _looks: Dictionary[String, Material] = {}


func _on(look: String) -> SurfaceTool:
	var material := _looks[look]
	if not _tools.has(material):
		_tools[material] = MeshKit.begin()
	return _tools[material]


# --- Ferramentas -----------------------------------------------------------------------------


## Tira que segue um perfil (raio, altura) em volta do eixo: uma pétala de telhado. "spans" é a meia largura, em radianos.
func _petal(at: Vector3, angle: float, profile: PackedVector2Array, spans: PackedFloat32Array, color: Color, tip: Color, look := "folha") -> void:
	for i in profile.size() - 1:
		var shade := color.lerp(tip, float(i) / (profile.size() - 1))
		var rows: Array = []
		for k: int in [i, i + 1]:
			var row: Array[Vector3] = []
			for side: float in [-1.0, 0.0, 1.0]:
				var way := Vector3.BACK.rotated(Vector3.UP, angle + side * spans[k])
				row.append(at + way * profile[k].x * (1.0 if side != 0.0 else 1.05) + Vector3.UP * (profile[k].y + (0.05 if side == 0.0 else 0.0)))
			rows.append(row)
		MeshKit.quad(_on(look), rows[1][0], rows[1][1], rows[0][1], rows[0][0], shade)
		MeshKit.quad(_on(look), rows[1][1], rows[1][2], rows[0][2], rows[0][1], shade.darkened(0.1))


## Telhado em botão: duas ordens de pétalas, a de cima por fora da de baixo, com a nervura de cada uma.
func _bud_roof(at: Vector3, radius: float, tall: float, count: int, color: Color, tip: Color, curl := 0.35) -> void:
	var full := TAU / count * 0.56
	var low := PackedVector2Array([Vector2(radius * 1.36, curl * tall * 0.28), Vector2(radius * 1.2, 0.0), Vector2(radius * 1.02, tall * 0.13), Vector2(radius * 0.72, tall * 0.42), Vector2(radius * 0.44, tall * 0.64)])
	var high := PackedVector2Array([Vector2(radius * 0.98, tall * 0.4 + curl * tall * 0.16), Vector2(radius * 0.84, tall * 0.36), Vector2(radius * 0.62, tall * 0.56), Vector2(radius * 0.34, tall * 0.76), Vector2(radius * 0.12, tall * 0.94), Vector2(0.02, tall * 1.08)])
	for i in count:
		_petal(at + Vector3.DOWN * 0.07, TAU * (i + 0.5) / count, low, [full * 0.02, full * 0.8, full, full, full], color.darkened(0.28), color.darkened(0.2), "telha")
		_petal(at, TAU * i / count, low, [full * 0.02, full * 0.72, full * 0.94, full, full], color.darkened(_rng.randf() * 0.1), color.lerp(tip, 0.45), "telha")
		_vein(at, TAU * i / count, low, tip)
	for i in count:
		_petal(at, TAU * (i + 0.5) / count, high, [full * 0.02, full * 0.74, full, full, full, full], color.lerp(tip, 0.35).darkened(_rng.randf() * 0.08), tip, "telha")
		_vein(at, TAU * (i + 0.5) / count, high, tip.lightened(0.15))
	_lathe("ouro", [Vector2(0.16, tall * 0.98), Vector2(0.1, tall * 1.1), Vector2(0.05, tall * 1.3), Vector2(0.0, tall * 1.34)], 7, at)


func _vein(at: Vector3, angle: float, profile: PackedVector2Array, color: Color) -> void:
	var line := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in profile.size():
		line.append(at + Vector3.BACK.rotated(Vector3.UP, angle) * profile[i].x * 1.05 + Vector3.UP * (profile[i].y + 0.07))
		radii.append(0.04)
	MeshKit.tube(_on("folha"), line, radii, 4, color.darkened(0.08))


## Contorno de janela ou porta em folha: reto embaixo, em ponta em cima.
func _ogive(width: float, height: float) -> PackedVector2Array:
	var half := width / 2.0
	return [Vector2(-half * 0.82, 0), Vector2(half * 0.82, 0), Vector2(half, height * 0.32), Vector2(half * 0.86, height * 0.6), Vector2(half * 0.44, height * 0.85), Vector2(0, height), Vector2(-half * 0.44, height * 0.85), Vector2(-half * 0.86, height * 0.6), Vector2(-half, height * 0.32)]


func _frame(outline: PackedVector2Array, place: Transform3D, thick: float, look: String) -> void:
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in outline.size() + 1:
		var corner := outline[i % outline.size()]
		points.append(place * Vector3(corner.x, corner.y, 0.05))
		radii.append(thick)
	MeshKit.tube(_on(look), points, radii, 5)


func _window(place: Transform3D, width: float, height: float, light := "aurora", frame := "casca") -> void:
	var outline := _ogive(width, height)
	MeshKit.plate(_on(light), outline, 0.1, 0.02, place)
	_frame(outline, place, 0.07, frame)
	_tube(frame, [place * Vector3(0, 0, 0.09), place * Vector3(0, height, 0.09)], [0.035, 0.035], 4)
	_tube(frame, [place * Vector3(-width * 0.48, height * 0.4, 0.09), place * Vector3(width * 0.48, height * 0.4, 0.09)], [0.035, 0.035], 4)


func _elf_door(place: Transform3D, width := 1.5, height := 2.5) -> void:
	MeshKit.plate(_on("madeira"), _ogive(width, height), 0.14, 0.03, place)
	_frame(_ogive(width + 0.16, height + 0.12), place, 0.13, "casca")
	for y: float in [0.6, 1.4]:
		_tube("ouro", [place * Vector3(-width * 0.44, y, 0.1), place * Vector3(width * 0.1, y + 0.12, 0.12)], [0.04, 0.015], 4)
	_lathe("ouro", [Vector2(0.0, -0.07), Vector2(0.07, 0.0), Vector2(0.0, 0.07)], 6, place * Vector3(width * 0.3, 1.1, 0.14))
	_block("piso", place * Vector3(0, 0.0, 0.55), Vector3(width + 0.8, 0.24, 1.2), place.basis.get_euler())
	for side: float in [-1.0, 1.0]:
		_bud(place * Vector3(side * (width * 0.5 + 0.42), height * 0.9, 0.42), 0.17, "aurora")
		_tube("casca", [place * Vector3(side * (width * 0.5 + 0.1), height * 0.7, 0.05), place * Vector3(side * (width * 0.5 + 0.3), height * 1.02, 0.24), place * Vector3(side * (width * 0.5 + 0.42), height * 0.98, 0.42)], [0.06, 0.05, 0.03], 5)


## Na parede redonda: um lugar a "angle" do eixo, com a frente para fora.
func _around(radius: float, angle: float, y: float, at := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, angle), at + Vector3.BACK.rotated(Vector3.UP, angle) * radius + Vector3.UP * y)


## Lanterna em botão de flor.
func _bud(at: Vector3, size: float, light := "orvalho") -> void:
	ElfKit.lantern(_on(light), _on("prata"), at, size)


func _root(points: PackedVector3Array, radius: float, look := "casca", strands := 3, twist := 5.0, taper := 0.4) -> void:
	ElfKit.braid(_on(look), ElfKit.curve(points, 5), radius, strands, twist, taper)


func _flowers(at: Vector3, spread: Vector2, amount: int, size: float, colors: Array) -> void:
	for i in amount:
		var spot := at + Vector3(_rng.randf_range(-spread.x, spread.x), _rng.randf_range(0.0, size * 0.4), _rng.randf_range(-spread.y, spread.y))
		var tall := size * _rng.randf_range(0.8, 1.6)
		MeshKit.tube(_on("folha"), [spot, spot + Vector3(_rng.randf_range(-0.1, 0.1), tall, _rng.randf_range(-0.1, 0.1))], [size * 0.05, size * 0.035], 4, GREEN.darkened(0.2))
		ElfKit.flower(_on("folha"), spot + Vector3.UP * tall, Vector3(_rng.randf_range(-0.4, 0.4), 1, _rng.randf_range(0.0, 0.6)).normalized(), size * _rng.randf_range(0.8, 1.2), colors[i % colors.size()], 5)
		ElfKit.blade(_on("folha"), spot, Vector3.BACK.rotated(Vector3.UP, _rng.randf() * TAU) * 0.8 + Vector3.UP * 0.5, Vector3.UP, size * 1.3, size * 0.4, GREEN.darkened(_rng.randf() * 0.2))


## Só a copa de uma árvore do kit, com outra cor, centrada em "at". Sem escala, ela tem uns 3,8 m de largura.
func _crown(look: String, at: Vector3, size: float, squash := 0.8) -> void:
	if not _cache.has("copa"):
		var scene: Node3D = (load(PIECES % "nature/commontree_4") as PackedScene).instantiate()
		var tree: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
		_cache["copa"] = [tree.mesh]
		scene.free()
	var mesh: Mesh = _cache["copa"][0]
	for i in mesh.get_surface_count():
		if mesh.surface_get_material(i).resource_path.contains("leaves"):
			var turn := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(size, size * squash, size))
			_on(look).append_from(mesh, i, Transform3D(turn, at) * Transform3D(Basis.IDENTITY, Vector3(0, -7.4, 0)))


# --- Altacopa --------------------------------------------------------------------------------


func _round_wall(radius: float, tall: float, at := Vector3.ZERO) -> void:
	_lathe("pedra", [Vector2(radius * 1.14, -1.4), Vector2(radius * 1.1, 0.25), Vector2(radius * 1.02, 0.45), Vector2(radius * 0.97, tall * 0.5), Vector2(radius * 1.03, tall)], 18, at)
	_ring("ouro", at + Vector3.UP * 0.5, radius * 1.03, 0.06)
	_ring("casca", at + Vector3.UP * (tall - 0.12), radius * 1.05, 0.13)


## Casa redonda de um andar, com telhado em botão.
func _ysm_house_a() -> void:
	_round_wall(3.3, 3.2)
	_bud_roof(Vector3(0, 3.1, 0), 3.5, 4.2, 9, GREEN, Color("#a9cf7c"))
	_elf_door(_around(3.24, 0.0, 0.2))
	for angle: float in [0.95, -0.95, 2.1, -2.1, PI]:
		_window(_around(3.18, angle, 1.05), 0.95, 1.6)
	for i in 5:
		var angle := 0.55 + TAU * i / 5.0
		_root([_around(4.6, angle + 0.2, -0.3).origin, _around(3.7, angle + 0.05, 0.5).origin, _around(3.42, angle, 1.8).origin, _around(3.7, angle - 0.12, 3.2).origin], 0.2)
	_flowers(_around(4.1, 0.62, 0.0).origin, Vector2(0.5, 0.3), 6, 0.3, [ROSE, IVORY, GOLD])
	_flowers(_around(4.1, -0.62, 0.0).origin, Vector2(0.5, 0.3), 6, 0.3, [IVORY, ROSE])
	_box(Vector3(5.8, 5.0, 5.8), Vector3(0, 2.2, 0))


## Torre de dois andares com varanda e escada de raiz.
func _ysm_house_b() -> void:
	_round_wall(3.0, 3.4)
	_lathe("piso", [Vector2(3.1, 3.35), Vector2(4.1, 3.55), Vector2(4.15, 3.75), Vector2(2.4, 3.75)], 18)
	_round_wall(2.35, 6.4)
	for i in 12:
		var angle := TAU * i / 12.0 + 0.13
		if absf(wrapf(angle - 1.0, -PI, PI)) > 0.2:
			_tube("casca", [_around(3.95, angle, 3.7).origin, _around(4.12, angle, 4.25).origin, _around(3.95, angle, 4.7).origin], [0.05, 0.06, 0.04], 5)
	_ring("casca", Vector3(0, 4.72, 0), 3.96, 0.08)
	_bud_roof(Vector3(0, 6.35, 0), 2.6, 4.6, 8, TEAL, Color("#9ed8c2"))
	_bud_roof(Vector3(0, 3.0, 0), 3.0, 0.7, 11, TEAL.darkened(0.15), TEAL, 0.9)
	_elf_door(_around(2.95, -0.25, 0.2))
	_window(_around(2.9, 0.75, 1.1), 0.9, 1.6)
	for angle: float in [2.2, -1.6, PI]:
		_window(_around(2.9, angle, 1.1), 0.9, 1.6)
	for angle: float in [0.0, 1.5, -1.5, PI]:
		_window(_around(2.28, angle, 4.5), 0.85, 1.4)
	# A escada sobe por fora, em volta da parede.
	for i in 14:
		var angle := 2.3 - i * 0.1
		var place := _around(3.7, angle, 0.15 + i * 0.26)
		MeshKit.box(_on("piso"), place, Vector3(0.46, 0.16, 1.1))
	_root([_around(4.3, 2.4, 0.0).origin, _around(4.25, 1.9, 1.6).origin, _around(4.2, 1.3, 3.2).origin, _around(4.1, 0.95, 4.6).origin], 0.1, "casca", 2)
	for i in 4:
		var angle := -0.9 - i * 1.1
		_root([_around(4.3, angle - 0.2, -0.3).origin, _around(3.3, angle, 0.9).origin, _around(3.15, angle + 0.1, 2.4).origin, _around(3.9, angle + 0.15, 3.5).origin], 0.19)
	for angle: float in [0.35, -0.6]:
		_bud(_around(4.1, angle, 3.35).origin, 0.24, "aurora")
	_box(Vector3(5.6, 8.0, 5.6), Vector3(0, 3.8, 0))
	_box(Vector3(1.8, 3.0, 2.4), Vector3(3.4, 1.4, -0.2))


## Casa comprida: o telhado é um casco virado, com a cumeeira de casca.
func _ysm_house_c() -> void:
	const HALF := 5.0
	_block("pedra", Vector3(0, -0.6, 0), Vector3(HALF * 2.0 + 0.6, 2.0, 6.0))
	_block("pedra", Vector3(0, 1.6, 0), Vector3(HALF * 2.0, 2.8, 5.4))
	for side: float in [-1.0, 1.0]:
		_lathe("pedra", [Vector2(2.9, -1.4), Vector2(2.85, 0.4), Vector2(2.7, 0.5), Vector2(2.7, 3.0)], 16, Vector3(side * HALF, 0, 0))
	var ribs := 13
	var rows: Array = []
	for i in ribs:
		var t := float(i) / (ribs - 1) * 2.0 - 1.0
		var x := t * (HALF + 4.0)
		var wide := 3.9 * sqrt(maxf(0.0, 1.0 - pow(absf(t), 3.2)))
		var tall := 3.1 * (1.0 - 0.45 * t * t) + 0.9 * pow(absf(t), 5.0)
		var row: Array[Vector3] = []
		for k in 9:
			var angle := PI * k / 8.0
			row.append(Vector3(x, 2.9 + sin(angle) * tall - (0.35 if k in [0, 8] else 0.0), cos(angle) * wide * (1.0 + 0.1 * float(k in [0, 8]))))
		rows.append(row)
	for i in ribs - 1:
		for k in 8:
			var color := GOLD.lerp(Color("#e6c478"), 0.5 * (1.0 - absf(k - 3.5) / 3.5)).darkened(_rng.randf() * 0.14)
			MeshKit.quad(_on("telha"), rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k], color)
			# Cada fiada de folhas sobra um pouco por cima da de baixo.
			for scale_index in 3:
				var t := (scale_index + 0.5) / 3.0
				var top: Vector3 = (rows[i][k] as Vector3).lerp(rows[i + 1][k], t) if k < 4 else (rows[i][k + 1] as Vector3).lerp(rows[i + 1][k + 1], t)
				var high: Vector3 = (rows[i][k + 1] as Vector3).lerp(rows[i + 1][k + 1], t) if k < 4 else (rows[i][k] as Vector3).lerp(rows[i + 1][k], t)
				var out := Vector3(0, 0.5, signf(top.z)).normalized()
				ElfKit.blade(_on("folha"), high + out * 0.05, (top - high).normalized(), out, top.distance_to(high) * 1.22, 0.52, color.lightened(0.06), 0.0)
	var ridge := PackedVector3Array()
	for i in ribs:
		ridge.append(rows[i][4] + Vector3.UP * 0.05)
	ElfKit.braid(_on("casca"), ridge, 0.17, 3, 14.0, 1.0)
	for i: int in [2, 4, 6, 8, 10]:
		var rib := PackedVector3Array()
		var radii := PackedFloat32Array()
		for k in 9:
			rib.append(rows[i][k] + Vector3(0, sin(PI * k / 8.0) * 0.06, cos(PI * k / 8.0) * 0.06))
			radii.append(0.09)
		_tube("casca", rib, radii, 5)
	_elf_door(Transform3D(Basis(), Vector3(0, 0.2, 2.76)), 1.7, 2.5)
	for x: float in [-3.4, -1.9, 1.9, 3.4]:
		_window(Transform3D(Basis(), Vector3(x, 1.0, 2.74)), 0.9, 1.5)
		_window(Transform3D(Basis(Vector3.UP, PI), Vector3(x, 1.0, -2.74)), 0.9, 1.5)
	_flowers(Vector3(-2.6, 0.0, 3.5), Vector2(1.4, 0.3), 12, 0.3, [GOLD, IVORY, ROSE])
	_flowers(Vector3(2.8, 0.0, 3.5), Vector2(1.4, 0.3), 12, 0.3, [IVORY, GOLD])
	_box(Vector3(13.0, 5.0, 5.4), Vector3(0, 2.4, 0))


## Casa em volta de uma árvore viva: plataforma no alto, escada em caracol e lanternas penduradas.
func _ysm_tree_house() -> void:
	_root([Vector3(0, -0.6, 0), Vector3(0.2, 3.0, 0.1), Vector3(-0.2, 6.4, 0), Vector3(0.3, 10.0, -0.3), Vector3(0.0, 13.0, -0.6)], 1.55, "casca", 5, 3.0, 0.45)
	for i in 7:
		var angle := TAU * i / 7.0 + 0.2
		_root([_around(4.4, angle + 0.35, -0.4).origin, _around(2.6, angle + 0.12, 0.3).origin, _around(1.5, angle, 1.8).origin], 0.4, "casca", 2)
	_lathe("piso", [Vector2(1.4, 4.5), Vector2(3.6, 4.7), Vector2(4.0, 4.85), Vector2(4.0, 5.05), Vector2(1.2, 5.05)], 18)
	for i in 6:
		var angle := TAU * i / 6.0
		_root([_around(1.2, angle, 2.8).origin, _around(2.5, angle, 3.8).origin, _around(3.7, angle, 4.75).origin], 0.16, "casca", 2)
	_lathe("pedra", [Vector2(2.6, 5.0), Vector2(2.5, 6.2), Vector2(2.65, 7.4)], 16)
	_bud_roof(Vector3(0, 7.3, 0), 3.0, 3.2, 8, ROSE, Color("#f2c0d0"))
	for angle: float in [-0.9, 0.9, 2.4, -2.4]:
		_window(_around(2.52, angle, 5.6), 0.8, 1.3)
	_elf_door(_around(2.55, 0.0, 5.05), 1.2, 1.9)
	for i in 16:
		var angle := TAU * i / 16.0
		if absf(wrapf(angle - 0.6, -PI, PI)) > 0.24:
			_tube("casca", [_around(3.85, angle, 5.0).origin, _around(3.95, angle, 5.8).origin], [0.05, 0.04], 5)
	_ring("casca", Vector3(0, 5.82, 0), 3.94, 0.07)
	for i in 19:
		var angle := 3.3 - i * 0.15
		MeshKit.box(_on("piso"), _around(2.6, angle, 0.15 + i * 0.265), Vector3(0.5, 0.14, 1.5))
	_root([_around(3.5, 3.4, 0.6).origin, _around(3.5, 2.4, 2.4).origin, _around(3.5, 1.4, 4.2).origin, _around(3.9, 0.7, 5.8).origin], 0.08, "casca", 2)
	for i in 5:
		var angle := -0.7 - i * 0.62
		_bud(_around(3.7, angle, 4.3 - 0.25 * (i % 2)).origin, 0.24, ["orvalho", "aurora"][i % 2])
	for info: Array in [[Vector3(0, 13.6, -0.8), 1.8], [Vector3(2.6, 12.4, -1.6), 1.3], [Vector3(-2.6, 12.2, -1.4), 1.35], [Vector3(0.4, 12.2, -3.4), 1.3]]:
		_crown("copa_verde", info[0], info[1])
	_box(Vector3(3.6, 8.0, 3.6), Vector3(0, 4.0, 0))
	_box(Vector3(2.4, 2.0, 2.4), Vector3(0.6, 1.0, -2.6))


## Forja de Orvalho: quatro colunas vivas, telhado de pétalas e um fogo verde que não faz fumaça.
func _ysm_forge() -> void:
	_lathe("piso", [Vector2(5.2, -0.8), Vector2(5.2, 0.12), Vector2(4.8, 0.2), Vector2(0.0, 0.2)], 20)
	for i in 4:
		var angle := PI / 4.0 + PI / 2.0 * i
		_root([_around(4.6, angle, 0.0).origin, _around(4.2, angle + 0.05, 1.8).origin, _around(3.9, angle, 3.6).origin, _around(2.2, angle, 4.9).origin], 0.3)
		_box(Vector3(0.8, 4.0, 0.8), _around(4.4, angle, 2.0).origin)
	_bud_roof(Vector3(0, 3.7, 0), 4.3, 2.9, 10, TEAL, Color("#a4dcc4"), 0.7)
	_lathe("pedra", [Vector2(1.5, 0.2), Vector2(1.6, 0.9), Vector2(1.25, 1.2), Vector2(1.0, 1.2)], 14, Vector3(0, 0, -1.6))
	for i in 7:
		var way := Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * 0.45
		MeshKit.crystal(_on("orvalho"), Vector3(0, 1.1, -1.6) + way, (Vector3.UP * 2.0 - way).normalized(), 1.1 - 0.09 * i, 0.22, Color.WHITE)
	for side: float in [-1.0, 1.0]:
		_root([Vector3(side * 1.6, 0.2, -2.2), Vector3(side * 1.9, 1.6, -2.3), Vector3(side * 1.1, 2.7, -2.0), Vector3(0, 3.2, -1.7)], 0.15, "prata", 2)
	_box(Vector3(3.2, 1.6, 3.0), Vector3(0, 0.8, -1.7))
	# Bigorna em folha e a tina de orvalho.
	_lathe("madeira", [Vector2(0.45, 0.2), Vector2(0.36, 0.8), Vector2(0.44, 0.85)], 10, Vector3(1.9, 0, 0.8))
	_block("prata", Vector3(1.9, 1.02, 0.8), Vector3(0.9, 0.3, 0.42), Vector3(0, 0.4, 0))
	MeshKit.crystal(_on("prata"), Vector3(2.3, 1.05, 0.62), Vector3(0.92, 0, -0.38), 0.6, 0.16, Color.WHITE)
	_lathe("casca", [Vector2(0.55, 0.2), Vector2(0.7, 0.9), Vector2(0.6, 0.9), Vector2(0.55, 0.8), Vector2(0.0, 0.8)], 12, Vector3(-2.1, 0, 0.7))
	_lathe("agua", [Vector2(0.55, 0.82), Vector2(0.0, 0.83)], 12, Vector3(-2.1, 0, 0.7))
	for i in 5:
		_root([Vector3(-3.2 + i * 0.25, 0.2, -2.6), Vector3(-3.1 + i * 0.28, 1.5, -2.7)], 0.05, "prata", 1)
	for side: float in [-1.0, 1.0]:
		_bud(Vector3(side * 2.4, 3.2, 3.2), 0.28, "orvalho")


## Barraca da Rua das Pétalas: balcão de casca e toldo em folha.
func _ysm_shop() -> void:
	_block("piso", Vector3(0, -0.3, -0.3), Vector3(6.4, 0.9, 4.4))
	for side: float in [-1.0, 1.0]:
		_root([Vector3(side * 2.9, 0, 1.4), Vector3(side * 3.0, 1.6, 1.3), Vector3(side * 2.6, 3.0, 0.8), Vector3(side * 1.2, 3.8, -0.4)], 0.19)
		_root([Vector3(side * 2.9, 0, -2.0), Vector3(side * 2.9, 1.8, -2.1), Vector3(side * 1.8, 3.4, -1.6), Vector3(0, 4.0, -0.8)], 0.21)
	for i in 7:
		var x := -3.0 + i
		var line := PackedVector3Array([Vector3(x * 0.72, 4.0, -1.4), Vector3(x * 0.9, 3.7, 0.0), Vector3(x * 1.06, 3.0, 1.4), Vector3(x * 1.1, 2.3, 2.3)])
		var color: Color = [ROSE, IVORY][i % 2]
		for k in 3:
			var wide := 0.5 * (1.0 if k < 2 else 0.9)
			var next := 0.5 if k < 2 else 0.0
			MeshKit.quad(_on("telha"), line[k] + Vector3(-wide, 0, 0), line[k] + Vector3(wide, 0, 0), line[k + 1] + Vector3(maxf(next, 0.03), 0, 0), line[k + 1] - Vector3(maxf(next, 0.03), 0, 0), color.darkened(0.06 * k))
	_block("madeira", Vector3(0, 0.95, 0.9), Vector3(4.6, 0.16, 1.0))
	_block("casca", Vector3(0, 0.5, 0.95), Vector3(4.2, 0.9, 0.7))
	for i in 13:
		var glass := Vector3(-2.1 + i * 0.35, 1.03, 0.72 + 0.32 * (i % 2))
		_lathe(["orvalho", "aurora", "lua"][i % 3], [Vector2(0.1, 0.0), Vector2(0.13, 0.14), Vector2(0.05, 0.26), Vector2(0.05, 0.34), Vector2(0.0, 0.34)], 7, glass)
	for y: float in [1.1, 1.9, 2.7]:
		_block("madeira", Vector3(0, y, -1.9), Vector3(5.0, 0.1, 0.5))
		for i in 11:
			_lathe(["aurora", "prata", "lua", "folha"][(i + int(y * 3.0)) % 4], [Vector2(0.13, 0.05), Vector2(0.15, 0.25), Vector2(0.06, 0.4), Vector2(0.0, 0.42)], 6, Vector3(-2.2 + i * 0.44, y, -1.9))
	_bud(Vector3(-2.6, 2.7, 1.5), 0.22, "aurora")
	_bud(Vector3(2.6, 2.7, 1.5), 0.22, "aurora")
	_flowers(Vector3(-2.6, 0.1, 2.0), Vector2(0.4, 0.3), 7, 0.32, [ROSE, IVORY, GOLD])
	_flowers(Vector3(2.6, 0.1, 2.0), Vector2(0.4, 0.3), 7, 0.32, [IVORY, ROSE])
	_box(Vector3(6.0, 3.0, 3.6), Vector3(0, 1.5, -0.5))


## Tear de Luar: um arco alto, com fios que descem da lua até o tecido.
func _ysm_loom() -> void:
	_lathe("piso", [Vector2(3.8, -0.8), Vector2(3.8, 0.14), Vector2(3.5, 0.22), Vector2(0.0, 0.22)], 20)
	for side: float in [-1.0, 1.0]:
		_root([Vector3(side * 2.5, 0.1, 0), Vector3(side * 3.0, 2.2, 0), Vector3(side * 2.3, 4.6, 0), Vector3(side * 0.7, 5.8, 0)], 0.32)
		_box(Vector3(0.9, 4.0, 0.9), Vector3(side * 2.7, 2.0, 0))
	MeshKit.plate(_on("lua"), ElfKit.crescent(1.1, 0.95), 0.22, 0.05, Transform3D(Basis(Vector3.BACK, PI), Vector3(0, 5.6, 0)))
	for i in 25:
		var x := -2.0 + i * 4.0 / 24.0
		_tube("prata", [Vector3(x * 0.36, 4.9, 0), Vector3(x, 1.5, 0.06)], [0.012, 0.012], 3)
	_tube("casca", [Vector3(-2.7, 1.5, 0), Vector3(2.7, 1.5, 0)], [0.13, 0.13], 7)
	for i in 8:
		var x := -1.9 + i * 0.475
		for k in 4:
			MeshKit.quad(_on("pano"), Vector3(x, 1.5 - k * 0.12, 0.1 + k * k * 0.12), Vector3(x + 0.475, 1.5 - k * 0.12, 0.1 + k * k * 0.12), Vector3(x + 0.475, 1.38 - k * 0.12, 0.1 + (k + 1) * (k + 1) * 0.12), Vector3(x, 1.38 - k * 0.12, 0.1 + (k + 1) * (k + 1) * 0.12), Color("#cfdcf6").lerp(Color("#8fa6e0"), 0.25 * k + 0.2 * (i % 2)))
	for info: Array in [[Vector3(-3.0, 0.2, 1.6), Color("#a9c4ff")], [Vector3(-2.3, 0.2, 2.1), Color("#f2ead6")], [Vector3(2.7, 0.2, 1.8), Color("#c8a0e0")], [Vector3(3.1, 0.2, 1.1), Color("#8cd8c2")]]:
		MeshKit.lathe(_on("pano"), [Vector2(0.24, 0.0), Vector2(0.28, 0.1), Vector2(0.28, 0.7), Vector2(0.22, 0.8), Vector2(0.0, 0.8)], 9, info[1], info[0])
	_box(Vector3(4.6, 1.8, 1.2), Vector3(0, 0.9, 0.2))


## Arquivo Vivo: estantes que cresceram em meia-lua, com livros nos nós da madeira.
func _ysm_archive() -> void:
	_lathe("piso", [Vector2(5.4, -0.8), Vector2(5.4, 0.14), Vector2(5.0, 0.22), Vector2(0.0, 0.22)], 22)
	for i in 6:
		var angle := PI * 0.42 + PI * 1.16 * i / 5.0
		_root([_around(4.6, angle, 0.0).origin, _around(4.3, angle + 0.04, 2.0).origin, _around(4.5, angle, 4.0).origin, _around(3.0, angle, 5.3).origin], 0.28)
	const SPINES: Array[Color] = [Color("#8a4a4a"), Color("#4a6a8a"), Color("#6a8a4a"), Color("#a8844a"), Color("#7a5a8a"), Color("#d8ccb0")]
	for i in 5:
		var angle := PI * 0.42 + PI * 1.16 * (i + 0.5) / 5.0
		var place := _around(4.25, angle + PI, 0.0)
		place.origin = _around(4.25, angle, 0.0).origin
		for level in 4:
			MeshKit.box(_on("madeira"), place * Transform3D(Basis(), Vector3(0, 0.6 + level * 0.92, 0)), Vector3(2.7, 0.12, 0.55))
			var x := -1.2
			while x < 1.1:
				var wide := _rng.randf_range(0.1, 0.2)
				var tall := _rng.randf_range(0.42, 0.7)
				if _rng.randf() > 0.14:
					MeshKit.box(_on("pano"), place * Transform3D(Basis(Vector3.BACK, _rng.randf_range(-0.05, 0.05)), Vector3(x, 0.66 + level * 0.92 + tall / 2.0, 0.04)), Vector3(wide * 0.92, tall, 0.4), SPINES[_rng.randi() % SPINES.size()])
				x += wide
		_box_at(Vector3(2.8, 4.0, 0.7), place * Transform3D(Basis(), Vector3(0, 2.0, 0)))
	for layer in 2:
		for i in 7:
			var angle := PI * 0.4 + PI * 1.2 * i / 6.0
			_petal(Vector3(0, 4.4, 0), angle, [Vector2(6.1, -0.4), Vector2(5.5, 0.1), Vector2(4.4, 0.9 - layer * 0.1), Vector2(2.8, 1.5 - layer * 0.1), Vector2(1.6, 1.7)], [0.02, 0.24, 0.32, 0.34, 0.2], GREEN.darkened(0.12 * layer), Color("#b4d88a"), "telha")
	_lathe("casca", [Vector2(0.5, 0.2), Vector2(0.3, 0.6), Vector2(0.35, 1.0), Vector2(0.75, 1.15), Vector2(0.0, 1.2)], 10, Vector3(0, 0, -0.6))
	_block("pano", Vector3(0, 1.28, -0.6), Vector3(0.8, 0.08, 0.6), Vector3(0.2, 0, 0))
	_box(Vector3(1.4, 1.2, 1.2), Vector3(0, 0.6, -0.6))
	_bud(Vector3(1.6, 4.6, -1.0), 0.3, "lua")
	_bud(Vector3(-1.6, 4.4, -1.2), 0.26, "aurora")


## Fonte da praça: três bacias em flor e, no alto, a gota que nunca cai.
func _ysm_fountain() -> void:
	_lathe("pedra", [Vector2(5.4, -0.8), Vector2(5.4, 0.2), Vector2(4.9, 0.28), Vector2(4.8, 0.95), Vector2(4.95, 1.05), Vector2(4.5, 1.05), Vector2(4.4, 0.35), Vector2(0.0, 0.35)], 28)
	_ring("ouro", Vector3(0, 1.08, 0), 4.72, 0.07)
	_lathe("agua", [Vector2(4.45, 0.8), Vector2(0.0, 0.82)], 28)
	_lathe("pedra", [Vector2(1.0, 0.3), Vector2(0.6, 1.2), Vector2(0.55, 2.0), Vector2(0.9, 2.3)], 14)
	for info: Array in [[2.3, 2.5, 10], [1.35, 3.8, 8]]:
		for i: int in info[2]:
			var angle := TAU * i / float(info[2])
			_petal(Vector3(0, info[1], 0), angle, [Vector2(info[0] * 1.2, 0.5), Vector2(info[0], 0.12), Vector2(info[0] * 0.6, -0.15), Vector2(0.2, -0.3)], [0.03, TAU / info[2] * 0.5, TAU / info[2] * 0.55, TAU / info[2] * 0.55], IVORY, Color("#d8d8c4"))
		_lathe("agua", [Vector2(info[0] * 0.82, info[1] + 0.05), Vector2(0.0, info[1] + 0.06)], 16)
	_lathe("pedra", [Vector2(0.4, 2.4), Vector2(0.28, 3.2), Vector2(0.4, 3.7)], 10)
	for i in 3:
		var angle := TAU * i / 3.0
		_root([_around(0.3, angle, 3.8).origin, _around(0.75, angle, 4.7).origin, _around(0.55, angle, 5.8).origin, _around(0.15, angle, 6.4).origin], 0.09, "prata", 2)
	_lathe("orvalho", [Vector2(0.0, 4.5), Vector2(0.42, 4.9), Vector2(0.46, 5.2), Vector2(0.2, 5.8), Vector2(0.0, 6.2)], 12)
	# Fios de água de uma bacia para a outra.
	for i in 10:
		var angle := TAU * (i + 0.5) / 10.0
		_tube("agua", [_around(2.1, angle, 2.62).origin, _around(2.5, angle, 2.3).origin, _around(2.7, angle, 0.85).origin], [0.05, 0.06, 0.09], 4)
	for i in 8:
		var angle := TAU * (i + 0.5) / 8.0
		_tube("agua", [_around(1.2, angle, 3.9).origin, _around(1.5, angle, 3.6).origin, _around(1.6, angle, 2.6).origin], [0.04, 0.045, 0.06], 4)
	_box(Vector3(9.0, 1.4, 5.0), Vector3(0, 0.6, 0))
	_box(Vector3(5.0, 1.4, 9.0), Vector3(0, 0.6, 0))
	_box_at(Vector3(7.4, 1.4, 7.4), Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3(0, 0.6, 0)))


## Arco de rua: duas árvores que cresceram abraçadas.
func _ysm_arch() -> void:
	for side: float in [-1.0, 1.0]:
		_root([Vector3(side * 3.6, -0.4, 0), Vector3(side * 3.9, 2.4, 0), Vector3(side * 3.0, 5.2, 0), Vector3(side * 0.6, 6.7, 0), Vector3(-side * 1.2, 6.9, 0)], 0.62, "casca", 4, 4.0, 0.35)
		for i in 4:
			var way := Vector3(side, 0, 0).rotated(Vector3.UP, -0.9 + i * 0.6)
			_root([Vector3(side * 3.6, 0.9, 0), Vector3(side * 3.7, 0.4, 0) + way * 0.9, Vector3(side * 3.7, -0.3, 0) + way * 1.8], 0.26, "casca", 2)
		_box(Vector3(1.6, 5.0, 1.6), Vector3(side * 3.7, 2.4, 0))
		for info: Array in [[Vector3(side * 3.4, 6.4, 0), 0.78], [Vector3(side * 1.5, 7.5, 0), 0.72]]:
			_crown("copa_rosa" if side > 0.0 else "copa_verde", info[0], info[1])
	for i in 5:
		var x := -2.0 + i
		_tube("prata", [Vector3(x, 6.5, 0), Vector3(x, 5.6 - 0.5 * (i % 2), 0)], [0.02, 0.02], 3)
		_bud(Vector3(x, 5.5 - 0.5 * (i % 2), 0), 0.26, ["aurora", "orvalho"][i % 2])
	for i in 18:
		var angle := PI * (i + 0.5) / 18.0
		ElfKit.flower(_on("folha"), Vector3(cos(angle) * 3.6, 1.6 + sin(angle) * 4.9, 0.5), Vector3(cos(angle) * 0.4, 0.3, 1.0).normalized(), 0.62, [ROSE, IVORY, GOLD][i % 3])


func _ysm_lamp() -> void:
	_root([Vector3(0, -0.1, 0), Vector3(0.1, 1.4, -0.05), Vector3(-0.05, 2.9, -0.1), Vector3(0.0, 3.7, 0.25), Vector3(0, 3.6, 0.8)], 0.13, "casca", 3, 7.0, 0.35)
	for i in 4:
		var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 4.0 + 0.4)
		_tube("casca", [Vector3.UP * 0.4, way * 0.25 + Vector3.UP * 0.12, way * 0.5 + Vector3.DOWN * 0.1], [0.08, 0.07, 0.02], 5)
	_bud(Vector3(0, 3.42, 0.8), 0.3, "aurora")
	for i in 3:
		ElfKit.blade(_on("folha"), Vector3(0, 2.6 + i * 0.4, -0.05), Vector3((-1.0 if i % 2 == 0 else 1.0), 0.5, 0.3).normalized(), Vector3.UP, 0.5, 0.22, GREEN)
	_box(Vector3(0.5, 3.0, 0.5), Vector3(0, 1.5, 0))


## Cordão de lanternas entre dois postes, de 9 m.
func _ysm_garland() -> void:
	var line := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 19:
		var t := i / 18.0
		line.append(Vector3(-4.5 + t * 9.0, 4.4 - 1.1 * sin(PI * t), 0))
		radii.append(0.025)
	_tube("prata", line, radii, 4)
	for side: float in [-1.0, 1.0]:
		_root([Vector3(side * 4.6, -0.1, 0), Vector3(side * 4.75, 2.2, 0), Vector3(side * 4.5, 4.5, 0), Vector3(side * 4.1, 4.9, 0)], 0.14)
		_box(Vector3(0.5, 3.0, 0.5), Vector3(side * 4.65, 1.5, 0))
	for i in 8:
		var at := line[2 + i * 2]
		_bud(at, 0.21, ["aurora", "orvalho", "lua"][i % 3])
		ElfKit.blade(_on("folha"), at + Vector3(0.45, 0.0, 0), Vector3(0.2, -1.0, 0.1), Vector3.BACK, 0.42, 0.24, [ROSE, GOLD, GREEN][i % 3])


## Árvore de casca clara. "crowns" são [lugar, tamanho].
func _tree(look: String, trunk: PackedVector3Array, radius: float, crowns: Array) -> void:
	_root(trunk, radius, "casca", 3, 3.5, 0.4)
	for i in 5:
		var angle := TAU * i / 5.0 + _rng.randf() * 0.5
		_root([Vector3.UP * radius * 2.4, _around(radius * 1.8, angle, radius * 0.7).origin, _around(radius * 4.0, angle + 0.3, -0.25).origin], radius * 0.42, "casca", 1)
	var top := trunk[trunk.size() - 2]
	for info: Array in crowns:
		_root([top, top.lerp(info[0], 0.5) + Vector3.UP * 0.2, info[0]], radius * 0.4, "casca", 1)
		_crown(look, info[0], info[1])
	_box(Vector3(radius * 2.2, 4.0, radius * 2.2), Vector3(0, 2.0, 0))


func _ysm_tree_a() -> void:
	_tree("copa_verde", [Vector3(0, -0.3, 0), Vector3(0.3, 2.2, 0.1), Vector3(-0.2, 4.4, -0.1), Vector3(0.1, 6.2, -0.2)], 0.42, [[Vector3(0.1, 6.9, -0.3), 1.25], [Vector3(1.9, 5.7, -0.5), 0.85], [Vector3(-1.9, 5.5, 0.0), 0.8]])


func _ysm_tree_b() -> void:
	_tree("copa_rosa", [Vector3(0, -0.3, 0), Vector3(-0.4, 1.7, 0.1), Vector3(0.3, 3.4, 0.0), Vector3(0.0, 4.8, -0.2)], 0.36, [[Vector3(0.0, 5.5, -0.3), 1.05], [Vector3(1.8, 4.5, 0.2), 0.8], [Vector3(-1.7, 4.7, -0.4), 0.82], [Vector3(0.2, 4.6, -1.9), 0.7]])


func _ysm_tree_c() -> void:
	_tree("copa_ouro", [Vector3(0, -0.3, 0), Vector3(0.2, 2.6, -0.1), Vector3(-0.1, 5.2, 0.1), Vector3(0.2, 7.6, 0.0)], 0.38, [[Vector3(0.2, 8.0, 0.0), 1.0], [Vector3(1.4, 6.4, 0.3), 0.78], [Vector3(-1.4, 6.6, -0.3), 0.8], [Vector3(0.1, 5.4, -1.4), 0.7]])


func _ysm_sapling() -> void:
	_root([Vector3(0, -0.2, 0), Vector3(0.1, 1.0, 0), Vector3(-0.05, 2.0, 0)], 0.12)
	_crown("copa_rosa", Vector3(0, 2.4, 0), 0.5)
	_flowers(Vector3.ZERO, Vector2(0.7, 0.7), 6, 0.26, [IVORY, GOLD, ROSE])


func _ysm_bed() -> void:
	for i in 14:
		var angle := TAU * i / 14.0
		_lathe("pedra", [Vector2(0.24, -0.2), Vector2(0.27, 0.12), Vector2(0.12, 0.28), Vector2(0.0, 0.3)], 6, Vector3(cos(angle) * 2.0, 0, sin(angle) * 1.2))
	_flowers(Vector3.ZERO, Vector2(1.6, 0.8), 30, 0.36, [ROSE, IVORY, GOLD, Color("#9ab4f0")])


func _ysm_planter() -> void:
	_lathe("pedra", [Vector2(0.42, 0.0), Vector2(0.38, 0.12), Vector2(0.62, 0.66), Vector2(0.68, 0.74), Vector2(0.56, 0.74), Vector2(0.5, 0.6), Vector2(0.0, 0.6)], 12)
	_ring("ouro", Vector3(0, 0.72, 0), 0.64, 0.04)
	_flowers(Vector3(0, 0.55, 0), Vector2(0.36, 0.36), 11, 0.3, [ROSE, GOLD, IVORY])
	_box(Vector3(1.0, 1.2, 1.0), Vector3(0, 0.6, 0))


func _ysm_bench() -> void:
	for side: float in [-1.0, 1.0]:
		_root([Vector3(side * 0.9, 0, 0.25), Vector3(side * 1.0, 0.45, 0.2), Vector3(side * 1.0, 0.6, -0.2), Vector3(side * 0.85, 1.15, -0.34)], 0.07, "casca", 2)
	for i in 3:
		_block("madeira", Vector3(0, 0.47, -0.16 + i * 0.18), Vector3(2.0, 0.07, 0.15))
	_root([Vector3(-0.95, 1.05, -0.32), Vector3(0, 1.28, -0.38), Vector3(0.95, 1.05, -0.32)], 0.06, "casca", 2)
	_box(Vector3(2.0, 0.9, 0.7), Vector3(0, 0.45, 0))


## Banca de feira: cestos de fruta sob uma folha grande.
func _ysm_stall() -> void:
	_root([Vector3(-1.4, 0, -0.9), Vector3(-1.5, 1.6, -1.0), Vector3(-0.6, 2.9, -0.5), Vector3(0.8, 3.0, 0.2)], 0.12)
	for side: float in [-1.0, 1.0]:
		for i in 4:
			var t := i / 4.0
			var next := (i + 1) / 4.0
			var at := func(k: float) -> Vector3: return Vector3(-1.6 + 3.4 * k, 2.9 + 0.35 * sin(PI * k), -0.7 + 1.5 * k)
			var wide := func(k: float) -> Vector3: return Vector3(-0.35, -0.35, 1.0) * side * 1.3 * sin(PI * clampf(k * 0.96 + 0.03, 0.0, 1.0))
			MeshKit.quad(_on("telha"), at.call(t), at.call(next), at.call(next) + wide.call(next), at.call(t) + wide.call(t), GREEN.lightened(0.1 if side > 0.0 else 0.0))
	_block("madeira", Vector3(0, 0.72, 0), Vector3(2.7, 0.12, 1.2))
	for x: float in [-1.2, 1.2]:
		_root([Vector3(x, 0, 0.4), Vector3(x * 0.9, 0.4, 0), Vector3(x, 0.72, -0.3)], 0.08, "casca", 2)
	for i in 3:
		var foot := Vector3(-0.9 + i * 0.9, 0.78, 0.05)
		_lathe("casca", [Vector2(0.28, 0.0), Vector2(0.38, 0.24), Vector2(0.32, 0.24), Vector2(0.0, 0.14)], 10, foot)
		for k in 9:
			var way := Vector3(sin(k * 2.4), 0, cos(k * 2.4)) * (0.2 if k > 0 else 0.0)
			MeshKit.lathe(_on("folha"), [Vector2(0.0, 0.0), Vector2(0.09, 0.05), Vector2(0.09, 0.13), Vector2(0.0, 0.18)], 6, [Color("#d8504a"), Color("#e0a53c"), Color("#9ac25a")][i], foot + way + Vector3.UP * (0.16 + 0.05 * (k % 2)))
	_bud(Vector3(0.9, 2.7, 0.3), 0.2, "aurora")
	_box(Vector3(2.8, 1.4, 1.5), Vector3(0, 0.7, 0))


## Pedra alta de onde a água cai em uma bacia, sem precisar de rio.
func _ysm_cascade() -> void:
	for i in 9:
		var x := -4.4 + i * 1.1
		var tall := 7.4 - absf(x) * 0.7 + _rng.randf_range(-0.6, 0.6)
		MeshKit.box(_on("rocha"), Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.1, 0.1), _rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.08, 0.08))), Vector3(x, tall / 2.0 - 0.8, -1.6 - _rng.randf() * 0.5)), Vector3(1.7, tall, 2.4), Color.WHITE.darkened(_rng.randf() * 0.2))
	for i in 11:
		var angle := PI * i / 10.0
		var size := _rng.randf_range(0.5, 0.95)
		MeshKit.box(_on("rocha"), Transform3D(Basis.from_euler(Vector3(_rng.randf() * 0.6, _rng.randf() * TAU, _rng.randf() * 0.5)), Vector3(cos(angle) * 3.6, 0.1, 0.4 + sin(angle) * 2.9)), Vector3(1.3, 0.9, 1.0) * size)
	_lathe("agua", [Vector2(3.3, 0.16), Vector2(0.0, 0.18)], 18, Vector3(0, 0, 0.6))
	# A folha d'água cai em dois degraus.
	for part: Array in [[Vector3(0, 6.6, -0.3), 1.3, 3.4], [Vector3(0.2, 3.3, 0.25), 1.7, 3.2]]:
		for i in 5:
			var x: float = -part[1] + 2.0 * float(part[1]) * i / 5.0
			var wide: float = 2.0 * float(part[1]) / 5.0
			var from: Vector3 = part[0] + Vector3(x, 0, 0)
			for k in 3:
				var top: float = float(part[2]) * k / 3.0
				var low: float = float(part[2]) * (k + 1) / 3.0
				MeshKit.quad(_on("agua"), from + Vector3(0, -top, 0.12 * k * k), from + Vector3(wide, -top, 0.12 * k * k), from + Vector3(wide, -low, 0.12 * (k + 1) * (k + 1)), from + Vector3(0, -low, 0.12 * (k + 1) * (k + 1)), Color.WHITE.darkened(0.12 * ((i + k) % 3)))
	MeshKit.box(_on("rocha"), Transform3D(Basis(Vector3.UP, 0.1), Vector3(0.2, 3.05, -0.6)), Vector3(4.2, 0.7, 1.7))
	for side: float in [-1.0, 1.0]:
		_flowers(Vector3(side * 3.0, 0.2, 2.2), Vector2(0.8, 0.5), 8, 0.32, [IVORY, ROSE])
		_crown("copa_verde", Vector3(side * 3.6, 5.4, -2.0), 0.7)
		for i in 5:
			ElfKit.blade(_on("folha"), Vector3(side * (1.8 + i * 0.5), 5.6 - i * 0.5, -0.4), Vector3(side * 0.3, -1.0, 0.5).normalized(), Vector3(0, 0.4, 1).normalized(), 1.3, 0.5, GREEN.darkened(0.1 * (i % 3)))
	_box(Vector3(9.4, 6.0, 3.2), Vector3(0, 3.0, -1.6))
	_box(Vector3(6.4, 1.2, 3.4), Vector3(0, 0.4, 1.4))


## Coreto dos jardins.
func _ysm_pavilion() -> void:
	_lathe("pedra", [Vector2(3.9, -0.8), Vector2(3.9, 0.15), Vector2(3.6, 0.15), Vector2(3.6, 0.32), Vector2(0.0, 0.32)], 20)
	for i in 6:
		var angle := TAU * i / 6.0 + PI / 6.0
		_root([_around(3.2, angle, 0.3).origin, _around(3.35, angle, 1.8).origin, _around(3.1, angle, 3.2).origin, _around(1.8, angle, 4.4).origin], 0.17)
		_box(Vector3(0.6, 3.0, 0.6), _around(3.2, angle, 1.6).origin)
		if i % 3 != 2:
			_bud(_around(2.9, angle + 0.5, 3.1).origin, 0.2, ["aurora", "orvalho"][i % 2])
	_bud_roof(Vector3(0, 3.4, 0), 3.4, 2.6, 9, IVORY.darkened(0.05), ROSE.lightened(0.2), 0.8)
	for angle: float in [PI, 2.1, -2.1]:
		_block("madeira", _around(2.5, angle, 0.75).origin, Vector3(1.9, 0.1, 0.6), Vector3(0, angle, 0))


## Crescente de prata sobre um pedestal, com a gota presa entre as pontas.
func _ysm_statue() -> void:
	_lathe("pedra", [Vector2(1.3, -0.6), Vector2(1.3, 0.25), Vector2(1.0, 0.35), Vector2(0.72, 0.5), Vector2(0.62, 1.5), Vector2(0.86, 1.7), Vector2(0.0, 1.75)], 14)
	_ring("ouro", Vector3(0, 0.52, 0), 0.76, 0.05)
	MeshKit.plate(_on("prata"), ElfKit.crescent(1.25, 1.05), 0.3, 0.07, Transform3D(Basis(), Vector3(0, 2.95, 0)))
	ElfKit.gem(_on("orvalho"), Vector3(0, 3.2, 0), 1.0, 0.24)
	for i in 5:
		_root([Vector3(sin(i * 1.3) * 0.8, 0.0, cos(i * 1.3) * 0.8), Vector3(sin(i * 1.3 + 0.7) * 0.75, 0.9, cos(i * 1.3 + 0.7) * 0.75), Vector3(sin(i * 1.3 + 1.6) * 0.7, 1.7, cos(i * 1.3 + 1.6) * 0.7)], 0.06, "casca", 1)
	_box(Vector3(1.8, 3.0, 1.8), Vector3(0, 1.5, 0))


## Torre de vigia: fina, com uma varanda em flor no alto.
func _ysm_tower() -> void:
	_lathe("pedra", [Vector2(2.5, -1.4), Vector2(2.4, 0.3), Vector2(1.9, 0.6), Vector2(1.5, 4.0), Vector2(1.4, 7.4), Vector2(2.0, 8.2)], 16)
	for i in 3:
		var angle := TAU * i / 3.0
		_root([_around(3.2, angle, -0.4).origin, _around(2.0, angle + 0.6, 1.8).origin, _around(1.65, angle + 1.8, 4.4).origin, _around(1.55, angle + 3.0, 7.0).origin, _around(2.1, angle + 3.6, 8.4).origin], 0.22)
	for i in 8:
		_petal(Vector3(0, 8.2, 0), TAU * i / 8.0, [Vector2(3.0, 0.9), Vector2(2.6, 0.45), Vector2(2.0, 0.1), Vector2(0.4, -0.1)], [0.03, 0.36, 0.42, 0.4], IVORY, Color("#d4d4c0"))
		if i % 2 == 0:
			_tube("casca", [_around(1.9, TAU * i / 8.0, 8.2).origin, _around(2.0, TAU * i / 8.0, 9.6).origin, _around(1.5, TAU * i / 8.0, 10.6).origin], [0.1, 0.09, 0.07], 6)
	_bud_roof(Vector3(0, 10.3, 0), 1.9, 4.4, 7, GOLD, Color("#f0d492"))
	_lathe("aurora", [Vector2(0.0, 8.7), Vector2(0.42, 9.2), Vector2(0.3, 9.8), Vector2(0.0, 10.2)], 9)
	_elf_door(_around(1.98, 0.0, 0.2), 1.2, 2.1)
	for info: Array in [[0.5, 3.4], [-0.6, 5.2], [0.4, 6.6]]:
		_window(_around(1.52, info[0], info[1]), 0.55, 1.0, "aurora")
	_box(Vector3(3.6, 9.0, 3.6), Vector3(0, 4.0, 0))


## Cerca baixa de 5 m, de galhos trançados.
func _ysm_fence() -> void:
	for i in 6:
		var x := -2.5 + i
		_root([Vector3(x, -0.2, 0), Vector3(x + 0.1 * (1 if i % 2 == 0 else -1), 0.6, 0), Vector3(x, 1.15, 0)], 0.07, "casca", 2)
	for y: float in [0.45, 0.85]:
		var line := PackedVector3Array()
		for i in 11:
			line.append(Vector3(-2.5 + i * 0.5, y + 0.1 * sin(i * 1.7), 0.08 * (1 if i % 2 == 0 else -1)))
		ElfKit.braid(_on("casca"), line, 0.05, 2, 9.0, 1.0)
	for i in 6:
		ElfKit.blade(_on("folha"), Vector3(-2.3 + i * 0.9, 0.85, 0.05), Vector3(0.5, 0.5, 0.6).normalized(), Vector3.UP, 0.36, 0.2, GREEN)
	_box(Vector3(5.0, 1.0, 0.4), Vector3(0, 0.5, 0))


## Tenda do Posto da Raiz: pano claro sobre arcos vivos.
func _ysm_tent() -> void:
	for side: float in [-1.0, 1.0]:
		_root([Vector3(side * 2.0, -0.1, 1.8), Vector3(side * 1.7, 1.4, 1.6), Vector3(0, 3.0, 1.2), Vector3(-side * 0.5, 3.5, 1.1)], 0.12, "casca", 2)
	_root([Vector3(0, 3.0, 1.2), Vector3(0, 2.7, -0.6), Vector3(0, 1.4, -2.0), Vector3(0, -0.1, -2.5)], 0.11, "casca", 2)
	var ridge: Array[Vector3] = [Vector3(0, 3.05, 1.9), Vector3(0, 2.95, 0.6), Vector3(0, 2.3, -1.0), Vector3(0, 0.0, -2.6)]
	for side: float in [-1.0, 1.0]:
		var foot: Array[Vector3] = [Vector3(side * 2.3, 0.0, 2.0), Vector3(side * 2.4, 0.0, 0.7), Vector3(side * 2.0, 0.0, -1.0), Vector3(side * 0.1, 0.0, -2.6)]
		var middle: Array[Vector3] = [Vector3(side * 1.35, 1.75, 1.95), Vector3(side * 1.45, 1.6, 0.65), Vector3(side * 1.2, 1.2, -1.0), Vector3(side * 0.05, 0.0, -2.6)]
		for i in 3:
			var color := Color("#dfe4d2").darkened(0.08 * (i % 2))
			MeshKit.quad(_on("pano"), ridge[i], ridge[i + 1], middle[i + 1], middle[i], color)
			MeshKit.quad(_on("pano"), middle[i], middle[i + 1], foot[i + 1], foot[i], color.lerp(TEAL, 0.5 if i % 2 == 0 else 0.3))
	_bud(Vector3(0, 2.6, 1.5), 0.2, "orvalho")
	MeshKit.box(_on("pano"), Transform3D(Basis(), Vector3(-0.9, 0.2, -0.3)), Vector3(0.9, 0.24, 2.0), Color("#6f8f86"))
	_box(Vector3(0.6, 2.0, 4.0), Vector3(-1.9, 1.0, 0))
	_box(Vector3(0.6, 2.0, 4.0), Vector3(1.9, 1.0, 0))
	_box(Vector3(3.6, 2.0, 0.8), Vector3(0, 1.0, -1.8))


## Oficina dos artesãos: telhado aberto, bancada, roda d'água e a libélula de latão que a Tamsin monta.
func _ysm_workshop() -> void:
	_block("piso", Vector3(0, -0.4, 0), Vector3(9.0, 1.1, 6.6))
	for x: float in [-4.0, 4.0]:
		for z: float in [-2.8, 2.8]:
			_root([Vector3(x, 0, z), Vector3(x * 1.03, 1.8, z), Vector3(x * 0.9, 3.5, z * 0.9), Vector3(x * 0.4, 4.5, z * 0.4)], 0.22)
			_box(Vector3(0.7, 3.0, 0.7), Vector3(x, 1.5, z))
	_bud_roof(Vector3(-2.0, 3.6, 0), 3.1, 2.0, 8, GOLD, Color("#ecd08c"), 0.8)
	_bud_roof(Vector3(2.2, 3.5, 0), 3.1, 2.2, 8, TEAL, Color("#a4dcc4"), 0.8)
	_block("madeira", Vector3(0, 0.95, -2.0), Vector3(6.4, 0.16, 1.2))
	_block("casca", Vector3(0, 0.5, -2.1), Vector3(5.8, 0.9, 0.8))
	_box(Vector3(6.4, 1.2, 1.4), Vector3(0, 0.6, -2.0))
	for i in 7:
		_gear("ouro", _rng.randf_range(0.16, 0.36), 9, 0.08, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + _rng.randf_range(-0.2, 0.2)), Vector3(-2.8 + i * 0.9, 1.1, -2.0 + 0.3 * (i % 2))))
	_gear("ouro", 1.15, 14, 0.18, Transform3D(Basis(), Vector3(-3.0, 2.3, -2.95)))
	_gear("prata", 0.7, 10, 0.18, Transform3D(Basis(Vector3.BACK, 0.2), Vector3(-1.4, 1.95, -2.95)))
	# A libélula.
	_tube("ouro", [Vector3(1.0, 1.7, 0.2), Vector3(1.9, 1.8, 0.0), Vector3(3.2, 1.6, -0.5), Vector3(4.4, 1.3, -0.9)], [0.2, 0.26, 0.13, 0.05], 8)
	_lathe("orvalho", [Vector2(0.0, -0.18), Vector2(0.2, 0.0), Vector2(0.0, 0.18)], 8, Vector3(0.85, 1.74, 0.34))
	for side: float in [-1.0, 1.0]:
		for k in 2:
			ElfKit.blade(_on("prata"), Vector3(1.6 + k * 0.4, 1.95, 0), Vector3(0.1 + k * 0.3, 0.12, side).normalized(), Vector3.UP, 1.9 - k * 0.3, 0.5, Color("#d8f0ec"), 0.05)
	_tube("casca", [Vector3(2.0, 0.1, 0), Vector3(2.0, 1.6, 0)], [0.12, 0.08], 6)
	_box(Vector3(1.6, 1.4, 1.2), Vector3(2.0, 0.7, 0))


# --- Árvore-Coroa ----------------------------------------------------------------------------


## O tronco do tamanho de uma torre: raízes que abraçam a escada, porta de luz e lanternas de quem já se foi.
func _ysm_crown() -> void:
	_root([Vector3(0, -2.0, 0), Vector3(0.6, 6.0, 0), Vector3(-0.8, 14.0, -0.6), Vector3(0.4, 24.0, -1.4)], 6.2, "casca_grande", 7, 2.4, 0.62)
	for i in 13:
		var angle := TAU * i / 13.0 + 0.24
		# Um vão na frente, para a escada.
		if absf(wrapf(angle, -PI, PI)) < 0.34:
			continue
		var far := _rng.randf_range(13.0, 17.0)
		_root([_around(5.0, angle, 6.5).origin, _around(7.4, angle + 0.06, 2.8).origin, _around(10.0, angle + 0.16, 1.1).origin, _around(far, angle + 0.3, -0.9).origin], 1.25, "casca_grande", 3, 4.0, 0.25)
		var spot := _around(8.6, angle + 0.1, 1.0).origin
		_box_at(Vector3(2.0, 3.0, 6.5), Transform3D(Basis(Vector3.UP, angle + 0.12), spot))
	# A porta de luz.
	var door := Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0, 0.0, 6.5))
	MeshKit.plate(_on("aurora"), _ogive(3.0, 5.4), 0.3, 0.1, door)
	for k in 3:
		_frame(_ogive(3.3 + k * 0.7, 5.7 + k * 0.6), Transform3D(door.basis, door.origin + Vector3(0, 0, 0.1 - k * 0.22)), 0.24 - k * 0.04, ["ouro", "casca", "casca"][k])
	MeshKit.plate(_on("prata"), ElfKit.crescent(0.8, 0.66), 0.2, 0.05, Transform3D(Basis(), Vector3(0, 6.9, 6.7)))
	ElfKit.gem(_on("orvalho"), Vector3(0, 7.05, 6.8), 0.7, 0.18)
	# Veios de luz sobem pelo tronco.
	for i in 9:
		var angle := TAU * i / 9.0 + 0.3
		var line := PackedVector3Array()
		var radii := PackedFloat32Array()
		for k in 8:
			line.append(_around(6.35 - k * 0.12, angle + 0.25 * sin(k * 1.1 + i), 1.6 + k * 1.5).origin)
			radii.append(0.12 * (1.0 - k / 8.5))
		_tube("orvalho", line, radii, 5)
	for i in 22:
		var angle := -1.5 + 3.0 * i / 21.0
		var tall := 5.4 + 2.6 * sin(i * 2.1)
		var hang := _around(7.6 + 1.6 * absf(sin(i * 1.3)), angle, tall).origin
		_tube("prata", [hang + Vector3.UP * 3.0, hang], [0.02, 0.02], 3)
		_bud(hang, 0.34, ["aurora", "orvalho", "lua"][i % 3])
	for i in 6:
		var angle := TAU * i / 6.0 + 0.5
		_crown("copa_verde", _around(9.0, angle, 22.0).origin, 3.4)
	_crown("copa_verde", Vector3(0, 27.0, -1.0), 4.4)
	for i in 8:
		var angle := -1.9 + 3.8 * i / 7.0
		_flowers(_around(11.0, angle, 0.1).origin, Vector2(0.9, 0.9), 6, 0.42, [IVORY, ROSE, GOLD])
	_box(Vector3(11.0, 14.0, 11.0), Vector3(0, 6.0, 0))


## Cais do lago: tábuas claras sobre a água, com as lanternas de papel empilhadas.
func _ysm_pier() -> void:
	for i in 17:
		_block("madeira", Vector3(0, 0.5, -0.4 - i * 0.62), Vector3(2.8 + 0.12 * (i % 3), 0.12, 0.54), Vector3(0, 0.02 * ((i % 3) - 1), 0), 0.15)
	_lathe("madeira", [Vector2(2.6, 0.38), Vector2(2.6, 0.56), Vector2(0.0, 0.57)], 14, Vector3(0, 0, -12.2))
	for i in 5:
		for side: float in [-1.0, 1.0]:
			_root([Vector3(side * 1.45, -1.6, -1.0 - i * 2.3), Vector3(side * 1.5, 0.4, -1.0 - i * 2.3), Vector3(side * 1.42, 1.3, -1.0 - i * 2.3)], 0.12, "casca", 2)
			if i % 2 == 0:
				_bud(Vector3(side * 1.42, 1.75, -1.0 - i * 2.3), 0.24, "aurora")
	for i in 6:
		_lathe("aurora", [Vector2(0.2, 0.0), Vector2(0.28, 0.18), Vector2(0.2, 0.4), Vector2(0.0, 0.42)], 7, Vector3(-0.9 + 0.42 * (i % 3), 0.58 + 0.42 * float(i / 3), 0.1))


func _ysm_reeds() -> void:
	for i in 26:
		var foot := Vector3(_rng.randf_range(-1.1, 1.1), -0.3, _rng.randf_range(-0.7, 0.7))
		var tall := _rng.randf_range(0.9, 2.0)
		var lean := Vector3(_rng.randf_range(-0.3, 0.3), tall, _rng.randf_range(-0.2, 0.2))
		MeshKit.tube(_on("folha"), [foot, foot + lean * 0.6, foot + lean], [0.035, 0.025, 0.005], 4, GREEN.darkened(_rng.randf() * 0.25))
		if i % 4 == 0:
			_lathe("madeira", [Vector2(0.0, 0.0), Vector2(0.07, 0.05), Vector2(0.07, 0.3), Vector2(0.0, 0.36)], 6, foot + lean * 0.94)
	for i in 4:
		var at := Vector3(_rng.randf_range(-1.6, 1.6), 0.02, _rng.randf_range(-1.2, 1.2))
		MeshKit.lathe(_on("folha"), [Vector2(0.42, 0.0), Vector2(0.0, 0.03)], 9, GREEN.darkened(0.15), at)
		if i % 2 == 0:
			ElfKit.flower(_on("folha"), at + Vector3.UP * 0.06, Vector3.UP, 0.5, IVORY, 7, GOLD)


# --- Bosque de Breu --------------------------------------------------------------------------


## Árvore negra: tronco retorcido, sem folha, com espinhos de vidro onde a seiva secou.
func _pitch_tree(trunk: PackedVector3Array, radius: float, branches: Array) -> void:
	_root(trunk, radius, "breu", 3, 5.0, 0.4)
	for i in 6:
		var angle := TAU * i / 6.0 + _rng.randf() * 0.5
		_root([Vector3.UP * radius * 2.6, _around(radius * 2.0, angle, radius * 1.1).origin, _around(radius * 4.6, angle + 0.4, 0.1).origin, _around(radius * 6.0, angle + 0.7, -0.4).origin], radius * 0.42, "breu", 1)
	for branch: Array in branches:
		var foot: Vector3 = branch[0]
		var tip: Vector3 = branch[1]
		var knee := foot.lerp(tip, 0.55) + Vector3(0, 0.7, 0)
		_root([foot, knee, tip], radius * 0.45, "breu", 2, 5.0, 0.15)
		for k in 4:
			var at := knee.lerp(tip, 0.1 + 0.3 * k)
			MeshKit.crystal(_on("vidro_noite" if k % 2 == 0 else "noite"), at, Vector3(_rng.randf_range(-0.4, 0.4), -1.0, _rng.randf_range(-0.4, 0.4)).normalized(), _rng.randf_range(0.4, 0.9), 0.08, Color.WHITE)
	# A seiva escorre por rachaduras que brilham pouco.
	for i in 3:
		var angle := TAU * i / 3.0 + 0.4
		_tube("noite", [_around(radius * 0.95, angle, 0.7).origin, _around(radius * 1.0, angle + 0.35, 1.5).origin, _around(radius * 0.88, angle + 0.1, 2.3).origin], [0.02, 0.07, 0.01], 4)
	_box(Vector3(radius * 2.4, 4.0, radius * 2.4), Vector3(0, 2.0, 0))


func _brk_tree_a() -> void:
	_pitch_tree([Vector3(0, -0.4, 0), Vector3(0.7, 2.2, 0.1), Vector3(-0.4, 4.6, 0.0), Vector3(0.6, 7.0, -0.3)], 0.55, [[Vector3(-0.3, 4.4, 0), Vector3(-3.4, 5.6, 0.4)], [Vector3(0.2, 5.4, 0), Vector3(3.2, 6.8, -0.5)], [Vector3(0.4, 6.4, 0), Vector3(-0.8, 9.0, -1.0)], [Vector3(0.5, 6.0, 0), Vector3(1.0, 6.6, -3.0)]])


func _brk_tree_b() -> void:
	_pitch_tree([Vector3(0, -0.4, 0), Vector3(-0.9, 1.8, 0.0), Vector3(-0.5, 3.6, 0.1), Vector3(1.4, 5.2, 0.0)], 0.48, [[Vector3(1.0, 4.8, 0), Vector3(3.6, 4.4, 0.4)], [Vector3(-0.5, 3.6, 0), Vector3(-3.0, 4.4, -0.5)], [Vector3(1.2, 5.0, 0), Vector3(1.6, 7.4, -0.8)]])
	_crown("copa_noite", Vector3(1.4, 6.6, -0.6), 0.62)
	_crown("copa_noite", Vector3(-2.6, 4.9, -0.5), 0.5)


func _brk_thorns() -> void:
	for i in 5:
		var angle := TAU * i / 5.0 + 0.3
		var high := _rng.randf_range(1.2, 2.2)
		var from := _around(1.4, angle, -0.2).origin
		var to := _around(1.5, angle + 2.2, -0.2).origin
		var line := ElfKit.curve([from, from.lerp(to, 0.3) + Vector3.UP * high, from.lerp(to, 0.7) + Vector3.UP * high * 0.8, to], 5)
		ElfKit.braid(_on("breu"), line, 0.13, 2, 8.0, 0.7)
		for k in range(1, line.size() - 1):
			MeshKit.crystal(_on("vidro_noite"), line[k], Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.2, 1), _rng.randf_range(-1, 1)).normalized(), 0.34, 0.05, Color.WHITE)
	for i in 3:
		ElfKit.gem(_on("noite"), _around(0.7, i * 2.1, 0.5).origin, 0.34, 0.1)
	_box(Vector3(2.8, 1.4, 2.8), Vector3(0, 0.6, 0))


## Seiva que virou vidro: lascas altas com um resto de luz dentro.
func _brk_glass() -> void:
	for i in 8:
		var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 8.0)
		var lean := (Vector3.UP * 1.6 + way * _rng.randf_range(0.2, 0.9)).normalized()
		MeshKit.crystal(_on("vidro_noite" if i % 3 != 0 else "noite"), way * _rng.randf_range(0.2, 0.7) + Vector3.DOWN * 0.3, lean, _rng.randf_range(1.0, 2.7), _rng.randf_range(0.16, 0.3), Color.WHITE)
	_box(Vector3(1.4, 2.0, 1.4), Vector3(0, 0.9, 0))


# --- Acampamento sem Estrelas ----------------------------------------------------------------


## Tenda dos Semluz: três lascas de vidro apoiadas umas nas outras e pano cinza esticado entre elas.
func _smb_tent() -> void:
	var peak := Vector3(0, 3.4, -0.2)
	var feet: Array[Vector3] = [Vector3(-2.3, -0.1, 1.7), Vector3(-2.0, -0.1, -2.0), Vector3(2.0, -0.1, -2.0), Vector3(2.3, -0.1, 1.7)]
	for foot in feet:
		var way := (peak - foot).normalized()
		MeshKit.crystal(_on("vidro_noite"), foot, way, foot.distance_to(peak) * 1.22, 0.15, Color.WHITE)
	for i in 3:
		var a := feet[i]
		var b := feet[i + 1]
		var low := a.lerp(b, 0.5) + Vector3(0, 0.05, 0) + (a.lerp(b, 0.5) - Vector3(0, 0, -0.2)).normalized() * 0.2
		var color := Color("#5c5268").darkened(0.12 * (i % 2))
		for face: Array in [[peak, a, low], [peak, low, b]]:
			MeshKit.triangle(_on("pano"), face[0], face[1], face[2], color)
			color = color.darkened(0.1)
	MeshKit.triangle(_on("pano"), peak, feet[3], feet[3] + Vector3(-1.1, 0.0, 0.3), Color("#4e4460"))
	MeshKit.triangle(_on("pano"), peak, feet[0] + Vector3(1.1, 0.0, 0.3), feet[0], Color("#4e4460"))
	ElfKit.gem(_on("noite"), Vector3(0, 2.3, 0.6), 0.5, 0.13)
	_tube("breu", [Vector3(0, 3.2, 0.1), Vector3(0, 2.5, 0.6)], [0.02, 0.02], 3)
	_box(Vector3(3.8, 2.0, 0.8), Vector3(0, 1.0, -1.7))
	_box(Vector3(0.8, 2.0, 3.6), Vector3(-1.9, 1.0, 0))
	_box(Vector3(0.8, 2.0, 3.6), Vector3(1.9, 1.0, 0))


## Tenda do conselho: uma coroa de lascas com o pano em gomos.
func _smb_hall() -> void:
	var sides := 8
	for i in sides:
		var angle := TAU * (i + 0.5) / sides
		var foot := _around(5.2, angle, -0.2).origin
		var knee := _around(4.2, angle, 3.2).origin
		MeshKit.crystal(_on("vidro_noite"), foot, (knee - foot).normalized(), foot.distance_to(knee) * 1.5, 0.28, Color.WHITE)
		var next := TAU * (i + 1.5) / sides
		var color := Color("#5a4e68").darkened(0.14 * (i % 2))
		if i != sides - 1:
			MeshKit.quad(_on("pano"), _around(4.1, angle, 3.3).origin, _around(4.1, next, 3.3).origin, _around(4.9, next, 0.0).origin, _around(4.9, angle, 0.0).origin, color)
			_box_at(Vector3(4.0, 3.0, 0.8), _around(4.5, (angle + next) / 2.0, 1.5))
		MeshKit.quad(_on("pano"), _around(0.9, angle, 5.6).origin, _around(0.9, next, 5.6).origin, _around(4.4, next, 3.1).origin, _around(4.4, angle, 3.1).origin, color.lightened(0.06))
	MeshKit.crystal(_on("noite"), Vector3(0, 4.6, 0), Vector3.UP, 2.6, 0.45, Color.WHITE)
	for side: float in [-1.0, 1.0]:
		_root([Vector3(side * 2.2, 0, 5.0), Vector3(side * 2.4, 2.4, 5.2), Vector3(side * 1.2, 4.0, 4.9), Vector3(0, 4.4, 4.7)], 0.2, "breu")
	_hollow_sun(Transform3D(Basis(), Vector3(0, 3.9, 5.0)), 0.8)


## O sinal dos Semluz: um sol oco, com o meio que falta.
func _hollow_sun(place: Transform3D, radius: float) -> void:
	MeshKit.hoop(_on("noite"), place.origin, radius * 0.5, radius * 0.08, 0.0, TAU, place.basis, 5)
	for i in 8:
		var way := place.basis * Vector3.UP.rotated(Vector3.BACK, TAU * i / 8.0)
		MeshKit.crystal(_on("noite"), place.origin + way * radius * 0.62, way, radius * (0.5 if i % 2 == 0 else 0.3), radius * 0.07, Color.WHITE)


func _smb_banner() -> void:
	_root([Vector3(0, -0.2, 0), Vector3(0.08, 2.4, 0), Vector3(-0.05, 4.8, 0)], 0.11, "breu", 2)
	_tube("breu", [Vector3(-1.1, 4.4, 0.05), Vector3(1.1, 4.5, 0.05)], [0.06, 0.06], 5)
	for i in 5:
		var x := -1.0 + i * 0.4
		var low := 1.6 - 0.4 * ((i * 3) % 4) * 0.5
		MeshKit.quad(_on("pano"), Vector3(x, 4.4, 0.1), Vector3(x + 0.4, 4.42, 0.1), Vector3(x + 0.38, low + 0.3, 0.16 + 0.05 * (i % 2)), Vector3(x + 0.06, low, 0.16), Color("#4a3c62").darkened(0.14 * (i % 2)))
	_hollow_sun(Transform3D(Basis(), Vector3(0, 3.3, 0.26)), 0.62)
	_box(Vector3(0.6, 3.0, 0.6), Vector3(0, 1.5, 0))


## Fogueira fria: lascas em volta de uma chama roxa que não esquenta.
func _smb_fire() -> void:
	for i in 9:
		var angle := TAU * i / 9.0
		MeshKit.crystal(_on("vidro_noite"), _around(1.0, angle, -0.2).origin, (_around(1.0, angle, 0.0).origin * 0.7 + Vector3.UP).normalized(), _rng.randf_range(0.6, 1.0), 0.18, Color.WHITE)
	for i in 6:
		var way := Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * 0.42
		MeshKit.crystal(_on("noite" if i % 2 == 0 else "lua"), way, (Vector3.UP * 1.5 + way * (0.9 if i % 2 == 0 else -0.6)).normalized(), 1.6 - i * 0.2, 0.13, Color.WHITE)
	_box(Vector3(1.8, 1.0, 1.8), Vector3(0, 0.5, 0))


func _smb_barricade() -> void:
	for i in 7:
		var x := -2.4 + i * 0.8
		var way := Vector3(_rng.randf_range(-0.25, 0.25), 1.0, 0.55).normalized()
		MeshKit.crystal(_on("vidro_noite" if i % 3 != 1 else "breu"), Vector3(x, -0.2, -0.5), way, _rng.randf_range(1.6, 2.6), 0.17, Color.WHITE)
	_root([Vector3(-2.7, 0.4, -0.2), Vector3(-1.0, 0.9, 0.1), Vector3(0.9, 0.6, -0.1), Vector3(2.7, 0.9, 0.0)], 0.14, "breu", 2)
	_box(Vector3(5.2, 1.5, 1.2), Vector3(0, 0.7, 0))


## Caixotes, potes de vidro com luz presa e lanças encostadas.
func _smb_cache() -> void:
	for info: Array in [[Vector3(-0.6, 0.4, -0.3), 0.8, 0.3], [Vector3(0.4, 0.35, -0.4), 0.7, -0.2], [Vector3(-0.2, 1.05, -0.35), 0.6, 0.6]]:
		MeshKit.box(_on("breu"), Transform3D(Basis(Vector3.UP, info[2]), info[0]), Vector3.ONE * float(info[1]))
	for i in 5:
		var at := Vector3(-0.9 + i * 0.45, 0.0, 0.55 + 0.15 * (i % 2))
		_lathe("vidro_noite", [Vector2(0.14, 0.0), Vector2(0.18, 0.3), Vector2(0.09, 0.42)], 8, at)
		ElfKit.gem(_on("orvalho"), at + Vector3.UP * 0.62, 0.22, 0.06)
	for i in 3:
		_tube("breu", [Vector3(1.0 + i * 0.14, 0, 0.1), Vector3(0.7 + i * 0.12, 2.3, -0.5)], [0.035, 0.03], 5)
		MeshKit.crystal(_on("vidro_noite"), Vector3(0.7 + i * 0.12, 2.25, -0.5), Vector3(-0.1, 1, -0.2).normalized(), 0.5, 0.07, Color.WHITE)
	_box(Vector3(2.4, 1.2, 1.4), Vector3(0, 0.6, 0))


# --- O que restou do sul antigo --------------------------------------------------------------


## Arco de pedra de quando o sul ainda era Altacopa, com metade no chão.
func _rui_arch() -> void:
	_lathe("pedra_noite", [Vector2(1.1, -0.6), Vector2(1.05, 0.4), Vector2(0.75, 0.6), Vector2(0.62, 3.4), Vector2(0.86, 3.8), Vector2(0.86, 4.1), Vector2(0.0, 4.1)], 12, Vector3(-3.0, 0, 0))
	_lathe("pedra_noite", [Vector2(1.1, -0.6), Vector2(1.05, 0.4), Vector2(0.75, 0.6), Vector2(0.68, 2.0), Vector2(0.3, 2.4), Vector2(0.0, 2.3)], 12, Vector3(3.0, 0, 0))
	for i in 6:
		var angle := PI - i * 0.24
		MeshKit.box(_on("pedra_noite"), Transform3D(Basis(Vector3.BACK, angle), Vector3(cos(angle) * 3.0, 4.2 + sin(angle) * 2.6, 0)), Vector3(0.9, 0.82, 1.1), Color.WHITE.darkened(_rng.randf() * 0.2))
	for i in 5:
		MeshKit.box(_on("pedra_noite"), Transform3D(Basis.from_euler(Vector3(_rng.randf(), _rng.randf() * TAU, _rng.randf())), Vector3(0.6 + i * 0.7, 0.25, 1.0 + _rng.randf_range(-0.7, 1.0))), Vector3(0.9, 0.8, 1.1) * _rng.randf_range(0.6, 1.0), Color.WHITE.darkened(_rng.randf() * 0.25))
	_root([Vector3(-3.9, -0.2, 0.6), Vector3(-3.5, 1.8, 0.8), Vector3(-2.4, 3.6, 0.6), Vector3(-2.0, 5.6, 0.2)], 0.16, "breu", 2)
	_box(Vector3(1.8, 4.0, 1.8), Vector3(-3.0, 2.0, 0))
	_box(Vector3(1.8, 2.4, 1.8), Vector3(3.0, 1.2, 0))


func _rui_column() -> void:
	_lathe("pedra_noite", [Vector2(0.95, -0.5), Vector2(0.9, 0.3), Vector2(0.62, 0.45), Vector2(0.52, 2.6), Vector2(0.2, 3.2), Vector2(0.0, 2.9)], 12)
	_ring("prata", Vector3(0, 0.5, 0), 0.66, 0.05)
	var fallen := Transform3D(Basis.from_euler(Vector3(0, 0.6, PI / 2.0)), Vector3(2.4, 0.45, 0.8))
	for i in 3:
		var part := MeshKit.begin()
		MeshKit.lathe(part, [Vector2(0.0, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(0.0, 0.5)], 10)
		_on("pedra_noite").append_from(part.commit(), 0, fallen * Transform3D(Basis(), Vector3(0.05 * i, -1.2 + i * 1.15, 0)))
	_box(Vector3(1.4, 2.8, 1.4), Vector3(0, 1.4, 0))
	_box(Vector3(3.0, 1.0, 1.6), Vector3(2.4, 0.4, 0.8))


func _rui_wall() -> void:
	for i in 7:
		var x := -3.0 + i
		var tall := 1.0 + 1.9 * absf(sin(i * 1.7 + 0.5))
		MeshKit.box(_on("pedra_noite"), Transform3D(Basis(Vector3.UP, 0.04 * sin(i * 3.0)), Vector3(x, tall / 2.0 - 0.3, 0)), Vector3(1.05, tall + 0.6, 0.8), Color.WHITE.darkened(_rng.randf() * 0.2))
	var place := Transform3D(Basis(), Vector3(-1.0, 0.8, 0.42))
	MeshKit.plate(_on("vidro_noite"), _ogive(0.9, 1.5), 0.1, 0.02, place)
	_frame(_ogive(0.95, 1.55), place, 0.08, "prata")
	_root([Vector3(3.6, -0.2, 0.5), Vector3(2.0, 1.2, 0.6), Vector3(0.6, 1.6, 0.5), Vector3(-0.4, 3.0, 0.2)], 0.13, "breu", 2)
	_box(Vector3(7.0, 2.2, 0.9), Vector3(0, 1.0, 0))


## Casa redonda igual às do norte, vista cem anos depois.
func _rui_house() -> void:
	const SIDES := 16
	for i in SIDES:
		var angle := TAU * i / SIDES
		var tall := 0.9 + 2.3 * absf(sin(i * 0.9 + 0.3))
		if i == 0:
			continue
		MeshKit.box(_on("pedra_noite"), _around(3.2, angle, tall / 2.0 - 0.4), Vector3(1.34, tall + 0.8, 0.5), Color.WHITE.darkened(_rng.randf() * 0.2))
	for i in 3:
		_petal(Vector3(0.3, 2.4, 0), 2.4 + i * 0.7, [Vector2(4.3, 0.3), Vector2(3.8, -0.1), Vector2(3.0, 0.5), Vector2(1.8, 1.6), Vector2(1.0, 2.1)], [0.02, 0.28, 0.32, 0.26, 0.05], Color("#5c5a70"), Color("#453f58"))
	_rubble(Vector3(0.4, 0, 0.6), Vector2(2.0, 1.8), 10, 0.7, "pedra_noite")
	_root([Vector3(-1.0, -0.3, -1.0), Vector3(-1.2, 2.0, -0.8), Vector3(-0.2, 4.2, -0.6), Vector3(1.2, 5.6, -1.0)], 0.4, "breu", 3)
	for i in 4:
		MeshKit.crystal(_on("noite" if i == 0 else "vidro_noite"), Vector3(1.2 - i * 0.7, 0.0, 1.0 - i * 0.4), Vector3(0.2 * i - 0.3, 1, 0.1).normalized(), 1.3 - i * 0.15, 0.17, Color.WHITE)
	_box(Vector3(5.6, 2.4, 5.6), Vector3(0, 1.0, 0))


## Um pórtico da pedra do kit antigo não serve aqui: "chapa" não existe entre os materiais do reino.
func _rubble(at: Vector3, spread: Vector2, amount: int, size: float, look := "pedra") -> void:
	for i in amount:
		var wide := size * _rng.randf_range(0.35, 1.2)
		_block(look, at + Vector3(_rng.randf_range(-spread.x, spread.x), wide * 0.22, _rng.randf_range(-spread.y, spread.y)), Vector3(wide * 1.3, wide * 0.7, wide), Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf() * TAU, _rng.randf_range(-0.5, 0.5)), 0.35)


func _rui_lamp() -> void:
	_root([Vector3(0, -0.1, 0), Vector3(0.2, 1.3, -0.05), Vector3(0.0, 2.7, -0.1), Vector3(0.3, 3.3, 0.3), Vector3(0.3, 3.0, 0.8)], 0.12, "breu", 3, 7.0, 0.35)
	ElfKit.lantern(_on("vidro_noite"), _on("breu"), Vector3(0.3, 2.9, 0.8), 0.28)
	_box(Vector3(0.5, 2.6, 0.5), Vector3(0, 1.3, 0))


# --- Ithravel visto de fora ------------------------------------------------------------------


func _night_roof(at: Vector3, radius: float, tall: float, broken := false) -> void:
	for i in 8:
		if broken and i in [1, 2, 5]:
			continue
		_petal(at, TAU * i / 8.0, [Vector2(radius * 1.35, -0.3), Vector2(radius * 1.15, 0.0), Vector2(radius * 0.8, tall * 0.3), Vector2(radius * 0.35, tall * 0.7), Vector2(0.03, tall)], [0.02, 0.36, 0.42, 0.42, 0.42], Color("#3a3f78").darkened(0.12 * (i % 2)), Color("#5a5fa8"), "telha")


func _ith_tower() -> void:
	_lathe("pedra_noite", [Vector2(3.6, -2.0), Vector2(3.4, 0.6), Vector2(2.7, 1.0), Vector2(2.4, 7.0), Vector2(2.5, 12.0), Vector2(3.3, 13.0), Vector2(3.3, 14.0), Vector2(2.4, 14.0)], 14)
	_night_roof(Vector3(0, 14.0, 0), 3.0, 7.5, true)
	for info: Array in [[0.0, 3.0], [0.7, 6.4], [-0.6, 9.4], [0.1, 11.4]]:
		_window(_around(2.52, info[0], info[1]), 0.8, 1.7, "seiva", "prata")
	for i in 3:
		var angle := TAU * i / 3.0
		_root([_around(4.2, angle, -0.5).origin, _around(2.9, angle + 0.7, 3.0).origin, _around(2.6, angle + 1.9, 7.4).origin, _around(2.9, angle + 3.0, 12.4).origin], 0.3, "breu", 2)
	_box(Vector3(5.4, 14.0, 5.4), Vector3(0, 6.0, 0))


## Trecho de 10 m da muralha do castelo, com uma ferida no alto.
func _ith_wall() -> void:
	_block("pedra_noite", Vector3(0, 2.4, 0), Vector3(10.2, 7.6, 2.4))
	for i in 7:
		if i != 4:
			_block("pedra_noite", Vector3(-4.4 + i * 1.46, 6.8, 0.6), Vector3(0.9, 1.4, 0.9), Vector3(0, 0, 0.06 * (i % 3 - 1)), 0.2)
	for x: float in [-3.4, 0.0, 3.4]:
		_window(Transform3D(Basis(), Vector3(x, 2.2, 1.24)), 1.1, 2.6, "seiva", "prata")
		_lathe("pedra_noite", [Vector2(0.5, -1.0), Vector2(0.36, 0.4), Vector2(0.3, 5.6), Vector2(0.5, 6.0)], 8, Vector3(x + 1.7, 0, 1.3))
	_root([Vector3(-5.4, -0.2, 1.8), Vector3(-2.6, 2.0, 1.6), Vector3(0.8, 4.6, 1.5), Vector3(3.8, 7.2, 0.9)], 0.26, "breu")
	_box(Vector3(10.2, 7.0, 2.6), Vector3(0, 3.0, 0))


## O corpo do castelo, tombado para um lado, que fecha a vista atrás do portão.
func _ith_keep() -> void:
	for info: Array in [[Vector3(0, 0, 0), 4.6, 15.0, 8.0], [Vector3(-7.6, 0, 1.4), 3.2, 11.0, 6.0], [Vector3(7.8, 0, 0.8), 3.4, 8.4, 0.0], [Vector3(-13.0, 0, -0.6), 2.4, 7.4, 5.0], [Vector3(13.2, 0, -1.0), 2.4, 12.4, 6.4]]:
		var at: Vector3 = info[0]
		var wide: float = info[1]
		var tall: float = info[2]
		_lathe("pedra_noite", [Vector2(wide * 1.2, -2.0), Vector2(wide * 1.14, 0.8), Vector2(wide * 0.95, 1.4), Vector2(wide * 0.9, tall * 0.8), Vector2(wide * 1.12, tall * 0.92), Vector2(wide * 1.12, tall), Vector2(0.0, tall)], 14, at)
		if info[3] > 0.0:
			_night_roof(at + Vector3.UP * tall, wide, info[3], wide > 4.0)
		else:
			_rubble(at + Vector3.UP * tall, Vector2(wide * 0.8, wide * 0.8), 12, 1.6, "pedra_noite")
		for k in 3:
			_window(_around(wide * 0.94, -0.5 + k * 0.5, tall * (0.3 + 0.18 * (k % 2)), at), wide * 0.3, wide * 0.6, "seiva", "prata")
		_box(Vector3(wide * 2.0, tall, wide * 2.0), at + Vector3.UP * tall / 2.0)
	for side: float in [-1.0, 1.0]:
		_root([Vector3(side * 15.0, -0.5, 3.0), Vector3(side * 10.0, 3.6, 4.4), Vector3(side * 5.0, 8.6, 4.8), Vector3(side * 1.0, 14.0, 4.2)], 0.6, "breu")
	_hollow_sun(Transform3D(Basis(), Vector3(0, 11.0, 4.7)), 1.7)
