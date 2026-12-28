class_name YsmerelRealm
extends GameMap
## Ysmerel, o Reino do Orvalho. O herói chega pelo sul, onde a noite parou há cem anos; um rio corta o mapa e, do outro
## lado da ponte, é sempre de manhã em Altacopa. A luz, o clima e a música mudam conforme o lado em que ele está.

const LAYOUT := preload("res://scripts/world/ysmerel_layout.gd")
const WATER := preload("res://assets/shaders/water.gdshader")
## Quem ainda não conhece a cidade acorda no Posto da Raiz.
const OUTPOST_SPOT := Vector3(0.0, 0.0, 157.0)
const PLAZA_SPOT := Vector3(0.0, 0.0, -149.0)
const LAST_QUEST := "q_main_27_dawnless_queen"
const NPC_CLEARANCE := 13.0
## Praças, arenas e escadas que ficam sem peças no caminho: x, z, raio.
const OPEN_GROUND: Array[Vector3] = [
	Vector3(0, -168, 44), Vector3(0, -208, 20), Vector3(-150, -150, 18), Vector3(152, -148, 22), Vector3(-148, -284, 14), Vector3(146, -262, 9), Vector3(285, 95, 33), Vector3(0, 335, 12),
	Vector3(0, 150, 29), Vector3(0, 52, 10), Vector3(0, -8, 11), Vector3(-285, 91, 14), Vector3(-110, 108, 13), Vector3(150, 252, 13),
]
## O que MapDetail pode pôr na manhã; o resto é coisa da noite.
const DAY_PIECES: PackedStringArray = ["hollow_log", "rune_ring", "mushroom", "stump", "pebble", "tuft", "leaf"]
## A pedra clara da cidade, a mesma das construções.
const STONE := preload("res://assets/environment/materials/ysmerel_pedra.tres")
const DAWN := Color("#ffc983")
const DEW := Color("#86f0cf")
const NIGHT := Color("#8a6cff")
const BOSS_BANNERS := ["Othrael, o Cervo Oco", "Fase 2: as flores o curam. Pise nelas", "Fase final: as raízes se levantam em anel"]

var air := BiomeAir.new()

var _lanterns: Array[Node3D] = []
var _is_day := false


func _init() -> void:
	map_id = "ysmerel_realm"
	music = "semluz"
	stash_spot = Vector2(18.6, -128.6)
	spawn_point = PLAZA_SPOT if "poi_altacopa" in HeroProgress.visited else OUTPOST_SPOT


func _build_world() -> void:
	terrain.set_camera(player.camera_rig.camera)
	MapLook.apply(MapLook.YSMEREL, terrain)
	_add_air()
	_add_water()
	_add_shores()
	_add_bridge()
	_add_stairs()
	_add_floor_ring(LAYOUT.CITY, 17.0, 16)
	_add_floor_ring(LAYOUT.GARDENS, 7.4, 8)
	_add_floor_ring(LAYOUT.ARRIVAL, 8.6, 8)
	_add_floating_lanterns()
	_add_lights()


# --- Dia e noite -----------------------------------------------------------------------------


static func is_healed() -> bool:
	return LAST_QUEST in QuestLog.completed


func _add_air() -> void:
	air.setup(self, $Sun)
	# Depois da rainha, a alvorada atravessa a ponte: o sul não vira dia, mas deixa de ser breu.
	air.base = {"fog": Color(0.3, 0.2, 0.3), "ambient": Color(0.66, 0.54, 0.7), "sun": Color(1.25, 0.96, 0.92)} if is_healed() \
		else {"fog": Color(0.14, 0.12, 0.3), "ambient": Color(0.62, 0.59, 0.9), "sun": Color(1.05, 1.0, 1.4)}
	air.biomes = [{
		"places": [[Vector2(0, -230), 250.0], [Vector2(-200, -230), 240.0], [Vector2(200, -230), 240.0]],
		"fog": Color(0.42, 0.52, 0.42), "ambient": Color(0.46, 0.55, 0.52), "sun": Color(1.1, 0.88, 0.6), "sound": "ambient_dawn",
	}]
	add_child(air)


func daylight() -> float:
	return air.weight_at(0, Vector2(player.global_position.x, player.global_position.z))


