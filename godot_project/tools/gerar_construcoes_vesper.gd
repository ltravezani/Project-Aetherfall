extends "res://tools/gerar_construcoes_valen.gd"
## Monta as construções das Ruínas do Amanhã: a muralha e as casas de Vésper com o kit futurista do Quaternius, e as
## máquinas, estufas e estantes dos três biomas com formas de código. Rode depois de gerar_materiais_futuro.gd:
##
##   godot --headless --path godot_project --script res://tools/gerar_construcoes_vesper.gd
##
## Como em Valen, a frente olha para +Z e cada construção vira uma malha só.

const LOOK := "res://assets/environment/materials/futuro_%s.tres"
## Peças repetidas às dezenas, que só precisam aparecer de perto.
const NEARBY := {
	"ves_lamp": 70.0, "ves_barricade": 70.0, "ves_shelter": 80.0, "ves_generator": 80.0, "fdy_channel": 80.0, "fdy_gears": 80.0, "gdn_tree_a": 90.0, "gdn_tree_b": 85.0,
	"gdn_tube": 75.0, "gdn_flower": 60.0, "gdn_arch": 90.0, "arq_shelf": 95.0, "arq_shelf_fallen": 80.0, "arq_hourglass": 85.0, "arq_books": 50.0, "mer_shard": 75.0,
}
const FLAT := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)

var _rng := RandomNumberGenerator.new()


func _initialize() -> void:
	for id: String in [
		"ves_wall", "ves_wall_broken", "ves_wall_rubble", "ves_tower", "ves_gate", "ves_house_a", "ves_house_b", "ves_house_c", "ves_ruin_a", "ves_ruin_b",
		"ves_forge", "ves_shelter", "ves_barricade", "ves_obelisk", "ves_lamp", "ves_generator",
		"fdy_hall", "fdy_chimney", "fdy_crucible", "fdy_crane", "fdy_furnace", "fdy_channel", "fdy_gears",
		"gdn_dome", "gdn_tree_a", "gdn_tree_b", "gdn_tube", "gdn_arch", "gdn_flower", "gdn_mother",
		"arq_shelf", "arq_shelf_fallen", "arq_arch", "arq_hourglass", "arq_clock", "arq_books",
		"mer_rib", "mer_shard",
	]:
		_rng.seed = hash(id)
		call("_" + id)
		for tool: SurfaceTool in _tools.values():
			tool.index()
		reach = NEARBY.get(id, 0.0)
		_save(id)
	quit()


# --- Ferramentas -----------------------------------------------------------------------------


func _on(look: String) -> SurfaceTool:
	var material: Material = load(LOOK % look)
	if not _tools.has(material):
		_tools[material] = MeshKit.begin()
	return _tools[material]


func _kit(model: String, at: Vector3, yaw := 0.0, size := Vector3.ONE) -> void:
	_add("future/" + model, Transform3D(Basis(Vector3.UP, yaw).scaled_local(size), at))


## Painel de parede de 4 m com a face para +Z local, centrado em "at". As peças do kit vêm deslocadas 2 m do eixo.
func _panel(model: String, at: Vector3, yaw := 0.0, tall := 1.0) -> void:
	_add("future/" + model, Transform3D(Basis(Vector3.UP, yaw), at) * Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3.ZERO) * Transform3D(Basis.from_scale(Vector3(1, tall, 1)), Vector3(2, 0, 0)))


func _block(look: String, at: Vector3, size: Vector3, turn := Vector3.ZERO, shade := 0.0) -> void:
	MeshKit.box(_on(look), Transform3D(Basis.from_euler(turn), at), size, Color.WHITE.darkened(_rng.randf() * shade))


func _tube(look: String, points: PackedVector3Array, radii: PackedFloat32Array, sides := 8) -> void:
	MeshKit.tube(_on(look), points, radii, sides)


func _lathe(look: String, profile: PackedVector2Array, sides := 12, at := Vector3.ZERO) -> void:
	MeshKit.lathe(_on(look), profile, sides, Color.WHITE, at)


func _ring(look: String, at: Vector3, radius: float, thick: float, basis := FLAT, from := 0.0, to := TAU) -> void:
	MeshKit.hoop(_on(look), at, radius, thick, from, to, basis)


func _gear(look: String, radius: float, teeth: int, thick: float, place: Transform3D) -> void:
	# A malha da engrenagem não traz cor por vértice, e sem ela o material sairia preto.
	var arrays := Steampunk.gear_mesh(radius, teeth, thick).surface_get_arrays(0)
	var white := PackedColorArray()
	white.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	white.fill(Color.WHITE)
	arrays[Mesh.ARRAY_COLOR] = white
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_on(look).append_from(mesh, 0, place)


func _rubble(at: Vector3, spread: Vector2, amount: int, size: float, look := "pedra") -> void:
	for i in amount:
		var spot := at + Vector3(_rng.randf_range(-spread.x, spread.x), 0, _rng.randf_range(-spread.y, spread.y))
		var wide := size * _rng.randf_range(0.35, 1.2)
		_block(look if i % 4 != 0 else "chapa", spot + Vector3.UP * wide * 0.22, Vector3(wide * 1.3, wide * 0.7, wide), Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf() * TAU, _rng.randf_range(-0.5, 0.5)), 0.35)


## Mostrador grande na parede, virado para +Z.
func _dial(at: Vector3, radius: float, light: String, turn := Basis.IDENTITY) -> void:
	_ring("bronze", at, radius, radius * 0.1, turn)
	_ring("bronze", at, radius * 0.66, radius * 0.035, turn)
	for i in 12:
		var angle := TAU * i / 12.0
		MeshKit.box(_on(light), Transform3D(turn * Basis(Vector3.BACK, -angle), at + turn * (Vector3(sin(angle), cos(angle), 0.04) * radius * 0.83)), Vector3(radius * 0.07, radius * (0.22 if i % 3 == 0 else 0.12), 0.1))
	for hand: Array in [[1.1, 0.6], [-0.5, 0.42]]:
		MeshKit.box(_on("bronze"), Transform3D(turn * Basis(Vector3.BACK, hand[0]), at + turn * Vector3(-sin(hand[0]) * radius * hand[1] * 0.5, cos(hand[0]) * radius * hand[1] * 0.5, 0.12)), Vector3(radius * 0.09, radius * hand[1], 0.08))


# --- Vésper ----------------------------------------------------------------------------------


## Alicerce de pedra, contrafortes e passarela de um trecho de 8 m da muralha. "tall" é a altura.
func _wall_base(tall: float) -> void:
	_block("pedra", Vector3(0, -1.2, 0), Vector3(8.3, 4.0, 3.0))
	for x: float in [-3.9, 3.9]:
		_block("chapa", Vector3(x, tall / 2.0, 0), Vector3(0.7, tall + 0.5, 3.1))
		_block("violeta", Vector3(x, tall * 0.55, 1.57), Vector3(0.12, tall * 0.5, 0.06))


func _ves_wall() -> void:
	_wall_base(5.2)
	for x: float in [-2.0, 2.0]:
		for face in 2:
			var yaw := face * PI
			var z := 1.2 - face * 2.4
			_panel("wallband_straight", Vector3(x, 0.4, z), yaw)
			_panel("topastra_straight", Vector3(x, 0.0, z * 0.92), yaw)
	_block("chapa", Vector3(0, 5.25, 0), Vector3(8.2, 0.35, 3.3))
	for i in 5:
		_block("pedra", Vector3(-3.2 + i * 1.6, 5.9, 1.35), Vector3(0.95, 1.0, 0.45), Vector3.ZERO, 0.25)
	_tube("cobre", [Vector3(-4.1, 5.0, -1.8), Vector3(4.1, 5.0, -1.8)], [0.16, 0.16])
	_box(Vector3(8.2, 6.5, 2.8), Vector3(0, 3.0, 0))


