class_name ItemShape
extends RefCounted
## Modelos de joias, materiais da forja, ouro e poção, montados por código. Servem aos ícones e aos itens caídos no chão.
## Cada um cabe em mais ou menos um metro, de frente para +Z.

const GOLD := Color("#d9a441")
const COPPER := Color("#c0703c")
const SILVER := Color("#b9c6da")
const IRON := Color("#5a5560")

var _root := Node3D.new()
## Cor do metal -> malha em construção; as gemas ficam em _gems.
var _metals: Dictionary[Color, SurfaceTool] = {}
var _gems: Dictionary[Color, SurfaceTool] = {}
var _mattes: Dictionary[Color, SurfaceTool] = {}


## Nulo se o item não tiver modelo aqui.
static func build(id: String) -> Node3D:
	var shape := ItemShape.new()
	if not shape.has_method("_" + id):
		shape._root.free()
		return null
	shape.call("_" + id)
	return shape._finish()


func _finish() -> Node3D:
	for color in _metals:
		MeshKit.instance(_root, _metals[color], Surface.polished(color))
	for color in _mattes:
		MeshKit.instance(_root, _mattes[color], MeshKit.matte(color))
	for color in _gems:
		MeshKit.instance(_root, _gems[color], MeshKit.matte(color, 0.75))
	return _root


func _metal(color: Color) -> SurfaceTool:
	return _tool(_metals, color)


func _gem(color: Color) -> SurfaceTool:
	return _tool(_gems, color)


func _matte(color: Color) -> SurfaceTool:
	return _tool(_mattes, color)


func _tool(tools: Dictionary[Color, SurfaceTool], color: Color) -> SurfaceTool:
	if not tools.has(color):
		tools[color] = MeshKit.begin()
	return tools[color]


# --- Anéis -----------------------------------------------------------------------------------


## Aro visto um pouco de cima, com o topo em (0, 0,3, 0).
func _band(color: Color, thickness: float) -> void:
	MeshKit.hoop(_metal(color), Vector3.ZERO, 0.32, thickness, 0.0, TAU, Basis(Vector3.UP, 0.5), 10)


func _acc_copper_ring() -> void:
	_band(COPPER, 0.055)
	var plate := Transform3D(Basis(Vector3.UP, 0.5), Vector3(0, 0.36, 0))
	_metal(GOLD).append_from(Steampunk.gear_mesh(0.17, 9, 0.09), 0, plate)
	MeshKit.lathe(_metal(COPPER), [Vector2(0.0, 0.05), Vector2(0.06, 0.0), Vector2(0.0, -0.05)], 8, Color.WHITE, Vector3(0, 0.36, 0.03))


## Aro largo e chato, com sinais gravados por fora.
func _acc_rune_ring() -> void:
	var tilt := Transform3D(Basis(Vector3.BACK, 0.35) * Basis(Vector3.RIGHT, 0.3), Vector3.ZERO)
	var band := MeshKit.begin()
	MeshKit.lathe(band, [Vector2(0.29, 0.13), Vector2(0.29, -0.13), Vector2(0.35, -0.15), Vector2(0.37, -0.12), Vector2(0.355, -0.1), Vector2(0.355, 0.1), Vector2(0.37, 0.12), Vector2(0.35, 0.15), Vector2(0.29, 0.13)], 26)
	_metal(SILVER).append_from(band.commit(), 0, tilt)
	for i in 10:
		var turn := Basis(Vector3.UP, TAU * i / 10.0)
		for stroke: Array in ([[0.0, 0.0, 0.13, 0.0], [0.03, 0.03, 0.08, 0.8]] if i % 2 == 0 else [[-0.025, 0.0, 0.12, 0.35], [0.025, 0.0, 0.12, -0.35], [0.0, -0.01, 0.06, PI / 2.0]]):
			var place := Transform3D(turn * Basis(Vector3.BACK, stroke[3]), turn * Vector3(stroke[0], stroke[1], 0.357))
			MeshKit.box(_gem(Color("#5fc0ff")), tilt * place, Vector3(0.022, stroke[2], 0.016))


func _acc_glacier_ring() -> void:
	_band(SILVER, 0.045)
	var ice := _gem(Color("#8fe0ff"))
	MeshKit.lathe(_metal(SILVER), [Vector2(0.05, -0.07), Vector2(0.13, 0.0), Vector2(0.1, 0.04)], 10, Color.WHITE, Vector3(0, 0.36, 0))
	MeshKit.crystal(ice, Vector3(0, 0.35, 0), Vector3.UP, 0.42, 0.085, Color.WHITE)
	for i in 6:
		var angle := TAU * i / 6.0
		MeshKit.crystal(ice, Vector3(cos(angle) * 0.05, 0.35, sin(angle) * 0.05), Vector3(cos(angle) * 0.75, 1, sin(angle) * 0.75).normalized(), 0.26 if i % 2 == 0 else 0.19, 0.045, Color(0.88, 0.96, 1.0))