func _process(delta: float) -> void:
	super(delta)
	var day := daylight()
	# Uma folga entre as duas marcas evita trocar de música a cada passo na ponte.
	if (day > 0.55 and not _is_day) or (day < 0.3 and _is_day):
		_is_day = not _is_day
		var before := music
		music = "ysmerel" if _is_day else "semluz"
		if GameAudio.current == before:
			GameAudio.play_music(music)
	var now := Time.get_ticks_msec() * 0.001
	for i in _lanterns.size():
		_lanterns[i].position.y = LAYOUT.POOLS[0].w + 0.06 + sin(now * 0.9 + i * 1.9) * 0.05
		_lanterns[i].rotation.y = sin(now * 0.2 + i) * 0.8


func detail_origin() -> Vector3:
	return OUTPOST_SPOT


func accepts_detail(kind: String, point: Vector2) -> bool:
	return kind in DAY_PIECES if LAYOUT.is_north(point) else kind != "leaf"


func detail_tint(kind: String, point: Vector2) -> Color:
	var north := LAYOUT.is_north(point)
	match kind:
		"leaf":
			return [Color("#e58fb0"), Color("#f0dcb8"), Color("#dba650")][absi(roundi(point.x * 0.37 + point.y * 0.21)) % 3]
		"tuft":
			return Color("#7fae58") if north else Color("#4b4684")
		"pebble":
			return Color(1.1, 1.12, 1.0) if north else Color(0.7, 0.66, 0.92)
	return Color.WHITE


# --- Água ------------------------------------------------------------------------------------


func _add_water() -> void:
	var curve := Curve3D.new()
	for i in LAYOUT.RIVER.size():
		var here: Vector2 = LAYOUT.RIVER[i]
		var tangent: Vector2 = (LAYOUT.RIVER[mini(i + 1, LAYOUT.RIVER.size() - 1)] - LAYOUT.RIVER[maxi(i - 1, 0)]) / 9.0
		curve.add_point(Vector3(here.x, LAYOUT.RIVER_LEVEL, here.y), Vector3(-tangent.x, 0, -tangent.y), Vector3(tangent.x, 0, tangent.y))
	var points := curve.get_baked_points()
	var tool := MeshKit.begin()
	tool.set_normal(Vector3.UP)
	const HALF := 9.6
	const STEP := 8
	var travelled := 0.0
	for i in range(0, points.size() - STEP, STEP):
		var ends: Array[Array] = []
		for index: int in [i, i + STEP]:
			var along := (points[mini(index + STEP, points.size() - 1)] - points[maxi(index - STEP, 0)]).normalized()
			var side := along.cross(Vector3.UP) * HALF
			ends.append([points[index] - side, points[index] + side])
		var next := travelled + points[i].distance_to(points[i + STEP])
		var corners := [[ends[0][0], Vector2(0, travelled)], [ends[0][1], Vector2(1, travelled)], [ends[1][1], Vector2(1, next)], [ends[1][0], Vector2(0, next)]]
		for corner: int in [0, 1, 2, 0, 2, 3]:
			tool.set_uv(corners[corner][1])
			tool.add_vertex(corners[corner][0])
		travelled = next
	_add_water_surface(tool, false, Color(0.03, 0.16, 0.24), Color(0.5, 0.86, 0.86))
	for i in LAYOUT.POOLS.size():
		var pool: Vector4 = LAYOUT.POOLS[i]
		var disc := MeshKit.begin()
		disc.set_normal(Vector3.UP)
		for k in 40:
			for corner: Vector2 in [Vector2(0, 0), Vector2(k, 1), Vector2(k + 1, 1)]:
				var angle := TAU * corner.x / 40.0
				var reach := (pool.z + 1.8) * corner.y
				disc.set_uv(Vector2(corner.y, 0))
				disc.add_vertex(Vector3(pool.x + cos(angle) * reach, pool.w, pool.y + sin(angle) * reach))
		_add_water_surface(disc, true, Color(0.06, 0.34, 0.38) if i == 0 else Color(0.05, 0.07, 0.2), Color(0.42, 0.78, 0.72) if i == 0 else Color(0.5, 0.42, 1.0))