func _ves_wall_broken() -> void:
	_block("pedra", Vector3(0, -1.2, 0), Vector3(8.3, 4.0, 3.0))
	_block("chapa", Vector3(-3.9, 2.8, 0), Vector3(0.7, 5.7, 3.1))
	_block("violeta", Vector3(-3.9, 2.9, 1.57), Vector3(0.12, 2.6, 0.06))
	_block("chapa", Vector3(3.8, 1.0, 0.1), Vector3(0.7, 2.6, 3.0), Vector3(0, 0, -0.16))
	for face in 2:
		var yaw := face * PI
		var z := 1.2 - face * 2.4
		_panel("wallband_straight", Vector3(-2.0, 0.4, z), yaw)
		_panel("wallband_straight_broken", Vector3(2.0, 0.2, z), yaw, 0.7)
	_block("chapa", Vector3(-2.6, 3.7, 0), Vector3(3.0, 0.3, 3.2), Vector3(0, 0, -0.12))
	for i in 7:
		var x := -1.0 + i * 0.75
		_block("pedra", Vector3(x, 3.1 - i * 0.36, _rng.randf_range(-0.4, 0.4)), Vector3(0.9, 0.8, 2.2), Vector3(0, 0, _rng.randf_range(-0.2, 0.2)), 0.35)
	for i in 5:
		_tube("ferrugem", [Vector3(-0.6 + i * 0.5, 2.6, 0.2 - i * 0.1), Vector3(0.2 + i * 0.6, 3.6 + _rng.randf() * 0.8, 0.4), Vector3(0.8 + i * 0.6, 3.7, 0.9 - i * 0.3)], [0.05, 0.05, 0.03], 5)
	_rubble(Vector3(1.6, 0, 2.6), Vector2(2.6, 1.2), 13, 0.8)
	_rubble(Vector3(1.6, 0, -2.6), Vector2(2.6, 1.2), 9, 0.7)
	_box(Vector3(4.4, 5.0, 2.8), Vector3(-1.9, 2.4, 0))
	_box(Vector3(4.0, 2.6, 2.8), Vector3(2.0, 1.2, 0))


## Onde a muralha caiu inteira: entulho alto, ferros torcidos e uma chapa tombada.
func _ves_wall_rubble() -> void:
	_block("pedra", Vector3(0, -1.6, 0), Vector3(8.3, 4.0, 3.2))
	_rubble(Vector3(0, 0.3, 0), Vector2(3.8, 1.5), 34, 1.25)
	_rubble(Vector3(0, 0, 0), Vector2(4.2, 3.4), 16, 0.7)
	_kit("door_darkmetal", Vector3(1.6, 0.9, 1.2), 0.4, Vector3(1, 0.8, 1))
	for i in 7:
		var x := _rng.randf_range(-3.6, 3.6)
		_tube("ferrugem", [Vector3(x, 0.4, 0), Vector3(x + 0.3, 1.7, 0.2), Vector3(x + _rng.randf_range(-0.8, 0.8), 2.4, _rng.randf_range(-0.9, 0.9))], [0.07, 0.06, 0.03], 5)
	_box(Vector3(8.2, 2.4, 2.8), Vector3(0, 1.0, 0))


func _ves_tower() -> void:
	_block("pedra", Vector3(0, -0.8, 0), Vector3(6.6, 4.4, 6.6))
	for face in 4:
		var yaw := PI / 2.0 * face
		var out := Vector3.BACK.rotated(Vector3.UP, yaw)
		_panel("wallband_straight", out * 2.6 + Vector3.UP * 1.4, yaw)
		_panel("wallastra_straight_window", out * 2.6 + Vector3.UP * 4.4, yaw)
		_block("chapa", out * 2.9 + Vector3.UP * 7.7, Vector3(5.6, 0.6, 0.6).rotated(Vector3.UP, yaw).abs())
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_kit("column_large_straight", Vector3(x * 2.7, -0.4, z * 2.7), atan2(x, z), Vector3(0.75, 0.88, 0.75))
	_block("chapa", Vector3(0, 7.7, 0), Vector3(6.4, 0.4, 6.4))
	_lathe("chapa", [Vector2(2.3, 7.9), Vector2(1.9, 8.6), Vector2(0.9, 9.0), Vector2(0.7, 9.8), Vector2(0.0, 9.9)], 8)
	_lathe("luz", [Vector2(0.0, 9.9), Vector2(0.45, 10.4), Vector2(0.0, 11.2)], 8)
	for i in 4:
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 4.0 + PI / 4.0) * 0.65
		_tube("bronze", [way + Vector3.UP * 9.7, way * 1.1 + Vector3.UP * 10.5, Vector3.UP * 11.5], [0.07, 0.07, 0.05], 6)
	_dial(Vector3(0, 5.95, 3.35), 1.15, "violeta")
	_box(Vector3(6.4, 12.0, 6.4), Vector3(0, 5.0, 0))


## Portão: dois blocos com colunas, uma viga alta com mostrador e as folhas de ferro recolhidas.
func _ves_gate() -> void:
	for side: float in [-1.0, 1.0]:
		var x := side * 7.4
		_block("pedra", Vector3(x, -0.8, 0), Vector3(5.6, 4.0, 5.4))
		for face in 2:
			_panel("wallastra_straight", Vector3(x, 1.0, 2.3 - face * 4.6), face * PI)
			_panel("topcables_straight", Vector3(x, 1.0, 2.2 - face * 4.4), face * PI)
		_panel("wallband_straight", Vector3(x - side * 2.4, 1.0, 0), -side * PI / 2.0)
		_block("chapa", Vector3(x - side * 2.3, 5.0, 0), Vector3(0.6, 2.2, 5.0))
		for z: float in [-2.4, 2.4]:
			_kit("column_large_straight", Vector3(x - side * 2.7, -0.4, z), 0.0 if z > 0.0 else PI, Vector3(0.8, 0.82, 0.8))
			_kit("column_large_straight", Vector3(x + side * 2.7, -0.4, z), 0.0 if z > 0.0 else PI, Vector3(0.8, 0.7, 0.8))
		_block("chapa", Vector3(x, 6.3, 0), Vector3(6.4, 0.6, 6.0))
		# As folhas do portão ficaram emperradas quase todas dentro dos blocos.
		_kit("door_darkmetal", Vector3(-3.2 if side < 0.0 else 5.3, 0.2, 0.0), 0.0, Vector3(1.0, 1.45, 1.4))
		_lathe("luz", [Vector2(0.0, 6.6), Vector2(0.34, 7.0), Vector2(0.0, 7.7)], 8, Vector3(x, 0, 1.6))
		# Em três fatias: o preenchimento do mapa mede cada caixa pelo lado menor, e uma só fecharia a passagem.
		for slice: float in [-2.46, 0.0, 2.46]:
			_box(Vector3(2.48, 8.0, 5.8), Vector3(side * 6.9 + slice, 3.4, 0))
	_block("chapa", Vector3(0, 7.4, 0), Vector3(12.0, 1.5, 3.4))
	_block("bronze", Vector3(0, 8.3, 0), Vector3(12.6, 0.35, 3.8))
	_block("bronze", Vector3(0, 6.6, 0), Vector3(12.2, 0.22, 3.6))
	_dial(Vector3(0, 8.6, 1.95), 1.75, "violeta")
	for x: float in [-3.4, 3.4]:
		_gear("bronze", 0.95, 12, 0.3, Transform3D(Basis(), Vector3(x, 7.4, 1.8)))