## Coroa de ferro em miniatura, com uma brasa no meio.
func _acc_ember_ring() -> void:
	_band(IRON, 0.055)
	for i in 6:
		var angle := TAU * i / 6.0
		var out := Vector3(cos(angle), 0, sin(angle))
		MeshKit.tube(_metal(IRON), [Vector3(0, 0.33, 0) + out * 0.09, Vector3(0, 0.45, 0) + out * 0.17, Vector3(0, 0.6, 0) + out * 0.13], [0.035, 0.03, 0.002], 6)
	MeshKit.hoop(_metal(GOLD), Vector3(0, 0.4, 0), 0.145, 0.022, 0.0, TAU, Basis(Vector3.RIGHT, PI / 2.0))
	MeshKit.lathe(_gem(Color("#ff6a2a")), [Vector2(0.0, -0.11), Vector2(0.105, 0.0), Vector2(0.06, 0.07), Vector2(0.0, 0.1)], 8, Color.WHITE, Vector3(0, 0.46, 0))


## Sinete de prata com uma coroa partida e um broto no lugar da ponta que falta.
func _acc_prince_ring() -> void:
	_band(SILVER, 0.06)
	MeshKit.lathe(_metal(GOLD), [Vector2(0.0, -0.08), Vector2(0.16, -0.05), Vector2(0.19, 0.04), Vector2(0.0, 0.05)], 14, Color.WHITE, Vector3(0, 0.38, 0))
	for i in 6:
		var angle := TAU * i / 6.0 + 0.3
		var root := Vector3(cos(angle) * 0.14, 0.42, sin(angle) * 0.14)
		if i == 1:
			for side: float in [-1.0, 1.0]:
				MeshKit.crystal(_gem(Color("#7dff9a")), root, Vector3(side * 0.6, 1.0, 0.2).normalized(), 0.22, 0.04, Color.WHITE)
		else:
			MeshKit.tube(_metal(GOLD), [root, root + Vector3(cos(angle) * 0.03, 0.2, sin(angle) * 0.03)], [0.035, 0.004], 6)
	MeshKit.crystal(_gem(Color("#5ff0e0")), Vector3(0, 0.4, 0), Vector3.UP, 0.24, 0.07, Color.WHITE)


## Aro em que o mostrador está ao contrário: os ponteiros apontam para fora.
func _acc_wrong_hour_ring() -> void:
	_band(IRON, 0.055)
	var face := Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 0.42, 0.03))
	var dial := MeshKit.begin()
	MeshKit.hoop(dial, Vector3.ZERO, 0.19, 0.028)
	_metal(GOLD).append_from(dial.commit(), 0, face)
	MeshKit.lathe(_matte(Color("#241c3e")), [Vector2(0.0, -0.17), Vector2(0.17, 0.0), Vector2(0.0, 0.17)], 4, Color.WHITE, face.origin - Vector3(0, 0, 0.12))
	for i in 12:
		var way := Vector3(cos(TAU * i / 12.0), sin(TAU * i / 12.0), 0)
		MeshKit.tube(_gem(Color("#d58aff")), [face * (way * 0.12), face * (way * 0.155)], [0.013, 0.013], 4)
	for hand: Array in [[2.2, 0.3], [-0.6, 0.24]]:
		MeshKit.tube(_gem(Color("#ff9ae8")), [face * Vector3(0, 0, 0.03), face * (Vector3(cos(hand[0]), sin(hand[0]), 0.12) * float(hand[1]))], [0.022, 0.002], 5)


## Meridiano: globo de vidro entre dois arcos.
func _acc_meridian_ring() -> void:
	_band(GOLD, 0.06)
	var globe := Vector3(0, 0.47, 0)
	MeshKit.lathe(_gem(Color("#ffd98a")), [Vector2(0.0, -0.13), Vector2(0.092, -0.092), Vector2(0.13, 0.0), Vector2(0.092, 0.092), Vector2(0.0, 0.13)], 12, Color.WHITE, globe)
	for turn: float in [0.2, 1.2, 2.2]:
		MeshKit.hoop(_metal(SILVER), globe, 0.165, 0.014, 0.0, TAU, Basis(Vector3.UP, turn), 6)
	MeshKit.hoop(_metal(GOLD), globe, 0.18, 0.02, 0.0, TAU, Basis(Vector3.RIGHT, PI / 2.0 - 0.3))
	MeshKit.crystal(_gem(Color("#fff0c0")), globe + Vector3(0, 0.16, 0), Vector3.UP, 0.14, 0.03, Color.WHITE)