func _add_water_surface(tool: SurfaceTool, is_pool: bool, deep: Color, glint: Color) -> void:
	var material := ShaderMaterial.new()
	material.shader = WATER
	material.set_shader_parameter("pool", is_pool)
	material.set_shader_parameter("flow", 0.2 if is_pool else 0.7)
	material.set_shader_parameter("deep_color", deep)
	material.set_shader_parameter("glint_color", glint)
	MeshKit.instance(self, tool, material).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## O rio e o lago não se atravessam a pé: caixas baixas cobrem a água, menos na ponte e no cais.
func _add_shores() -> void:
	var body := StaticBody3D.new()
	body.name = "Shores"
	body.add_to_group(MapDetail.SHORE_GROUP)
	body.collision_layer = 16
	body.collision_mask = 0
	add_child(body)
	var gap: float = LAYOUT.BRIDGE_HALF.x + 0.5
	for i in LAYOUT.RIVER.size() - 1:
		var from: Vector2 = LAYOUT.RIVER[i]
		var to: Vector2 = LAYOUT.RIVER[i + 1]
		if from.x == 0.0:
			from = from.lerp(to, gap / (to.x - from.x))
		elif to.x == 0.0:
			to = to.lerp(from, gap / (to.x - from.x))
		var middle := (from + to) / 2.0
		var angle := -(to - from).angle()
		_add_wall(body, Transform3D(Basis(Vector3.UP, angle), Vector3(middle.x, LAYOUT.RIVER_LEVEL + 0.4, middle.y)), Vector3(from.distance_to(to) + 0.6, 3.2, LAYOUT.RIVER_HALF_WIDTH * 2.0 - 0.6))
	for side: float in [-1.0, 1.0]:
		_add_wall(body, Transform3D(Basis.IDENTITY, Vector3(side * (LAYOUT.BRIDGE_HALF.x + 0.35), 3.0, LAYOUT.BRIDGE.y)), Vector3(0.4, 6.0, LAYOUT.BRIDGE_HALF.y * 2.0 + 1.0))
	# A margem do lago, com um vão onde o cais entra na água.
	var lake: Vector4 = LAYOUT.POOLS[0]
	const SIDES := 30
	for i in SIDES:
		var way := Vector2.from_angle(TAU * (i + 0.5) / SIDES)
		var spot := Vector2(lake.x, lake.y) + way * (lake.z - 0.6)
		if spot.distance_to(Geometry2D.get_closest_point_to_segment(spot, LAYOUT.PIER[0], LAYOUT.PIER[1])) > 3.0:
			_add_wall(body, Transform3D(Basis(Vector3.UP, -way.angle() + PI / 2.0), Vector3(spot.x, lake.w + 0.4, spot.y)), Vector3(TAU * lake.z / SIDES + 0.3, 2.4, 0.6))
	var along: Vector2 = LAYOUT.PIER[1] - LAYOUT.PIER[0]
	var turn := Basis(Vector3.UP, -along.angle())
	for side: float in [-1.0, 1.0]:
		var spot: Vector2 = (LAYOUT.PIER[0] + LAYOUT.PIER[1]) / 2.0 + along.normalized().orthogonal() * side * 1.65
		_add_wall(body, Transform3D(turn, Vector3(spot.x, LAYOUT.PIER_TOP, spot.y)), Vector3(along.length() - 1.0, 2.0, 0.3))
	var tip: Vector2 = LAYOUT.PIER[1] + along.normalized() * 2.7
	_add_wall(body, Transform3D(turn, Vector3(tip.x, LAYOUT.PIER_TOP, tip.y)), Vector3(0.3, 2.0, 5.6))