## Casa de um ou dois andares: "walls" traz as peças de cada lado (frente, direita, fundo, esquerda), 4 m cada.
func _house(size: Vector2i, floors: int, walls: Array, roof := true) -> void:
	var half := Vector2(size) * 2.0
	_block("pedra", Vector3(0, -0.9, 0), Vector3(half.x * 2.0 + 0.5, 2.2, half.y * 2.0 + 0.5))
	for level in floors:
		for side in 4:
			var yaw: float = [0.0, PI / 2.0, PI, -PI / 2.0][side]
			var out := Vector3.BACK.rotated(Vector3.UP, yaw)
			var along := Vector3.RIGHT.rotated(Vector3.UP, yaw)
			var pieces: PackedStringArray = walls[level * 4 + side]
			var reach: float = half.y if side % 2 == 0 else half.x
			for i in pieces.size():
				if pieces[i] == "":
					continue
				var at := out * (reach - 0.12) + along * ((i - (pieces.size() - 1) / 2.0) * 4.0) + Vector3.UP * (0.2 + level * 3.3)
				_panel(pieces[i], at, yaw)
				_box_at(Vector3(4.0, 3.2, 0.7), Transform3D(Basis(Vector3.UP, yaw), at + Vector3.UP * 1.6 - out * 0.1))
		if level < floors - 1 or roof:
			_block("chapa", Vector3(0, 3.35 + level * 3.3, 0), Vector3(half.x * 2.0 + 0.5, 0.3, half.y * 2.0 + 0.5))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_kit("column_simple", Vector3(x * (half.x - 0.1), -0.1, z * (half.y - 0.1)), PI / 2.0, Vector3(0.9, floors * 0.71, 0.9))
	if roof:
		var top := 3.5 + (floors - 1) * 3.3
		for side in 4:
			var yaw := PI / 2.0 * side
			var reach: float = half.y if side % 2 == 0 else half.x
			var wide: float = (half.x if side % 2 == 0 else half.y) * 2.0 + 0.6
			_block("bronze", Vector3.BACK.rotated(Vector3.UP, yaw) * (reach + 0.1) + Vector3.UP * (top + 0.25), Vector3(wide, 0.5, 0.3).rotated(Vector3.UP, yaw).abs())


func _ves_house_a() -> void:
	_house(Vector2i(2, 2), 1, [["wallastra_straight_window", ""], ["wallastra_straight", "wallastra_straight_window"], ["wallastra_straight", "wallastra_straight_divided"], ["wallastra_straight_window", "wallastra_straight"]])
	_door(Vector3(2.0, 0.2, 3.9))
	_kit("fan_small", Vector3(-1.8, 3.9, -1.6))
	_kit("vent_wide", Vector3(1.9, 3.75, -1.8), 0.4)
	_tube("cobre", [Vector3(1.0, 3.5, 1.8), Vector3(1.0, 5.2, 1.8), Vector3(1.3, 5.5, 1.8)], [0.2, 0.2, 0.26])
	_tube("cobre", [Vector3(-4.2, 0.2, 1.0), Vector3(-4.2, 3.2, 1.0), Vector3(-3.6, 3.9, 0.6), Vector3(-1.8, 3.9, 0.2)], [0.13, 0.13, 0.13, 0.13])


func _ves_house_b() -> void:
	_house(Vector2i(2, 3), 2, [
		["", "wallastra_straight_window"], ["wallastra_straight", "wallwindow_straight", "wallastra_straight"], ["wallband_straight", "wallband_straight"], ["wallastra_straight_window", "wallastra_straight", "wallastra_straight_divided"],
		["wallwindow_straight", "wallwindow_straight"], ["wallastra_straight_window", "wallastra_straight", "wallastra_straight_window"], ["wallastra_straight", "wallastra_straight_window"], ["wallastra_straight", "wallastra_straight_window", "wallastra_straight"],
	])
	_door(Vector3(-2.0, 0.2, 5.9))
	_kit("fan_small", Vector3(1.6, 7.2, -2.8), 0, Vector3.ONE * 1.3)
	_lathe("cobre", [Vector2(1.1, 6.9), Vector2(1.1, 8.2), Vector2(0.7, 8.7), Vector2(0.0, 8.8)], 14, Vector3(-1.8, 0, -3.0))
	_ring("bronze", Vector3(-1.8, 7.5, -3.0), 1.14, 0.08)
	_dial(Vector3(0, 6.9, 6.35), 0.9, "luz")
	_block("chapa", Vector3(0, 6.9, 6.2), Vector3(2.4, 2.2, 0.2))


func _ves_house_c() -> void:
	_house(Vector2i(3, 2), 1, [["wallwindow_straight", "", "wallwindow_straight"], ["wallband_straight", "wallastra_straight_window"], ["wallastra_straight", "wallastra_straight_window", "wallastra_straight"], ["wallastra_straight_divided", "wallband_straight"]])
	_door(Vector3(0, 0.2, 3.9))
	# Claraboia de vidro sobre o meio.
	_lathe("vidro", [Vector2(3.0, 3.5), Vector2(2.7, 4.5), Vector2(1.8, 5.3), Vector2(0.0, 5.7)], 12)
	for i in 6:
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6.0)
		_tube("bronze", [way * 3.05 + Vector3.UP * 3.5, way * 2.76 + Vector3.UP * 4.55, way * 1.86 + Vector3.UP * 5.36, Vector3.UP * 5.8], [0.1, 0.09, 0.08, 0.06], 6)
	_kit("vent_wide", Vector3(4.4, 3.75, 0), PI / 2.0)


func _door(at: Vector3) -> void:
	_kit("door_frame_squaretall", at, 0.0, Vector3(0.82, 0.63, 1.0))
	_block("escuro", at + Vector3(0, 1.4, -0.15), Vector3(2.9, 2.9, 0.08))
	_block("luz", at + Vector3(0, 2.75, 0.02), Vector3(1.6, 0.1, 0.1))
	_kit("light_wide", at + Vector3(0.66, 3.25, 0.35), 0.0)
	_box(Vector3(4.0, 3.2, 0.6), at + Vector3.UP * 1.6)


func _ves_ruin_a() -> void:
	_house(Vector2i(2, 2), 1, [["wallband_straight_broken", ""], ["", "wallband_straight_broken"], ["wallastra_straight", "wallastra_straight_window"], ["wallastra_straight_broken", "wallastra_straight"]], false)
	_block("chapa", Vector3(1.4, 1.5, -0.6), Vector3(5.0, 0.25, 5.4), Vector3(0.3, 0.3, 0.42))
	_rubble(Vector3(1.6, 0.2, 2.0), Vector2(2.4, 2.2), 20, 0.9)
	_kit("cable_1", Vector3(-1.6, 0.3, 2.2))
	_box(Vector3(4.0, 1.6, 4.0), Vector3(1.6, 0.8, -0.8))


func _ves_ruin_b() -> void:
	_house(Vector2i(2, 3), 1, [["", "wallband_straight_broken"], ["wallband_straight_broken", "", "wallband_straight_broken"], ["wallband_straight_broken", ""], ["wallastra_straight", "wallastra_straight_broken", "wallastra_straight_window"]], false)
	for i in 4:
		_kit("column_metalsupport", Vector3(-2.4 + i * 0.3, 3.4 - i * 0.5, -3.6 + i * 2.4), PI / 2.0 + 0.2 * i)
	_rubble(Vector3(1.4, 0.2, -1.6), Vector2(2.6, 4.0), 26, 1.0)
	_kit("cable_3", Vector3(-1.4, 0.3, 1.6), 0.5)
	_box(Vector3(3.6, 1.4, 5.6), Vector3(1.6, 0.7, -1.8))