## Coroa de galhos em miniatura, com a última luz da rainha no meio.
func _acc_naevra_ring() -> void:
	_band(Color("#4a3a5e"), 0.055)
	for i in 7:
		var side := (i - 3) / 3.0
		var foot := Vector3(side * 0.17, 0.3 - absf(side) * 0.03, 0)
		MeshKit.tube(_metal(Color("#4a3a5e")), [foot, foot + Vector3(side * 0.05, 0.11, 0.02), foot + Vector3(side * 0.03, 0.27 - absf(side) * 0.1, 0)], [0.022, 0.016, 0.003], 6)
	MeshKit.lathe(_gem(Color("#ffcf94")), [Vector2(0.0, -0.1), Vector2(0.07, -0.01), Vector2(0.0, 0.13)], 8, Color.WHITE, Vector3(0, 0.44, 0.05))
	for side: float in [-1.0, 1.0]:
		MeshKit.crystal(_gem(Color("#8a6cff")), Vector3(side * 0.12, 0.33, 0.05), Vector3(side * 0.5, 1, 0.2).normalized(), 0.13, 0.03, Color.WHITE)


# --- Amuletos --------------------------------------------------------------------------------


## Corrente de elos em "V", que termina em (0, 0, 0).
func _chain(color: Color) -> void:
	for side: float in [-1.0, 1.0]:
		for i in 8:
			var part := i / 7.0
			var at := Vector3(side * sin(part * 1.75) * 0.36, 0.05 + part * 0.62, 0)
			MeshKit.hoop(_metal(color), at, 0.045, 0.013, 0.0, TAU, Basis(Vector3.UP, 0.4 if i % 2 == 0 else 1.25) * Basis(Vector3.BACK, side * 0.5), 6)


func _acc_aether_pendant() -> void:
	_chain(GOLD)
	MeshKit.lathe(_metal(GOLD), [Vector2(0.04, 0.02), Vector2(0.12, -0.05), Vector2(0.1, -0.12)], 8)
	MeshKit.crystal(_gem(Color("#4cc9ff")), Vector3(0, -0.04, 0), Vector3.DOWN, 0.5, 0.12, Color.WHITE)
	for side: float in [-1.0, 1.0]:
		MeshKit.tube(_metal(GOLD), [Vector3(side * 0.1, -0.06, 0.02), Vector3(side * 0.17, -0.2, 0.03), Vector3(side * 0.09, -0.37, 0.05)], [0.02, 0.018, 0.004], 6)


## Garrafinha de vidro com um raio dentro.
func _acc_storm_pendant() -> void:
	_chain(IRON)
	MeshKit.lathe(_metal(COPPER), [Vector2(0.05, 0.02), Vector2(0.07, -0.02), Vector2(0.07, -0.1), Vector2(0.05, -0.12)], 10)
	MeshKit.lathe(_matte(Color("#34506e")), [Vector2(0.06, -0.11), Vector2(0.17, -0.24), Vector2(0.19, -0.36), Vector2(0.12, -0.5), Vector2(0.0, -0.53)], 14)
	MeshKit.plate(_gem(Color("#ffe45c")), PackedVector2Array([Vector2(0.03, -0.16), Vector2(-0.1, -0.36), Vector2(-0.01, -0.35), Vector2(-0.05, -0.49), Vector2(0.1, -0.29), Vector2(0.015, -0.3)]), 0.03, 0.008, Transform3D(Basis(), Vector3(0, 0, 0.2)))
	MeshKit.hoop(_metal(COPPER), Vector3(0, -0.47, 0), 0.135, 0.02, 0.0, TAU, Basis(Vector3.RIGHT, PI / 2.0))


## Lua crescente com um pedaço solto.
func _acc_broken_moon_pendant() -> void:
	_chain(SILVER)
	var whole := PackedVector2Array()
	for i in 13:
		whole.append(Vector2.from_angle(lerpf(2.0, 5.0, i / 12.0)) * 0.27 + Vector2(0.02, -0.28))
	for i in 11:
		whole.append(Vector2.from_angle(lerpf(4.8, 2.25, i / 10.0)) * 0.2 + Vector2(0.09, -0.25))
	MeshKit.plate(_metal(Color("#dfe8ff")), whole, 0.07, 0.014)
	MeshKit.plate(_metal(Color("#dfe8ff")), PackedVector2Array([Vector2(0.15, -0.53), Vector2(0.27, -0.44), Vector2(0.33, -0.32), Vector2(0.26, -0.37), Vector2(0.19, -0.45)]), 0.07, 0.012)
	MeshKit.crystal(_gem(Color("#7fb4ff")), Vector3(0.08, -0.1, 0), Vector3.DOWN, 0.3, 0.07, Color.WHITE)
	MeshKit.lathe(_metal(SILVER), [Vector2(0.03, 0.03), Vector2(0.05, -0.02), Vector2(0.03, -0.07)], 8)