func _add_wall(body: StaticBody3D, place: Transform3D, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	shape.transform = place
	body.add_child(shape)


func _on_pier(point: Vector2) -> bool:
	return point.distance_to(Geometry2D.get_closest_point_to_segment(point, LAYOUT.PIER[0], LAYOUT.PIER[1])) < 2.4


func _in_lake(point: Vector2) -> bool:
	var lake: Vector4 = LAYOUT.POOLS[0]
	return point.distance_to(Vector2(lake.x, lake.y)) < lake.z - 0.6 and not _on_pier(point)


func is_water(point: Vector2) -> bool:
	return _in_lake(point) or LAYOUT.river_distance(point) < LAYOUT.RIVER_HALF_WIDTH + 1.0


func has_floor(point: Vector2) -> bool:
	if _in_lake(point) or (LAYOUT.river_distance(point) < LAYOUT.RIVER_HALF_WIDTH and absf(point.x) > LAYOUT.BRIDGE_HALF.x):
		return false
	return super(point)


## Sobre o lago, o chão é a flor da água: é nela que os cisnes nadam.
func ground_point(coords: Array) -> Vector3:
	var point := super(coords)
	if _in_lake(Vector2(point.x, point.z)):
		point.y = LAYOUT.POOLS[0].w
	return point


func is_passage(point: Vector2) -> bool:
	if LAYOUT.river_distance(point) < LAYOUT.RIVER_HALF_WIDTH + 2.0:
		return true
	if LAYOUT.POOLS.any(func(pool: Vector4) -> bool: return point.distance_to(Vector2(pool.x, pool.y)) < pool.z + 1.5):
		return true
	return OPEN_GROUND.any(func(place: Vector3) -> bool: return point.distance_to(Vector2(place.x, place.y)) < place.z)


# --- Peças únicas ----------------------------------------------------------------------------


## Ponte da Alvorada: o tabuleiro acompanha o arco do terreno e as paredes escondem o aterro.
func _add_bridge() -> void:
	var deck := MeshKit.begin()
	var stone := MeshKit.begin()
	var dark := MeshKit.begin()
	var wood := MeshKit.begin()
	var metal := MeshKit.begin()
	var light := MeshKit.begin()
	var from: float = LAYOUT.BRIDGE.y - LAYOUT.BRIDGE_HALF.y - 1.0
	var steps := int(LAYOUT.BRIDGE_HALF.y * 2.0 + 2.0)
	var level: Array[float] = []
	for i in steps + 1:
		level.append(ground_point([0.0, 0.0, from + i]).y + 0.07)
	const WIDE := 3.5
	for i in steps:
		var z := from + i
		var shade := Color(0.8, 0.8, 0.78)
		_add_slabs(deck, i, WIDE, Vector2(level[i], level[i + 1]), Vector2(z, z + 1.0))
		for side: float in [-1.0, 1.0]:
			var top := Vector3(side * WIDE, level[i], z)
			var next := Vector3(side * WIDE, level[i + 1], z + 1.0)
			var low := Vector3(side * WIDE, -1.3, z)
			if side > 0.0:
				MeshKit.quad(stone, next, top, low, low + Vector3(0, 0, 1), shade.darkened(0.1))
			else:
				MeshKit.quad(stone, top, next, low + Vector3(0, 0, 1), low, shade.darkened(0.1))
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.UP, PI / 2.0 * side)
		# Três arcos por onde a água parece passar.
		for z: float in [-9.0, 0.0, 9.0]:
			var tall := 2.5 if z == 0.0 else 1.9
			MeshKit.plate(dark, [Vector2(-2.6, -0.6), Vector2(2.6, -0.6), Vector2(2.5, tall * 0.5), Vector2(1.5, tall * 0.86), Vector2(0, tall), Vector2(-1.5, tall * 0.86), Vector2(-2.5, tall * 0.5)], 0.08, 0.02, Transform3D(turn, Vector3(side * WIDE, 0.0, LAYOUT.BRIDGE.y + z)))
		var rail := PackedVector3Array()
		for i in range(0, steps + 1, 2):
			rail.append(Vector3(side * (WIDE - 0.1), level[i] + 1.02 + 0.1 * sin(i * 0.8), from + i))
		ElfKit.braid(wood, ElfKit.curve(rail, 2), 0.13, 3, 12.0, 1.0)
		for i in range(1, steps, 4):
			var foot := Vector3(side * (WIDE - 0.1), level[i], from + i)
			MeshKit.tube(wood, [foot, foot + Vector3(side * 0.12, 0.6, 0), foot + Vector3.UP * 1.1], [0.14, 0.1, 0.12], 6)
			if i % 8 == 1:
				ElfKit.lantern(light, metal, foot + Vector3.UP * 1.75, 0.3)
				_add_glow(self, foot + Vector3.UP * 1.9, DAWN, 8.0, 1.3)
		# No meio, os dois marcos da divisa: a manhã e a noite.
		var post := Vector3(side * (WIDE + 0.3), level[steps / 2] - 0.4, LAYOUT.BRIDGE.y)
		MeshKit.lathe(stone, [Vector2(0.75, -3.0), Vector2(0.72, 0.3), Vector2(0.45, 0.6), Vector2(0.4, 3.0), Vector2(0.6, 3.3), Vector2(0.0, 3.4)], 10, Color.WHITE, post)
		MeshKit.plate(metal, ElfKit.crescent(0.85, 0.7), 0.2, 0.05, Transform3D(Basis(Vector3.UP, side * 0.3), post + Vector3.UP * 4.2))
		ElfKit.gem(light, post + Vector3.UP * 4.3, 0.6, 0.15)
	MeshKit.instance(self, deck, STONE)
	MeshKit.instance(self, stone, STONE)
	MeshKit.instance(self, dark, MeshKit.matte(Color("#0c1226")))
	MeshKit.instance(self, wood, ElfKit.bark())
	MeshKit.instance(self, metal, ElfKit.silver())
	MeshKit.instance(self, light, ElfKit.glow(ElfKit.DAWN, 1.5))