## Oficina da Brasa: telhado sobre colunas, fornalha ao fundo e guincho.
func _ves_forge() -> void:
	_block("pedra", Vector3(0, -0.9, 0), Vector3(9.0, 2.2, 7.4))
	for x: float in [-3.9, 3.9]:
		for z: float in [-3.0, 3.0]:
			_kit("column_hollow", Vector3(x, 0.1, z), 0.0, Vector3(0.7, 0.8, 0.7))
			_box(Vector3(0.9, 4.0, 0.9), Vector3(x, 2.0, z))
	_block("ferrugem", Vector3(0, 4.3, 0), Vector3(9.4, 0.3, 8.0), Vector3(0.08, 0, 0))
	for x: float in [-2.0, 2.0]:
		_panel("wallband_straight", Vector3(x, 0.2, -3.3), 0.0)
	_box(Vector3(8.4, 3.4, 0.8), Vector3(0, 1.7, -3.4))
	_lathe("cobre", [Vector2(1.5, 0.2), Vector2(1.6, 1.4), Vector2(1.2, 2.6), Vector2(0.55, 3.2), Vector2(0.5, 7.0), Vector2(0.7, 7.2), Vector2(0.7, 7.6)], 14, Vector3(-1.6, 0, -2.0))
	for y: float in [0.7, 1.7]:
		_ring("bronze", Vector3(-1.6, y, -2.0), 1.62, 0.09)
	_block("brasa", Vector3(-1.6, 1.0, -0.5), Vector3(1.3, 0.9, 0.2))
	_block("chapa", Vector3(-1.6, 1.6, -0.4), Vector3(1.8, 0.2, 0.5))
	_box(Vector3(3.2, 3.0, 3.2), Vector3(-1.6, 1.5, -2.0))
	_gear("bronze", 0.9, 12, 0.2, Transform3D(Basis(), Vector3(2.0, 2.4, -3.0)))
	_gear("cobre", 0.55, 9, 0.2, Transform3D(Basis(), Vector3(3.2, 3.0, -3.0)))
	_block("chapa", Vector3(0, 4.3, 3.95), Vector3(1.9, 1.9, 0.16))
	_dial(Vector3(0, 4.3, 4.08), 0.8, "luz")


## Abrigo de refugiados: lona sobre arcos do kit, com luz dentro.
func _ves_shelter() -> void:
	for i in 4:
		var z := -2.4 + i * 1.6
		_tube("bronze", [Vector3(-2.0, 0, z), Vector3(-1.9, 1.5, z), Vector3(-1.0, 2.5, z), Vector3(0, 2.75, z), Vector3(1.0, 2.5, z), Vector3(1.9, 1.5, z), Vector3(2.0, 0, z)], [0.07, 0.07, 0.07, 0.07, 0.07, 0.07, 0.07], 6)
	var arch := [Vector2(-2.0, 0.0), Vector2(-1.86, 1.5), Vector2(-0.98, 2.45), Vector2(0, 2.7), Vector2(0.98, 2.45), Vector2(1.86, 1.5), Vector2(2.0, 0.0)]
	for i in 3:
		for k in 6:
			if i == 1 and k == 4:
				continue
			var a: Vector2 = arch[k]
			var b: Vector2 = arch[k + 1]
			var z := -2.4 + i * 1.6
			var sag := -0.08
			for flip: bool in [false, true]:
				var corners := [Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(b.x, b.y + sag, z + 1.6), Vector3(a.x, a.y + sag, z + 1.6)]
				if flip:
					corners.reverse()
				MeshKit.quad(_on("lona"), corners[0], corners[1], corners[2], corners[3], Color.WHITE.darkened(0.12 * ((i + k) % 3)))
	_block("luz", Vector3(0, 2.3, 0.4), Vector3(0.3, 0.12, 0.3))
	_block("lona", Vector3(-1.0, 0.25, -0.9), Vector3(1.0, 0.3, 2.2))
	_block("lona", Vector3(1.0, 0.25, -1.1), Vector3(1.0, 0.3, 2.0))
	_box(Vector3(0.4, 2.4, 5.0), Vector3(-1.9, 1.2, 0))
	_box(Vector3(0.4, 2.4, 5.0), Vector3(1.9, 1.2, 0))
	_box(Vector3(4.0, 2.4, 0.4), Vector3(0, 1.2, -2.4))


func _ves_barricade() -> void:
	for i in 4:
		var x := -1.9 + i * 1.25
		_kit("shortwall_triangles_straight", Vector3(x, 0.1, 0.4), PI / 2.0 + _rng.randf_range(-0.3, 0.3), Vector3(1, 1.2, 0.4))
		_tube("ferrugem", [Vector3(x - 0.5, 0, -0.5), Vector3(x + 0.4, 1.7, 0.9)], [0.09, 0.07], 5)
		_tube("ferrugem", [Vector3(x + 0.5, 0, -0.5), Vector3(x - 0.4, 1.6, 0.8)], [0.09, 0.07], 5)
	_kit("crate4", Vector3(-1.5, 0.56, -0.6), 0.3)
	_kit("crate3", Vector3(1.2, 0.5, -0.7), -0.2)
	_kit("barrel_large", Vector3(0.1, 0, -0.8))
	_box(Vector3(5.2, 1.5, 1.8), Vector3(0, 0.75, 0))


## O obelisco da praça, partido: o tronco ainda de pé e a ponta caída ao lado.
func _ves_obelisk() -> void:
	_lathe("pedra", [Vector2(5.6, -0.6), Vector2(5.6, 0.25), Vector2(4.6, 0.25), Vector2(4.6, 0.6), Vector2(3.4, 0.6), Vector2(3.4, 1.0), Vector2(0.0, 1.0)], 8)
	_ring("bronze", Vector3(0, 0.62, 0), 4.0, 0.1)
	var corners := func(wide: float, y: float) -> Array: return [Vector3(-wide, y, wide), Vector3(wide, y, wide), Vector3(wide, y, -wide), Vector3(-wide, y, -wide)]
	var low: Array = corners.call(1.7, 1.0)
	var high: Array = corners.call(1.25, 9.4)
	high[1].y = 7.6
	high[2].y = 6.6
	for i in 4:
		var k := (i + 1) % 4
		MeshKit.quad(_on("pedra"), low[i], low[k], high[k], high[i])
	MeshKit.quad(_on("violeta"), high[0], high[1], high[2], high[3])
	for side in 4:
		var turn := Basis(Vector3.UP, PI / 2.0 * side)
		for k in 4:
			MeshKit.box(_on("violeta"), Transform3D(turn, turn * Vector3(0.35 * (1 if k % 2 == 0 else -1), 2.2 + k * 1.15, 1.62 - k * 0.06)), Vector3(0.7, 0.13, 0.08))
			MeshKit.box(_on("violeta"), Transform3D(turn, turn * Vector3(0, 2.75 + k * 1.15, 1.6 - k * 0.06)), Vector3(0.13, 0.9, 0.08))
	# A ponta caída.
	var fallen := Transform3D(Basis.from_euler(Vector3(0.1, 0.7, PI / 2.0 - 0.12)), Vector3(7.4, 0.9, 2.4))
	MeshKit.box(_on("pedra"), fallen, Vector3(2.2, 4.4, 2.2))
	MeshKit.crystal(_on("pedra"), fallen * Vector3(0, 2.1, 0), fallen.basis.y, 2.4, 1.5, Color.WHITE)
	MeshKit.box(_on("violeta"), fallen * Transform3D(Basis(), Vector3(0, 0.2, 1.12)), Vector3(0.16, 3.0, 0.08))
	_rubble(Vector3(3.4, 0.2, 1.8), Vector2(3.0, 2.6), 15, 1.0)
	_dial(Vector3(0, 6.0, 1.52), 0.9, "luz", Basis(Vector3.RIGHT, -0.05))
	_box(Vector3(3.8, 9.0, 3.8), Vector3(0, 4.5, 0))
	_box_at(Vector3(2.4, 6.0, 2.4), fallen)


func _ves_lamp() -> void:
	_lathe("chapa", [Vector2(0.42, 0.0), Vector2(0.42, 0.25), Vector2(0.2, 0.45), Vector2(0.11, 0.7), Vector2(0.09, 3.3), Vector2(0.0, 3.3)], 8)
	_tube("bronze", [Vector3(0, 3.2, 0), Vector3(0, 3.7, 0.2), Vector3(0, 3.75, 0.75)], [0.08, 0.07, 0.05], 6)
	_lathe("luz", [Vector2(0.0, -0.32), Vector2(0.2, -0.12), Vector2(0.15, 0.1), Vector2(0.0, 0.1)], 8, Vector3(0, 3.45, 0.75))
	_lathe("bronze", [Vector2(0.3, 0.08), Vector2(0.12, 0.28), Vector2(0.0, 0.3)], 8, Vector3(0, 3.45, 0.75))
	_box(Vector3(0.6, 3.0, 0.6), Vector3(0, 1.5, 0))