## Harpa pequena em forma de infinito, com três cordas acesas.
func _unq_endless_song() -> void:
	_chain(GOLD)
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 41:
		var angle := TAU * i / 40.0
		var reach := 0.33 / (1.0 + sin(angle) * sin(angle))
		points.append(Vector3(cos(angle) * reach, -0.25 + sin(angle) * cos(angle) * reach * 1.15, sin(angle * 2.0) * 0.03))
		radii.append(0.034)
	MeshKit.tube(_metal(Color("#e2b34a")), points, radii, 8)
	MeshKit.lathe(_metal(GOLD), [Vector2(0.0, 0.04), Vector2(0.05, 0.0), Vector2(0.035, -0.12), Vector2(0.0, -0.14)], 10)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var x := side * (0.13 + i * 0.055)
			var tall := 0.1 - absf(i - 0.8) * 0.02
			MeshKit.tube(_gem(Color("#8dffb0")), [Vector3(x, -0.25 - tall, 0), Vector3(x, -0.25 + tall, 0)], [0.009, 0.009], 5)
	MeshKit.crystal(_gem(Color("#8dffb0")), Vector3(0, -0.28, 0.03), Vector3.DOWN, 0.3, 0.07, Color.WHITE)
	MeshKit.lathe(_gem(Color("#ffe9a0")), [Vector2(0.0, -0.05), Vector2(0.05, 0.0), Vector2(0.0, 0.05)], 8, Color.WHITE, Vector3(0, -0.25, 0.05))


## Lanterna de latão com a chama acesa.
func _acc_lantern_pendant() -> void:
	_chain(GOLD)
	MeshKit.lathe(_metal(GOLD), [Vector2(0.15, -0.13), Vector2(0.19, -0.1), Vector2(0.05, 0.0), Vector2(0.0, 0.02)], 8)
	MeshKit.lathe(_gem(Color("#ffc65a")), [Vector2(0.11, -0.4), Vector2(0.14, -0.26), Vector2(0.11, -0.12)], 8)
	MeshKit.lathe(_metal(GOLD), [Vector2(0.0, -0.56), Vector2(0.06, -0.51), Vector2(0.17, -0.45), Vector2(0.15, -0.4)], 8)
	for i in 6:
		var out := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0)) * 0.155
		MeshKit.tube(_metal(COPPER), [out + Vector3(0, -0.12, 0), out + Vector3(0, -0.42, 0)], [0.014, 0.014], 5)


## Pêndulo de ferro com o disco em brasa.
func _acc_black_pendulum() -> void:
	_chain(IRON)
	MeshKit.tube(_metal(IRON), [Vector3(0, 0.02, 0), Vector3(0.05, -0.2, 0), Vector3(0.09, -0.34, 0)], [0.022, 0.018, 0.018], 6)
	var disc := Vector3(0.12, -0.42, 0)
	MeshKit.hoop(_metal(IRON), disc, 0.17, 0.034)
	MeshKit.hoop(_metal(COPPER), disc, 0.115, 0.016)
	MeshKit.lathe(_gem(Color("#ff6a2a")), [Vector2(0.0, -0.1), Vector2(0.09, 0.0), Vector2(0.0, 0.1)], 12, Color.WHITE, disc)
	MeshKit.crystal(_metal(IRON), disc + Vector3(0.05, -0.17, 0), Vector3(0.3, -1, 0).normalized(), 0.17, 0.035, Color.WHITE)


## Ampulheta com areia de luz.
func _acc_vesper_hourglass() -> void:
	_chain(GOLD)
	for at: float in [-0.04, -0.54]:
		MeshKit.lathe(_metal(GOLD), [Vector2(0.0, -0.025), Vector2(0.19, -0.025), Vector2(0.2, 0.0), Vector2(0.19, 0.025), Vector2(0.0, 0.025)], 12, Color.WHITE, Vector3(0, at, 0))
	MeshKit.lathe(_gem(Color("#ff9ad0")), [Vector2(0.145, -0.51), Vector2(0.1, -0.42), Vector2(0.018, -0.32), Vector2(0.02, -0.28), Vector2(0.09, -0.17), Vector2(0.0, -0.17)], 14)
	MeshKit.lathe(_matte(Color("#6a5a9a")), [Vector2(0.095, -0.165), Vector2(0.125, -0.12), Vector2(0.14, -0.07)], 14)
	for i in 3:
		var out := Vector3(cos(TAU * i / 3.0 + 0.5), 0, sin(TAU * i / 3.0 + 0.5)) * 0.175
		MeshKit.tube(_metal(COPPER), [out + Vector3(0, -0.05, 0), out + Vector3(0, -0.53, 0)], [0.017, 0.017], 6)