## Uma fileira de lajes, de margem a margem: as juntas ficam desencontradas entre as pares e as ímpares.
func _add_slabs(tool: SurfaceTool, row: int, wide: float, level: Vector2, depth: Vector2) -> void:
	const GAP := 0.03
	var x := -wide
	var column := 0
	while x < wide - 0.1:
		var next := minf(x + (0.9 if column == 0 and row % 2 == 0 else 1.75), wide)
		var shade := 0.6 + 0.16 * fposmod(sin(row * 12.9 + column * 78.2) * 437.5, 1.0)
		var left := x + GAP
		var right := next - GAP
		MeshKit.quad(tool, Vector3(left, level.x, depth.x + GAP), Vector3(right, level.x, depth.x + GAP), Vector3(right, level.y, depth.y - GAP), Vector3(left, level.y, depth.y - GAP), Color(shade, shade * 0.98, shade * 0.92))
		x = next
		column += 1
	MeshKit.quad(tool, Vector3(-wide, level.x - 0.03, depth.x), Vector3(wide, level.x - 0.03, depth.x), Vector3(wide, level.y - 0.03, depth.y), Vector3(-wide, level.y - 0.03, depth.y), Color(0.24, 0.23, 0.22))


## Lajes sobre a rampa da Árvore-Coroa.
func _add_stairs() -> void:
	var stone := MeshKit.begin()
	var gold := MeshKit.begin()
	const COUNT := 18
	for i in COUNT:
		var z := -197.0 - (i + 0.5) * 16.0 / COUNT
		var y := ground_point([0.0, 0.0, z]).y + 0.16
		var wide := 6.6 + 1.6 * absf(i - COUNT / 2.0) / COUNT
		MeshKit.box(stone, Transform3D(Basis.IDENTITY, Vector3(0, y - 0.22, z)), Vector3(wide * 2.0, 0.4, 16.0 / COUNT + 0.04), Color(0.4, 0.38, 0.34))
		_add_slabs(stone, i, wide, Vector2(y, y), Vector2(z - 8.0 / COUNT, z + 8.0 / COUNT))
		# Um filete na quina de cada degrau separa um do outro.
		MeshKit.box(gold, Transform3D(Basis.IDENTITY, Vector3(0, y - 0.03, z + 8.0 / COUNT)), Vector3(wide * 2.0 + 0.1, 0.07, 0.07))
	MeshKit.instance(self, stone, STONE)
	MeshKit.instance(self, gold, ElfKit.gold())