func _ves_generator() -> void:
	_kit("platform_round1", Vector3(0, 0.05, 0), 0.0, Vector3.ONE * 0.8)
	_kit("pipeholder", Vector3(0, 0.1, -1.2), 0.0, Vector3.ONE * 0.8)
	_lathe("chapa", [Vector2(1.1, 0.1), Vector2(1.1, 0.7), Vector2(0.8, 0.9), Vector2(0.8, 1.0)], 12)
	_lathe("violeta", [Vector2(0.55, 1.0), Vector2(0.62, 1.7), Vector2(0.55, 2.4)], 12)
	_lathe("chapa", [Vector2(0.8, 2.4), Vector2(1.0, 2.6), Vector2(0.7, 3.0), Vector2(0.0, 3.1)], 12)
	for i in 5:
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 5.0) * 0.8
		_tube("bronze", [way + Vector3.UP * 0.9, way * 1.15 + Vector3.UP * 1.7, way + Vector3.UP * 2.5], [0.07, 0.06, 0.07], 6)
	_kit("cable_3", Vector3(1.6, 0.1, 1.0), 1.2)
	_box(Vector3(2.4, 3.0, 2.4), Vector3(0, 1.5, 0))


# --- Fornalha Negra --------------------------------------------------------------------------


## Galpão sem telhado: pórticos de ferro, meia parede e uma ponte rolante parada.
func _fdy_hall() -> void:
	_block("pedra", Vector3(0, -0.9, 0), Vector3(17.0, 2.0, 21.0))
	for i in 5:
		var z := -9.0 + i * 4.5
		for side: float in [-1.0, 1.0]:
			_tube("chapa", [Vector3(side * 7.6, 0, z), Vector3(side * 7.6, 5.4, z), Vector3(side * 5.8, 8.0, z)] if i != 3 or side < 0.0 else [Vector3(side * 7.6, 0, z), Vector3(side * 7.4, 3.2, z), Vector3(side * 6.6, 4.4, z + 0.8)], [0.34, 0.3, 0.26], 6)
			_block("bronze", Vector3(side * 7.6, 0.5, z), Vector3(1.0, 1.0, 1.0))
			_box(Vector3(1.0, 5.0, 1.0), Vector3(side * 7.6, 2.5, z))
		if i != 3:
			_tube("chapa", [Vector3(-5.8, 8.0, z), Vector3(0, 9.2, z), Vector3(5.8, 8.0, z)], [0.26, 0.24, 0.26], 6)
	for i in 4:
		var z := -6.75 + i * 4.5
		if i != 2:
			_panel("wallband_straight", Vector3(-7.6, 0.1, z), -PI / 2.0)
			_box(Vector3(0.6, 3.0, 4.4), Vector3(-7.7, 1.5, z))
		if i == 0:
			_panel("wallband_straight_broken", Vector3(7.6, 0.1, z), PI / 2.0)
			_box(Vector3(0.6, 3.0, 4.4), Vector3(7.7, 1.5, z))
		_block("ferrugem", Vector3(-4.0, 8.9, z), Vector3(4.2, 0.14, 4.3), Vector3(0, 0, 0.2))
	for x: float in [-6.6, 6.6]:
		_tube("ferrugem", [Vector3(x, 5.8, -9.4), Vector3(x, 5.8, 9.4)], [0.2, 0.2], 6)
	_block("cobre", Vector3(0, 6.1, 2.2), Vector3(13.4, 0.7, 1.0))
	_tube("ferrugem", [Vector3(1.5, 5.8, 2.2), Vector3(1.5, 3.6, 2.2)], [0.07, 0.07], 5)
	_lathe("ferrugem", [Vector2(0.3, 1.9), Vector2(0.9, 2.1), Vector2(1.1, 3.4), Vector2(0.9, 3.4), Vector2(0.75, 2.4), Vector2(0.0, 2.3)], 12, Vector3(1.5, 0, 2.2))
	_lathe("brasa", [Vector2(0.9, 3.15), Vector2(0.0, 3.2)], 12, Vector3(1.5, 0, 2.2))
	_rubble(Vector3(5.4, 0.1, 5.4), Vector2(2.4, 2.6), 16, 0.9)


func _fdy_chimney() -> void:
	_lathe("tijolo", [Vector2(2.6, -1.0), Vector2(2.6, 1.2), Vector2(2.1, 1.6), Vector2(1.5, 13.0), Vector2(1.9, 13.4), Vector2(1.9, 14.4), Vector2(1.4, 14.4), Vector2(1.3, 12.0)], 14)
	for y: float in [3.4, 6.4, 9.4, 12.2]:
		_ring("bronze", Vector3(0, y, 0), 2.1 - (y - 1.6) * 0.053, 0.13)
	_lathe("brasa", [Vector2(1.35, 13.6), Vector2(0.0, 13.7)], 12)
	_block("chapa", Vector3(0, 0.9, 2.3), Vector3(1.9, 2.2, 1.0))
	_block("brasa", Vector3(0, 0.9, 2.78), Vector3(1.2, 1.1, 0.12))
	for i in 4:
		_block("chapa", Vector3(-0.45 + i * 0.3, 0.9, 2.84), Vector3(0.07, 1.2, 0.1))
	for i in 12:
		_block("chapa", Vector3(2.0 - i * 0.05, 1.8 + i * 0.95, 0), Vector3(0.4, 0.08, 0.7))
	_tube("cobre", [Vector3(-2.0, 0.3, 1.4), Vector3(-2.7, 1.8, 1.8), Vector3(-2.2, 4.0, 1.0), Vector3(-1.7, 5.0, 0.5)], [0.25, 0.25, 0.25, 0.25])
	_box(Vector3(5.0, 8.0, 5.0), Vector3(0, 3.6, 0))


func _fdy_crucible() -> void:
	for side: float in [-1.0, 1.0]:
		_tube("chapa", [Vector3(side * 3.0, 0, 1.2), Vector3(side * 2.5, 3.0, 0), Vector3(side * 3.0, 0, -1.2)], [0.28, 0.32, 0.28], 6)
		_gear("bronze", 0.8, 11, 0.3, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(side * 2.7, 3.0, 0)))
	_lathe("ferrugem", [Vector2(0.0, 0.7), Vector2(1.2, 0.9), Vector2(1.9, 2.0), Vector2(2.1, 3.6), Vector2(2.35, 3.8), Vector2(2.35, 4.1), Vector2(1.95, 4.1), Vector2(1.8, 3.4)], 16)
	_lathe("brasa", [Vector2(1.9, 3.75), Vector2(0.0, 3.85)], 14)
	_ring("bronze", Vector3(0, 2.4, 0), 2.03, 0.1)
	_tube("brasa", [Vector3(0, 3.95, 2.2), Vector3(0, 3.4, 2.7), Vector3(0, 1.4, 2.8), Vector3(0, 0.1, 2.85)], [0.24, 0.2, 0.15, 0.22], 7)
	_lathe("brasa", [Vector2(1.7, 0.05), Vector2(1.3, 0.12), Vector2(0.0, 0.14)], 11, Vector3(0, 0, 3.4))
	_box(Vector3(5.8, 4.2, 4.0), Vector3(0, 2.0, 0.2))