## Gota de Ysmerel: orvalho preso em um ninho de raízes de prata.
func _acc_dew_pendant() -> void:
	_chain(SILVER)
	MeshKit.lathe(_gem(Color("#8cf5d2")), [Vector2(0.0, -0.5), Vector2(0.11, -0.44), Vector2(0.155, -0.33), Vector2(0.11, -0.19), Vector2(0.0, -0.05)], 14)
	for i in 4:
		var angle := TAU * i / 4.0 + 0.5
		var out := Vector3(cos(angle), 0, sin(angle))
		MeshKit.tube(_metal(SILVER), [Vector3(0, 0.01, 0), out * 0.12 + Vector3.DOWN * 0.13, out * 0.185 + Vector3.DOWN * 0.33, out * 0.08 + Vector3.DOWN * 0.52], [0.024, 0.02, 0.016, 0.005], 6)
	for side: float in [-1.0, 1.0]:
		MeshKit.plate(_metal(GOLD), PackedVector2Array([Vector2(0, 0), Vector2(side * 0.12, 0.03), Vector2(side * 0.24, -0.06), Vector2(side * 0.09, -0.07)]), 0.03, 0.01, Transform3D(Basis(), Vector3(0, 0.0, 0.05)))


# --- Brincos ---------------------------------------------------------------------------------


## Par de brincos: "drop" desenha o pingente de um deles a partir do ponto dado.
func _pair(color: Color, drop: Callable) -> void:
	for side: float in [-1.0, 1.0]:
		var top := Vector3(side * 0.24, 0.3 if side < 0.0 else 0.2, 0)
		MeshKit.hoop(_metal(color), top + Vector3(0, 0.06, 0), 0.075, 0.016, -PI * 0.42, PI * 1.2, Basis(Vector3.UP, 0.35), 6)
		MeshKit.lathe(_metal(color), [Vector2(0.0, -0.035), Vector2(0.035, 0.0), Vector2(0.0, 0.035)], 8, Color.WHITE, top + Vector3(0, -0.04, 0))
		drop.call(top + Vector3(0, -0.07, 0))


func _acc_leaf_earrings() -> void:
	_pair(SILVER, func(at: Vector3) -> void:
		for i in 3:
			var foot := at + Vector3(0, -0.02 - i * 0.11, 0)
			for side: float in [-1.0, 1.0]:
				MeshKit.plate(_metal(SILVER), PackedVector2Array([Vector2(0, 0), Vector2(side * 0.07, -0.01), Vector2(side * 0.13, -0.1), Vector2(side * 0.04, -0.09)]), 0.025, 0.01, Transform3D(Basis(Vector3.UP, side * 0.3), foot))
		MeshKit.tube(_metal(SILVER), [at, at + Vector3(0, -0.36, 0)], [0.014, 0.006], 5)
		MeshKit.lathe(_gem(Color("#8cf5d2")), [Vector2(0.0, -0.09), Vector2(0.045, -0.03), Vector2(0.0, 0.06)], 9, Color.WHITE, at + Vector3(0, -0.42, 0)))


func _acc_brass_earrings() -> void:
	_pair(GOLD, func(at: Vector3) -> void:
		_metal(GOLD).append_from(Steampunk.gear_mesh(0.17, 9, 0.06), 0, Transform3D(Basis(Vector3.UP, 0.3), at + Vector3(0, -0.16, 0)))
		_metal(COPPER).append_from(Steampunk.gear_mesh(0.09, 8, 0.05), 0, Transform3D(Basis(Vector3.UP, 0.3), at + Vector3(0.03, -0.37, 0.02))))


func _acc_ember_earrings() -> void:
	_pair(GOLD, func(at: Vector3) -> void:
		MeshKit.lathe(_metal(GOLD), [Vector2(0.02, 0.0), Vector2(0.075, -0.06), Vector2(0.095, -0.11)], 8, Color.WHITE, at)
		MeshKit.lathe(_gem(Color("#ff4a2a")), [Vector2(0.0, -0.44), Vector2(0.075, -0.33), Vector2(0.11, -0.22), Vector2(0.08, -0.1), Vector2(0.0, -0.08)], 7, Color.WHITE, at))