## Desenho embutido no piso: dois aros de prata e pétalas de luz entre eles.
func _add_floor_ring(center: Vector2, radius: float, petals: int) -> void:
	var middle := ground_point([center.x, 0.0, center.y])
	var metal := MeshKit.begin()
	var glow := MeshKit.begin()
	const STEPS := 72
	for ring: Array in [[radius, 0.4], [radius * 0.66, 0.2]]:
		for i in STEPS:
			var corners: Array[Vector3] = []
			for corner: Array in [[i, 0.0], [i + 1, 0.0], [i + 1, 1.0], [i, 1.0]]:
				corners.append(_on_floor(center, TAU * corner[0] / STEPS, ring[0] + ring[1] * corner[1]) - middle)
			MeshKit.quad(metal, corners[3], corners[2], corners[1], corners[0])
	for i in petals:
		var angle := TAU * i / petals
		# Cada pétala é um contorno de prata com um miolo fino de luz.
		for layer: Array in [[metal, 0.17, 0.95, 0.71], [glow, 0.06, 0.91, 0.75]]:
			var half: float = TAU / petals * layer[1]
			var base := middle - Vector3.UP * (0.05 if layer[0] == glow else 0.0)
			MeshKit.quad(layer[0], _on_floor(center, angle, radius * layer[2]) - base, _on_floor(center, angle + half, radius * 0.84) - base, _on_floor(center, angle, radius * layer[3]) - base, _on_floor(center, angle - half, radius * 0.84) - base)
	var node := Node3D.new()
	node.name = "FloorRing"
	node.position = middle
	add_child(node)
	MeshKit.instance(node, metal, ElfKit.silver()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	MeshKit.instance(node, glow, ElfKit.glow(ElfKit.DAWN if LAYOUT.is_north(center) else ElfKit.NIGHT, 0.7)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _on_floor(center: Vector2, angle: float, radius: float) -> Vector3:
	return ground_point([center.x + cos(angle) * radius, 0.0, center.y + sin(angle) * radius]) + Vector3.UP * 0.07


func _add_floating_lanterns() -> void:
	var lake: Vector4 = LAYOUT.POOLS[0]
	for i in 14:
		var light := MeshKit.begin()
		var rim := MeshKit.begin()
		MeshKit.lathe(light, [Vector2(0.2, 0.05), Vector2(0.28, 0.24), Vector2(0.16, 0.52), Vector2(0.0, 0.54)], 8)
		for k in 8:
			var way := Vector3.BACK.rotated(Vector3.UP, TAU * k / 8.0)
			ElfKit.blade(rim, way * 0.16, (way + Vector3.UP * 0.35).normalized(), Vector3.UP, 0.42, 0.26, Color("#f3c9d6") if i % 2 == 0 else Color("#f3ead0"))
		var node := Node3D.new()
		node.name = "Lantern%d" % (i + 1)
		var angle := i * 2.4
		var reach := 6.0 + 3.6 * sqrt(i)
		node.position = Vector3(lake.x + 3.0 + cos(angle) * reach, lake.w, lake.y - 1.0 + sin(angle) * reach)
		add_child(node)
		MeshKit.instance(node, light, ElfKit.glow(ElfKit.DAWN, 1.8))
		MeshKit.instance(node, rim, ElfKit.leaf())
		if i % 3 == 0:
			_add_glow(node, Vector3.UP * 0.7, DAWN, 6.0, 1.2)
		_lanterns.append(node)


func _add_lights() -> void:
	const GLOWS := {
		"YsmLamp": [Vector3(0, 3.1, 0.9), DAWN, 8.0, 0.9], "YsmForge": [Vector3(0, 2.4, -0.6), DEW, 11.0, 2.0], "YsmFountain": [Vector3(0, 4.4, 1.0), DEW, 13.0, 1.2], "YsmLoom": [Vector3(0, 4.4, 1.0), Color("#a9c4ff"), 9.0, 1.2],
		"YsmArchive": [Vector3(0, 3.0, -1.2), DAWN, 9.0, 1.4], "stall_shop": [Vector3(0, 2.0, 0.6), DAWN, 8.0, 1.3], "YsmTreeHouse": [Vector3(0, 4.0, 3.2), DAWN, 9.0, 1.2], "YsmCascade": [Vector3(0, 1.6, 2.0), DEW, 9.0, 1.0],
		"YsmWorkshop": [Vector3(0, 2.6, 0.4), DAWN, 10.0, 1.4], "YsmTent": [Vector3(0, 2.2, 1.2), DEW, 6.0, 1.1], "YsmTower": [Vector3(0, 9.4, 0.6), DAWN, 11.0, 1.4], "YsmPavilion": [Vector3(0, 2.8, 0), DAWN, 8.0, 0.9],
		"brazier": [Vector3(0, 1.3, 0.4), NIGHT, 9.0, 2.0], "SmbHall": [Vector3(0, 3.4, 5.4), NIGHT, 11.0, 1.8], "SmbTent": [Vector3(0, 2.0, 0.8), NIGHT, 5.0, 0.8], "BrkGlass": [Vector3(0, 1.3, 0.6), NIGHT, 5.0, 0.9],
		"IthTower": [Vector3(0, 6.4, 3.4), NIGHT, 13.0, 1.8], "IthKeep": [Vector3(0, 10.0, 7.0), NIGHT, 24.0, 2.6], "IthWall": [Vector3(0, 3.0, 2.4), NIGHT, 9.0, 1.2],
	}
	var crown := ground_point([0.0, 0.0, -231.0])
	_add_glow(self, crown + Vector3(0, 4.0, 10.0), DAWN, 20.0, 2.0)
	for side: float in [-1.0, 1.0]:
		_add_glow(self, crown + Vector3(side * 9.0, 5.0, 7.0), DEW, 12.0, 1.4)
	for area in $Dressing.get_children():
		for piece: Node in area.get_children():
			var kind := String(piece.name).rstrip("0123456789")
			if GLOWS.has(kind):
				_add_glow(piece, GLOWS[kind][0], GLOWS[kind][1], GLOWS[kind][2], GLOWS[kind][3])
			elif kind == "RuiLamp" and is_healed():
				# As lanternas do sul voltam a acender quando a rainha volta a si.
				_add_glow(piece, Vector3(0.3, 2.9, 0.8), DAWN, 10.0, 1.8)


func _add_glow(parent: Node3D, at: Vector3, color: Color, reach: float, energy: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.light_specular = 0.2
	light.omni_range = reach
	light.position = at
	light.distance_fade_enabled = true
	light.distance_fade_begin = 36.0
	light.distance_fade_length = 12.0
	parent.add_child(light)


# --- Regras do mapa --------------------------------------------------------------------------


## Quem chega à cidade pela primeira vez passa a acordar nela.
func _on_poi_visited(poi_id: String) -> void:
	if poi_id == "poi_altacopa" and spawn_point != PLAZA_SPOT:
		spawn_point = PLAZA_SPOT
		player.combat.set_respawn_point(ground_point([spawn_point.x, 0.0, spawn_point.z]) + Vector3.UP * 0.1)


func _on_monster_spawned(monster: Monster) -> void:
	if not monster is BossMonster:
		return
	var boss := monster as BossMonster
	boss.engaged.connect(func() -> void:
		GameAudio.play_music("dusk")
		hud.track_boss(boss)
		hud.show_banner(BOSS_BANNERS[0]))
	boss.phase_changed.connect(func(phase: int) -> void: hud.show_banner(BOSS_BANNERS[phase]))
	boss.disengaged.connect(_calm)
	boss.died.connect(func(_monster: Monster) -> void: _calm())


func _calm() -> void:
	hud.hide_boss()
	GameAudio.play_music(music)


func _is_spawn_point(point: Vector3) -> bool:
	var at := Vector2(point.x, point.z)
	if LAYOUT.is_north(at) or not has_floor(at) or at.distance_to(LAYOUT.OUTPOST) < 36.0 or at.distance_to(LAYOUT.ARRIVAL) < 24.0:
		return false
	for npc: Dictionary in map["npcs"]:
		if Vector2(npc["pos"][0], npc["pos"][2]).distance_to(at) < NPC_CLEARANCE:
			return false
	for event: Dictionary in map["events"]:
		if Vector2(event["pos"][0], event["pos"][2]).distance_to(at) < 14.0:
			return false
	return true


func _add_spawner(zone: Dictionary) -> MonsterSpawner:
	var spawner := super(zone)
	if not (zone["monster_id"] as String).begins_with("boss_"):
		spawner.accepts = _is_spawn_point
	return spawner