func _fdy_crane() -> void:
	_block("pedra", Vector3(0, -0.4, 0), Vector3(3.6, 1.6, 3.6))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_tube("ferrugem", [Vector3(x * 1.2, 0.4, z * 1.2), Vector3(x * 0.7, 9.4, z * 0.7)], [0.16, 0.13], 5)
	for k in 6:
		var y := 1.0 + k * 1.5
		var wide := 1.18 - k * 0.075
		for side in 4:
			var turn := Basis(Vector3.UP, PI / 2.0 * side)
			_tube("ferrugem", [turn * Vector3(-wide, y, wide), turn * Vector3(wide - 0.07, y + 1.5, wide - 0.07)], [0.07, 0.07], 4)
	_block("chapa", Vector3(0, 9.8, 0), Vector3(2.4, 0.8, 2.4))
	_tube("ferrugem", [Vector3(-4.0, 10.6, 0), Vector3(0, 10.9, 0), Vector3(8.4, 10.2, 0)], [0.26, 0.36, 0.2], 6)
	_block("chapa", Vector3(-3.6, 9.9, 0), Vector3(1.6, 1.5, 1.6))
	_tube("bronze", [Vector3(7.6, 10.2, 0), Vector3(7.6, 5.0, 0)], [0.05, 0.05], 4)
	_block("bronze", Vector3(7.6, 4.6, 0), Vector3(0.8, 0.8, 0.8))
	_gear("bronze", 1.2, 14, 0.24, Transform3D(Basis(), Vector3(0, 10.9, 1.0)))
	_box(Vector3(3.2, 6.0, 3.2), Vector3(0, 3.0, 0))


## Boca da Fornalha: uma cara de ferro com grade acesa, encostada na montanha.
func _fdy_furnace() -> void:
	_block("chapa", Vector3(0, 5.0, -2.0), Vector3(20.0, 12.0, 5.0))
	_block("pedra", Vector3(0, -0.6, -0.4), Vector3(22.0, 2.6, 7.0))
	_ring("bronze", Vector3(0, 4.6, 0.7), 5.0, 0.55, Basis(), 0.0, PI)
	_block("brasa", Vector3(0, 3.2, 0.55), Vector3(9.0, 5.0, 0.2))
	_block("brasa", Vector3(0, 6.6, 0.55), Vector3(6.4, 2.0, 0.2))
	for i in 9:
		_tube("chapa", [Vector3(-4.4 + i * 1.1, 0.4, 0.95), Vector3(-4.4 + i * 1.1, 4.6 + 4.6 * sqrt(1.0 - pow((-4.4 + i * 1.1) / 5.0, 2.0)), 0.95)], [0.17, 0.17], 6)
	for side: float in [-1.0, 1.0]:
		_tube("chapa", [Vector3(side * 5.2, 0.4, 0.8), Vector3(side * 5.2, 4.8, 0.8)], [0.6, 0.6], 8)
		_lathe("tijolo", [Vector2(1.9, 0.0), Vector2(1.7, 12.0), Vector2(2.1, 12.5), Vector2(2.1, 13.4), Vector2(1.5, 13.4), Vector2(1.4, 12.0)], 12, Vector3(side * 8.2, 0, 0.4))
		_lathe("brasa", [Vector2(1.45, 12.8), Vector2(0.0, 12.9)], 10, Vector3(side * 8.2, 0, 0.4))
		_gear("bronze", 1.7, 16, 0.4, Transform3D(Basis(), Vector3(side * 5.4, 9.2, 0.8)))
	_dial(Vector3(0, 11.4, 0.8), 1.9, "brasa")
	_box(Vector3(22.0, 10.0, 6.0), Vector3(0, 5.0, -1.4))


## Calha de metal derretido, 8 m, para fazer fila.
func _fdy_channel() -> void:
	for side: float in [-1.0, 1.0]:
		_block("pedra", Vector3(0, 0.2, side * 1.0), Vector3(8.0, 0.8, 0.5), Vector3.ZERO, 0.2)
		for i in 3:
			_block("ferrugem", Vector3(-3.0 + i * 3.0, 0.3, side * 1.05), Vector3(0.5, 0.9, 0.65))
	_block("brasa", Vector3(0, 0.25, 0), Vector3(8.0, 0.2, 1.5))
	_box(Vector3(8.0, 1.2, 2.5), Vector3(0, 0.5, 0))


func _fdy_gears() -> void:
	_gear("ferrugem", 2.6, 18, 0.55, Transform3D(Basis.from_euler(Vector3(-0.5, 0.2, 0)), Vector3(0, 1.4, 0)))
	_gear("bronze", 1.5, 12, 0.4, Transform3D(Basis.from_euler(Vector3(-1.45, 0, 0)), Vector3(2.4, 0.3, 1.6)))
	_gear("cobre", 1.1, 10, 0.35, Transform3D(Basis.from_euler(Vector3(-0.2, 0.9, 0)), Vector3(-2.4, 0.7, 0.9)))
	_rubble(Vector3(0, 0, 1.4), Vector2(3.0, 1.0), 8, 0.6)
	_box(Vector3(5.0, 3.0, 2.2), Vector3(0, 1.5, 0.2))


# --- Jardim de Vidro -------------------------------------------------------------------------


## Estufa redonda, com um lado estilhaçado por onde se entra.
func _gdn_dome() -> void:
	const RADIUS := 7.5
	const RIBS := 14
	_ring("pedra", Vector3(0, 0.1, 0), RADIUS, 0.5)
	var at := func(rib: float, row: float) -> Vector3:
		var lift := PI / 2.0 * row / 6.0
		return Vector3(cos(TAU * rib / RIBS) * cos(lift) * RADIUS, 0.4 + sin(lift) * RADIUS * 0.86, sin(TAU * rib / RIBS) * cos(lift) * RADIUS)
	for rib in RIBS:
		var points := PackedVector3Array()
		var radii := PackedFloat32Array()
		var is_open := rib in [2, 3, 4]
		for row in (3 if is_open and rib == 3 else 7):
			points.append(at.call(rib, row))
			radii.append(0.13 - 0.01 * row)
		_tube("bronze", points, radii, 6)
		for row in 6:
			if _rng.randf() < (0.95 if rib in [2, 3] and row < 4 else 0.16):
				continue
			var a: Vector3 = at.call(rib, row)
			var b: Vector3 = at.call(rib + 1, row)
			var c: Vector3 = at.call(rib + 1, row + 1)
			var d: Vector3 = at.call(rib, row + 1)
			MeshKit.quad(_on("vidro"), a, b, c, d)
		if rib not in [2, 3]:
			_box_at(Vector3(0.6, 3.0, 3.4), Transform3D(Basis(Vector3.UP, -TAU * (rib + 0.5) / RIBS), at.call(rib + 0.5, 0.0) + Vector3.UP * 1.2))
	for row: int in [2, 4]:
		var y: float = at.call(0, row).y
		_ring("bronze", Vector3(0, y, 0), cos(PI / 2.0 * row / 6.0) * RADIUS, 0.08, FLAT, PI * 0.62, PI * 2.2)
	_lathe("bronze", [Vector2(1.0, 6.7), Vector2(0.5, 7.2), Vector2(0.0, 7.9)], 10)
	for i in 9:
		var spot := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 9.0 + 0.3) * _rng.randf_range(2.2, 5.6)
		_crystal_plant(spot, _rng.randf_range(0.7, 1.3))


func _crystal_plant(at: Vector3, size: float) -> void:
	for i in 6:
		var way := Vector3(cos(i * 2.4) * 0.6, 1.0, sin(i * 2.4) * 0.6).normalized()
		MeshKit.crystal(_on("seiva" if i % 3 == 0 else "vidro"), at, way, size * (1.5 - 0.12 * i), 0.13 * size, Color.WHITE)


func _glass_tree(tall: float, spread: float, crowns: int) -> void:
	_tube("escuro", [Vector3(0, -0.4, 0), Vector3(0.1, tall * 0.35, 0), Vector3(-0.1, tall * 0.7, 0.1), Vector3(0, tall, 0)], [0.55, 0.32, 0.24, 0.1], 7)
	for i in 5:
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 5.0)
		_tube("escuro", [way * 0.3 + Vector3.UP * 0.3, way * 0.9 + Vector3.UP * 0.05, way * 1.5 - Vector3.UP * 0.2], [0.24, 0.14, 0.03], 5)
	_tube("seiva", [Vector3(0.34, 0.5, 0.2), Vector3(0.36, tall * 0.35, 0.16), Vector3(0.1, tall * 0.7, 0.3)], [0.03, 0.05, 0.02], 5)
	for i in crowns:
		var angle := i * 2.4
		var y := tall * (0.6 + 0.42 * i / crowns)
		var out := Vector3(cos(angle), 0, sin(angle)) * spread * (1.0 - 0.55 * i / crowns)
		var tip := out + Vector3.UP * (y + 0.5)
		_tube("escuro", [Vector3.UP * (y - 0.6), out * 0.6 + Vector3.UP * y, tip], [0.13, 0.08, 0.03], 5)
		for k in 7:
			var leaf := Vector3(cos(k * 0.9 + i), _rng.randf_range(-0.1, 0.8), sin(k * 0.9 + i)).normalized()
			MeshKit.crystal(_on("vidro"), tip, leaf, _rng.randf_range(0.8, 1.5), 0.2, Color.WHITE)
		MeshKit.crystal(_on("seiva"), tip, Vector3.UP, 0.7, 0.13, Color.WHITE)
	_box(Vector3(0.9, 3.0, 0.9), Vector3(0, 1.5, 0))