func _acc_living_crystal_earrings() -> void:
	_pair(SILVER, func(at: Vector3) -> void:
		MeshKit.crystal(_gem(Color("#5affb0")), at, Vector3.DOWN, 0.42, 0.07, Color.WHITE)
		for side: float in [-1.0, 1.0]:
			MeshKit.crystal(_gem(Color("#5affb0")), at, Vector3(side * 0.6, -1, 0).normalized(), 0.24, 0.04, Color(0.85, 1.0, 0.92))
			MeshKit.plate(_metal(SILVER), PackedVector2Array([Vector2(0, 0.02), Vector2(side * 0.1, 0.0), Vector2(side * 0.17, -0.09), Vector2(side * 0.05, -0.07)]), 0.03, 0.008, Transform3D(Basis(), at + Vector3(0, 0, 0.05))))


func _acc_clear_ice_earrings() -> void:
	_pair(SILVER, func(at: Vector3) -> void:
		MeshKit.lathe(_metal(SILVER), [Vector2(0.05, -0.09), Vector2(0.08, -0.05), Vector2(0.02, 0.0)], 6, Color.WHITE, at)
		for i in 3:
			MeshKit.crystal(_gem(Color("#bff2ff")), at + Vector3((i - 1) * 0.05, -0.05, 0), Vector3((i - 1) * 0.25, -1, 0).normalized(), 0.42 if i == 1 else 0.26, 0.05 if i == 1 else 0.034, Color.WHITE))


## Um pêndulo que vai e outro que volta.
func _acc_tick_earrings() -> void:
	_pair(GOLD, func(at: Vector3) -> void:
		var lean := 0.13 if at.x < 0.0 else -0.13
		var end := at + Vector3(lean, -0.3, 0)
		MeshKit.tube(_metal(GOLD), [at, end], [0.014, 0.014], 5)
		MeshKit.hoop(_metal(COPPER), end, 0.09, 0.022)
		MeshKit.lathe(_gem(Color("#ffb85a")), [Vector2(0.0, -0.06), Vector2(0.055, 0.0), Vector2(0.0, 0.06)], 10, Color.WHITE, end)
		_metal(GOLD).append_from(Steampunk.gear_mesh(0.075, 8, 0.04), 0, Transform3D(Basis(), at + Vector3(0, -0.03, 0.02))))


## Semente de vidro com um broto aceso.
func _acc_glass_seed_earrings() -> void:
	_pair(SILVER, func(at: Vector3) -> void:
		MeshKit.lathe(_gem(Color("#c49aff")), [Vector2(0.0, -0.36), Vector2(0.07, -0.3), Vector2(0.105, -0.2), Vector2(0.06, -0.09), Vector2(0.0, -0.04)], 9, Color.WHITE, at)
		for i in 3:
			var angle := TAU * i / 3.0 + 0.4
			MeshKit.tube(_metal(SILVER), [at, at + Vector3(cos(angle) * 0.12, -0.14, sin(angle) * 0.12), at + Vector3(cos(angle) * 0.07, -0.32, sin(angle) * 0.07)], [0.016, 0.014, 0.003], 5)
		for side: float in [-1.0, 1.0]:
			MeshKit.crystal(_gem(Color("#9affd8")), at + Vector3(0, -0.34, 0), Vector3(side * 0.8, -1, 0.2).normalized(), 0.13, 0.024, Color.WHITE))


# --- Materiais da forja ----------------------------------------------------------------------


## Gota do Orvalho: a moeda de Ysmerel, uma gota pousada em uma folha.
func _mat_dew_drop() -> void:
	MeshKit.lathe(_gem(Color("#8cf5d2")), [Vector2(0.0, -0.2), Vector2(0.13, -0.16), Vector2(0.2, -0.04), Vector2(0.16, 0.1), Vector2(0.07, 0.25), Vector2(0.0, 0.42)], 16, Color.WHITE, Vector3(0, -0.02, 0))
	MeshKit.lathe(_gem(Color("#f4fffb")), [Vector2(0.0, -0.05), Vector2(0.04, 0.0), Vector2(0.0, 0.06)], 8, Color.WHITE, Vector3(-0.07, 0.03, 0.17))
	for side: float in [-1.0, 1.0]:
		for i in 2:
			ElfKit.blade(_matte(Color("#5f9a52") if i == 0 else Color("#7fbf68")), Vector3(0, -0.24, 0), Vector3(side, 0.12 + i * 0.45, 0.35 - i * 0.6).normalized(), Vector3.UP, 0.5 - i * 0.12, 0.24, Color.WHITE)
	MeshKit.tube(_metal(SILVER), [Vector3(-0.1, -0.34, 0.02), Vector3(0, -0.24, 0), Vector3(0.16, -0.27, 0.05)], [0.012, 0.03, 0.008], 6)