func _gdn_tree_a() -> void:
	_glass_tree(5.6, 2.4, 9)


func _gdn_tree_b() -> void:
	_glass_tree(4.0, 1.9, 6)


## Tubo de cultivo do kit, com uma planta acesa boiando dentro.
func _gdn_tube() -> void:
	_lathe("chapa", [Vector2(1.0, 0.0), Vector2(1.0, 0.5), Vector2(0.8, 0.7), Vector2(0.72, 0.9)], 14)
	_lathe("vidro", [Vector2(0.72, 0.9), Vector2(0.78, 1.8), Vector2(0.72, 2.9)], 14)
	_lathe("chapa", [Vector2(0.72, 2.9), Vector2(0.95, 3.1), Vector2(0.9, 3.5), Vector2(0.4, 3.8), Vector2(0.0, 3.8)], 14)
	_ring("bronze", Vector3(0, 0.92, 0), 0.78, 0.06)
	_ring("bronze", Vector3(0, 2.88, 0), 0.78, 0.06)
	for i in 6:
		MeshKit.crystal(_on("seiva"), Vector3(0, 1.3, 0), Vector3(cos(i * 1.05) * 0.4, 1.0, sin(i * 1.05) * 0.4).normalized(), 1.0, 0.07, Color.WHITE)
	_tube("cobre", [Vector3(0, 3.7, 0), Vector3(0, 4.2, -0.3), Vector3(0, 4.1, -1.2), Vector3(0, 0.1, -1.4)], [0.12, 0.12, 0.12, 0.12])
	_box(Vector3(1.8, 3.0, 1.8), Vector3(0, 1.5, 0))


func _gdn_arch() -> void:
	for z: float in [-0.7, 0.7]:
		_tube("bronze", [Vector3(-3.4, -0.2, z), Vector3(-3.3, 2.6, z), Vector3(-2.0, 4.6, z), Vector3(0, 5.3, z), Vector3(2.0, 4.6, z), Vector3(3.3, 2.6, z), Vector3(3.4, -0.2, z)], [0.16, 0.14, 0.13, 0.13, 0.13, 0.14, 0.16], 6)
	for i in 17:
		var angle := PI * i / 16.0
		var spot := Vector3(-cos(angle) * 3.3, 0.6 + sin(angle) * 4.6, 0)
		_tube("bronze", [spot + Vector3(0, 0, -0.7), spot + Vector3(0, 0, 0.7)], [0.05, 0.05], 4)
		if i % 2 == 0:
			for k in 4:
				MeshKit.crystal(_on("vidro" if k > 0 else "seiva"), spot + Vector3(0, 0, _rng.randf_range(-0.6, 0.6)), Vector3(cos(k * 1.8), _rng.randf_range(-0.6, 0.8), sin(k * 1.8)).normalized(), _rng.randf_range(0.5, 1.0), 0.09, Color.WHITE)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.7, 4.0, 1.8), Vector3(side * 3.4, 2.0, 0))


func _gdn_flower() -> void:
	_tube("escuro", [Vector3(0, -0.2, 0), Vector3(0.3, 1.0, 0), Vector3(0.1, 2.1, 0.2)], [0.13, 0.09, 0.07], 6)
	for i in 8:
		var angle := TAU * i / 8.0
		var way := Vector3(cos(angle), 0.75, sin(angle)).normalized()
		MeshKit.crystal(_on("vidro"), Vector3(0.1, 2.1, 0.2), way, 1.5, 0.24, Color.WHITE)
		if i % 2 == 0:
			MeshKit.crystal(_on("seiva"), Vector3(0.1, 2.15, 0.2), Vector3(way.x * 0.4, 1.0, way.z * 0.4).normalized(), 0.9, 0.08, Color.WHITE)
	for i in 4:
		var angle := TAU * i / 4.0 + 0.4
		MeshKit.crystal(_on("vidro"), Vector3(0, 0.1, 0), Vector3(cos(angle), 0.5, sin(angle)).normalized(), 1.2, 0.18, Color.WHITE)
	_box(Vector3(0.6, 2.0, 0.6), Vector3(0, 1.0, 0))


## Estufa-Mãe: um arco de costelas de bronze e vidro atrás da arena, com o coração aceso no meio.
func _gdn_mother() -> void:
	for i in 9:
		var side := (i - 4) / 4.0
		var x := side * 12.0
		var tall := 13.0 - absf(side) * 5.0
		_tube("bronze", [Vector3(x, -0.4, 0.6), Vector3(x * 0.98, tall * 0.5, 0.2), Vector3(x * 0.8, tall * 0.85, -1.6), Vector3(x * 0.4, tall, -4.6)], [0.3, 0.26, 0.2, 0.12], 7)
		if i < 8:
			var next := (i - 3) / 4.0
			var low := 13.0 - absf(next) * 5.0
			for row in 5:
				if _rng.randf() < 0.25:
					continue
				var a := row / 5.0
				var b := (row + 1) / 5.0
				MeshKit.quad(_on("vidro"), Vector3(x, tall * a, 0.4 - a), Vector3(next * 12.0, low * a, 0.4 - a), Vector3(next * 12.0 * 0.96, low * b * 0.95, 0.4 - b * 1.6), Vector3(x * 0.96, tall * b * 0.95, 0.4 - b * 1.6))
	_lathe("escuro", [Vector2(1.2, 0.0), Vector2(0.8, 2.6), Vector2(1.6, 4.2), Vector2(1.9, 5.6), Vector2(1.2, 7.2), Vector2(0.3, 8.0)], 9, Vector3(0, 0, -2.4))
	_lathe("seiva", [Vector2(0.0, 3.9), Vector2(1.45, 5.2), Vector2(0.0, 7.0)], 10, Vector3(0, 0, -1.5))
	_dial(Vector3(0, 10.2, 0.5), 1.7, "seiva")
	_box(Vector3(25.0, 9.0, 3.0), Vector3(0, 4.0, -0.6))


# --- Arquivo das Horas -----------------------------------------------------------------------


## Estante de 9 m de altura, cheia dos dois lados: livros, rolos e horas guardadas em vidro.
func _shelf(tall: int, wide: float, filled: float) -> void:
	_block("pedra", Vector3(0, 0.0, 0), Vector3(wide + 0.8, 0.9, 2.2))
	for x: float in [-wide / 2.0, wide / 2.0]:
		_block("chapa", Vector3(x, tall * 0.75 + 0.4, 0), Vector3(0.35, tall * 1.5 + 0.3, 1.7))
		_lathe("bronze", [Vector2(0.3, 0.0), Vector2(0.2, 0.3), Vector2(0.0, 0.7)], 8, Vector3(x, tall * 1.5 + 0.6, 0))
	for row in tall + 1:
		_block("chapa", Vector3(0, 0.45 + row * 1.5, 0), Vector3(wide, 0.14, 1.6))
		if row == tall:
			break
		_block("bronze", Vector3(0, 0.52 + row * 1.5, 0.82), Vector3(wide, 0.06, 0.06))
		for face: float in [-1.0, 1.0]:
			var x := -wide / 2.0 + 0.4
			while x < wide / 2.0 - 0.4:
				var thick := _rng.randf_range(0.14, 0.34)
				var high := _rng.randf_range(0.75, 1.2)
				if _rng.randf() < filled:
					var look := "livro" if _rng.randf() < 0.86 else "hora"
					_block(look, Vector3(x + thick / 2.0, 0.52 + row * 1.5 + high / 2.0, face * 0.42), Vector3(thick * 0.92, high, 0.62), Vector3(0, 0, _rng.randf_range(-0.05, 0.05)), 0.5)
				else:
					x += 0.3
				x += thick