## Fragmento de Hora: lasca de um mostrador, com um ponteiro ainda preso.
func _mat_hour_shard() -> void:
	var tilt := Transform3D(Basis(Vector3.BACK, 0.25), Vector3.ZERO)
	MeshKit.plate(_metal(GOLD), PackedVector2Array([Vector2(-0.3, -0.34), Vector2(0.02, -0.4), Vector2(0.14, -0.18), Vector2(0.34, -0.1), Vector2(0.3, 0.22), Vector2(0.12, 0.38), Vector2(-0.14, 0.42), Vector2(-0.34, 0.24), Vector2(-0.4, -0.04)]), 0.07, 0.03, tilt)
	for i in 6:
		var angle := 0.5 + i * 0.52
		var way := Vector3(cos(angle), sin(angle), 0)
		MeshKit.tube(_gem(Color("#ff9ae8")), [tilt * (way * 0.24 + Vector3(0, 0, 0.045)), tilt * (way * 0.33 + Vector3(0, 0, 0.045))], [0.02, 0.02], 4)
	for hand: Array in [[1.9, 0.27, 0.036], [0.35, 0.2, 0.044]]:
		MeshKit.tube(_gem(Color("#ffd0f6")), [tilt * Vector3(-0.02, -0.02, 0.06), tilt * (Vector3(cos(hand[0]), sin(hand[0]), 0) * float(hand[1]) + Vector3(0, 0, 0.07))], [hand[2], 0.004], 5)
	for shard: Array in [[Vector3(0.24, -0.34, 0), 0.16], [Vector3(0.4, -0.24, 0.02), 0.12]]:
		MeshKit.crystal(_gem(Color("#ff9ae8")), shard[0], Vector3(0.3, 1, 0).normalized(), shard[1], 0.04, Color.WHITE)




func _mat_aether_dust() -> void:
	MeshKit.lathe(_matte(Color("#4a3626")), [Vector2(0.0, -0.3), Vector2(0.27, -0.27), Vector2(0.33, -0.08), Vector2(0.24, 0.1), Vector2(0.28, 0.16)], 14)
	MeshKit.hoop(_metal(GOLD), Vector3(0, 0.08, 0), 0.25, 0.025, 0.0, TAU, Basis(Vector3.RIGHT, PI / 2.0))
	MeshKit.lathe(_gem(Color("#6fdcff")), [Vector2(0.26, 0.14), Vector2(0.17, 0.24), Vector2(0.0, 0.31)], 12)
	for spot: Vector3 in [Vector3(-0.2, 0.4, 0), Vector3(0.12, 0.47, 0), Vector3(0.27, 0.32, 0.05), Vector3(-0.05, 0.58, 0)]:
		MeshKit.lathe(_gem(Color("#b8f4ff")), [Vector2(0.0, -0.045), Vector2(0.03, 0.0), Vector2(0.0, 0.045)], 4, Color.WHITE, spot)


## Gema lapidada: mesa plana em cima e ponta embaixo.
func _cut_gem(color: Color, sides: int, wide: float, tall: float) -> void:
	MeshKit.lathe(_gem(color), [Vector2(0.0, -tall), Vector2(wide, 0.0), Vector2(wide * 0.94, tall * 0.12), Vector2(wide * 0.6, tall * 0.42), Vector2(0.0, tall * 0.43)], sides)


func _gem_bless() -> void:
	_cut_gem(Color("#3f86ff"), 8, 0.36, 0.44)


func _gem_soul() -> void:
	MeshKit.lathe(_gem(Color("#2fd0b0")), [Vector2(0.0, -0.36), Vector2(0.2, -0.28), Vector2(0.27, -0.1), Vector2(0.18, 0.14), Vector2(0.07, 0.34), Vector2(0.0, 0.46)], 9)
	for i in 3:
		var angle := TAU * i / 3.0 + 0.5
		var out := Vector3(cos(angle), 0, sin(angle))
		MeshKit.tube(_metal(SILVER), [Vector3(0, -0.38, 0) + out * 0.05, Vector3(0, -0.16, 0) + out * 0.31, Vector3(0, 0.1, 0) + out * 0.22], [0.035, 0.03, 0.004], 6)


func _gem_chaos() -> void:
	for shard: Array in [[Vector3(0, -0.34, 0), Vector3(0.05, 1, 0), 0.82, 0.15], [Vector3(-0.07, -0.34, 0.03), Vector3(-0.55, 1, 0.2), 0.55, 0.11], [Vector3(0.07, -0.34, 0.03), Vector3(0.6, 1, 0.1), 0.6, 0.11], [Vector3(0.02, -0.34, 0.1), Vector3(0.15, 0.8, 0.5), 0.42, 0.09]]:
		MeshKit.crystal(_gem(Color("#a855f7")), shard[0], shard[1].normalized(), shard[2], shard[3], Color.WHITE)


func _mat_star_crystal() -> void:
	for i in 8:
		var way := Vector3(sin(TAU * i / 8.0), cos(TAU * i / 8.0), 0)
		MeshKit.crystal(_gem(Color("#ffc23d")), Vector3.ZERO, way, 0.46 if i % 2 == 0 else 0.27, 0.085 if i % 2 == 0 else 0.06, Color.WHITE)
	MeshKit.crystal(_gem(Color("#ffc23d")), Vector3.ZERO, Vector3.BACK, 0.2, 0.11, Color.WHITE)


func _mat_cinder_core() -> void:
	MeshKit.lathe(_gem(Color("#ff7a2a")), [Vector2(0.0, -0.24), Vector2(0.17, -0.17), Vector2(0.24, 0.0), Vector2(0.17, 0.17), Vector2(0.0, 0.24)], 12)
	for i in 7:
		var angle := TAU * i / 7.0
		var way := Vector3(sin(angle), cos(angle), 0.35 if i % 2 == 0 else -0.1).normalized()
		MeshKit.crystal(_matte(Color("#3a2228")), way * 0.17, way, 0.25, 0.1, Color.WHITE)


## Amuleto de papel lacrado, preso por uma argola.
func _mat_protection() -> void:
	MeshKit.hoop(_metal(GOLD), Vector3(0, 0.42, 0), 0.085, 0.022)
	MeshKit.plate(_metal(SILVER), PackedVector2Array([Vector2(-0.3, 0.26), Vector2(0, 0.34), Vector2(0.3, 0.26), Vector2(0.27, -0.12), Vector2(0, -0.42), Vector2(-0.27, -0.12)]), 0.08, 0.035)
	MeshKit.box(_gem(Color("#ffd257")), Transform3D(Basis(), Vector3(0, -0.02, 0.045)), Vector3(0.075, 0.46, 0.03))
	MeshKit.box(_gem(Color("#ffd257")), Transform3D(Basis(), Vector3(0, 0.07, 0.045)), Vector3(0.32, 0.075, 0.03))


# --- Ouro e poção ----------------------------------------------------------------------------


func _gold() -> void:
	var coin := func(at: Vector3, tilt: Vector3) -> void:
		var place := Transform3D(Basis.from_euler(tilt), at)
		var tool := MeshKit.begin()
		MeshKit.lathe(tool, [Vector2(0.0, -0.032), Vector2(0.2, -0.032), Vector2(0.215, 0.0), Vector2(0.2, 0.032), Vector2(0.165, 0.032), Vector2(0.155, 0.018), Vector2(0.0, 0.018)], 18)
		MeshKit.lathe(tool, [Vector2(0.07, 0.018), Vector2(0.05, 0.036), Vector2(0.0, 0.036)], 4)
		_metal(Color("#f2b632")).append_from(tool.commit(), 0, place)
	for i in 4:
		coin.call(Vector3(-0.17 + (i % 2) * 0.03, -0.26 + i * 0.07, -0.05), Vector3(0, i, 0))
	for i in 2:
		coin.call(Vector3(0.23, -0.26 + i * 0.07, -0.02), Vector3(0, i * 2.0, 0.03))
	coin.call(Vector3(0.05, -0.08, 0.2), Vector3(1.15, 0.3, 0))


func _potion() -> void:
	MeshKit.lathe(_gem(Color("#f0384e")), [Vector2(0.0, -0.36), Vector2(0.2, -0.34), Vector2(0.29, -0.16), Vector2(0.24, 0.04), Vector2(0.1, 0.14)], 14)
	MeshKit.lathe(_matte(Color("#b9d4dc")), [Vector2(0.1, 0.13), Vector2(0.085, 0.3), Vector2(0.12, 0.33), Vector2(0.12, 0.36), Vector2(0.06, 0.37)], 12)
	MeshKit.lathe(_matte(Color("#8a5a34")), [Vector2(0.065, 0.34), Vector2(0.075, 0.46), Vector2(0.0, 0.47)], 10)
	for at: float in [-0.3, 0.02]:
		MeshKit.hoop(_metal(GOLD), Vector3(0, at, 0), 0.25 if at > 0.0 else 0.235, 0.022, 0.0, TAU, Basis(Vector3.RIGHT, PI / 2.0))
	MeshKit.plate(_metal(GOLD), PackedVector2Array([Vector2(0, 0.02), Vector2(0.09, -0.13), Vector2(0, -0.28), Vector2(-0.09, -0.13)]), 0.04, 0.02, Transform3D(Basis(), Vector3(0, -0.02, 0.28)))