func _arq_shelf() -> void:
	_shelf(6, 6.0, 0.84)
	_box(Vector3(6.6, 9.0, 2.2), Vector3(0, 4.5, 0))


func _arq_shelf_fallen() -> void:
	_shelf(4, 5.0, 0.5)
	# Tombada sobre os próprios livros.
	var lean := Transform3D(Basis(Vector3.RIGHT, 1.12), Vector3(0, 0.6, -2.4))
	for material: Material in _tools.keys():
		var old: SurfaceTool = _tools[material]
		var moved := MeshKit.begin()
		moved.append_from(old.commit(), 0, lean)
		_tools[material] = moved
	_book_heap(Vector3(0, 0, 2.6), 3.0, 34)
	_rubble(Vector3(0, 0, -1.6), Vector2(3.0, 1.0), 8, 0.7)
	_box(Vector3(5.8, 2.6, 6.0), Vector3(0, 1.3, 0.6))


func _book_heap(at: Vector3, spread: float, amount: int) -> void:
	for i in amount:
		var out := Vector2.from_angle(_rng.randf() * TAU) * spread * sqrt(_rng.randf())
		var lift := maxf(0.08, 0.9 * (1.0 - out.length() / spread)) * _rng.randf()
		_block("livro" if i % 9 != 0 else "hora", at + Vector3(out.x, 0.1 + lift, out.y), Vector3(0.55, 0.16, 0.75) * _rng.randf_range(0.7, 1.2), Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf() * TAU, _rng.randf_range(-0.4, 0.4)), 0.5)


func _arq_arch() -> void:
	for side: float in [-1.0, 1.0]:
		_lathe("pedra", [Vector2(1.2, -0.4), Vector2(1.2, 0.8), Vector2(0.85, 1.2), Vector2(0.75, 6.0), Vector2(1.05, 6.5), Vector2(1.05, 7.0), Vector2(0.0, 7.0)], 10, Vector3(side * 4.4, 0, 0))
		_ring("bronze", Vector3(side * 4.4, 1.2, 0), 0.9, 0.1)
		_tube("pedra", [Vector3(side * 4.4, 6.6, 0), Vector3(side * 3.4, 9.0, 0), Vector3(side * 0.6, 11.0, 0)], [0.7, 0.55, 0.45], 7)
		_box(Vector3(2.0, 6.0, 2.0), Vector3(side * 4.4, 3.0, 0))
	_dial(Vector3(0, 9.2, 0.3), 1.6, "hora")
	_gear("bronze", 1.9, 18, 0.25, Transform3D(Basis(), Vector3(0, 9.2, 0)))
	_lathe("hora", [Vector2(0.0, 11.0), Vector2(0.4, 11.6), Vector2(0.0, 12.6)], 8)


## Coluna de ampulheta: a areia parou no meio da queda.
func _arq_hourglass() -> void:
	_lathe("pedra", [Vector2(1.3, -0.3), Vector2(1.3, 0.5), Vector2(1.0, 0.7), Vector2(0.0, 0.7)], 10)
	_lathe("vidro", [Vector2(0.95, 0.75), Vector2(1.0, 1.5), Vector2(0.55, 2.4), Vector2(0.14, 2.9), Vector2(0.55, 3.4), Vector2(1.0, 4.3), Vector2(0.95, 5.0)], 14)
	_lathe("hora", [Vector2(0.85, 0.76), Vector2(0.5, 1.2), Vector2(0.0, 1.5)], 12)
	_lathe("hora", [Vector2(0.0, 2.95), Vector2(0.5, 3.45), Vector2(0.85, 4.1), Vector2(0.0, 4.2)], 12)
	_tube("hora", [Vector3(0, 1.4, 0), Vector3(0, 3.0, 0)], [0.04, 0.05], 5)
	_lathe("pedra", [Vector2(1.0, 5.0), Vector2(1.3, 5.2), Vector2(1.3, 5.7), Vector2(0.7, 6.1), Vector2(0.0, 6.2)], 10)
	for i in 4:
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 4.0 + PI / 4.0) * 1.12
		_tube("bronze", [way + Vector3.UP * 0.6, way + Vector3.UP * 5.2], [0.09, 0.09], 6)
	_box(Vector3(2.4, 5.0, 2.4), Vector3(0, 2.5, 0))


## Mostrador gigante caído, meio enterrado.
func _arq_clock() -> void:
	var lean := Basis(Vector3.RIGHT, -0.75)
	_dial(Vector3(0, 1.7, 0), 3.4, "hora", lean)
	_ring("bronze", Vector3(0, 1.7, 0) - lean.z * 0.3, 3.5, 0.3, lean)
	for i in 12:
		if i in [4, 7]:
			continue
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		var at := Vector3(0, 1.7, 0) - lean.z * 0.15
		MeshKit.triangle(_on("chapa"), at, at + lean * Vector3(cos(b), sin(b), 0) * 3.3, at + lean * Vector3(cos(a), sin(a), 0) * 3.3)
	_gear("cobre", 1.0, 12, 0.3, Transform3D(Basis.from_euler(Vector3(-1.3, 0, 0)), Vector3(3.6, 0.4, 1.8)))
	_rubble(Vector3(0, 0, -0.8), Vector2(3.4, 1.2), 14, 0.8)
	_box(Vector3(6.6, 3.0, 4.0), Vector3(0, 1.3, -0.2))


func _arq_books() -> void:
	_book_heap(Vector3.ZERO, 1.5, 22)


# --- Cratera do Meio-Dia ---------------------------------------------------------------------


## Costela de relógio gigante, curvada para o centro da cratera (+Z).
func _mer_rib() -> void:
	_lathe("pedra", [Vector2(2.0, -0.8), Vector2(1.9, 0.8), Vector2(1.3, 1.4), Vector2(0.0, 1.5)], 9)
	_tube("chapa", [Vector3(0, 0.6, 0), Vector3(0, 5.0, -0.9), Vector3(0, 9.6, -0.2), Vector3(0, 13.0, 2.6), Vector3(0, 14.6, 6.0)], [0.95, 0.85, 0.7, 0.5, 0.12], 8)
	for i in 5:
		var t := i / 4.0
		var spot := Vector3(0, 2.6 + t * 8.6, -0.55 - sin(t * PI) * 0.5 + t * t * 1.4)
		_ring("bronze", spot, 0.98 - t * 0.35, 0.12, Basis(Vector3.RIGHT, 0.12 - t * 0.6) * FLAT)
		MeshKit.crystal(_on("violeta"), spot + Vector3(0, 0, 0.8 - t * 0.3), Vector3(0, 0.6, 1).normalized(), 0.8, 0.13, Color.WHITE)
	_gear("bronze", 1.3, 14, 0.3, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0.95, 4.6, -0.9)))
	_box(Vector3(2.6, 6.0, 2.6), Vector3(0, 3.0, -0.3))


func _mer_shard() -> void:
	for i in 5:
		var way := Vector3(cos(i * 2.4) * 0.45, 1.0, sin(i * 2.4) * 0.45).normalized()
		MeshKit.crystal(_on("violeta" if i % 2 == 1 else "chapa"), Vector3(cos(i * 2.4), -0.2, sin(i * 2.4)) * 0.5, way, _rng.randf_range(1.6, 3.6), 0.34, Color.WHITE)
	_rubble(Vector3.ZERO, Vector2(1.3, 1.3), 5, 0.5)
	_box(Vector3(1.6, 2.4, 1.6), Vector3(0, 1.2, 0))
