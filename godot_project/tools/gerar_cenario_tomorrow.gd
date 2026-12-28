extends "res://tools/gerar_cenario_sylvara.gd"
## Distribui a cidade murada de Vésper e os três biomas pelas Ruínas do Amanhã e salva em
## scenes/world/tomorrow_dressing.tscn. Rode depois de gerar_terreno_tomorrow.gd e gerar_construcoes_vesper.gd:
##
##   godot --headless --path godot_project --script res://tools/gerar_cenario_tomorrow.gd
##
## ATENÇÃO: rodar de novo apaga mudanças feitas à mão nessa cena.

const LAYOUT := preload("res://tools/gerar_terreno_tomorrow.gd")
const CITY := LAYOUT.CITY
const WALL_RADIUS := 66.0
## Cada quarto da muralha, do norte para o leste e em volta: I inteira, Q quebrada, E entulho.
const WALL := ["IQEEQIIQII", "IIQIIEQIII", "IIIQIIIIQI", "IQIIIIEQII"]
const SKIRMISHES: Array[Vector2] = [Vector2(0, 106), Vector2(-212, 62), Vector2(212, 62), Vector2(0, -106)]


func _init() -> void:
	output = "res://scenes/world/tomorrow_dressing.tscn"
	terrain_directory = "res://scenes/world/tomorrow_terrain"
	map_id = "tomorrow_ruins"
	half_size = 448
	plaza_clearance = 0.0


func _read_layout() -> void:
	_flats = LAYOUT.AREAS
	for path: Array in LAYOUT.TRAILS:
		_roads.append(PackedVector2Array(path.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.y))))
	_reserve_map_points()
	_keep_clear.append(Vector3(0, 236, 4.0))
	_keep_clear.append(Vector3(9, 242, 2.4))
	# As paradas dos moradores também ficam livres.
	var life: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/village_life.json"))["data"][map_id]
	for villager: Dictionary in life["villagers"]:
		for stop: Dictionary in villager.get("stops", []):
			_keep_clear.append(Vector3(stop["at"][0], stop["at"][1], 1.3))
	# Arenas de chefe e lugares de combate ficam com o meio livre.
	for arena: Vector3 in [Vector3(-335, -50, 26.5), Vector3(330, -50, 26.5), Vector3(130, -285, 26.5), Vector3(0, -372, 31.5), Vector3(0, 15, 29.0)]:
		_keep_clear.append(arena)
	# A frente do gongo, por onde o herói chega.
	_keep_clear.append(Vector3(7, -338, 6.5))
	# O arco de raízes que leva a Ysmerel.
	_keep_clear.append(Vector3(-215, -157, 10.0))
	for spot in SKIRMISHES:
		_keep_clear.append(Vector3(spot.x, spot.y, 14.0))


func _is_free(spot: Vector2, radius: float, road_margin: float) -> bool:
	for place in _keep_clear:
		if spot.distance_to(Vector2(place.x, place.y)) < place.z + radius:
			return false
	for item in _taken:
		if spot.distance_to(Vector2(item.x, item.y)) < item.z + radius:
			return false
	return _line_distance(_roads, spot) > 2.4 + radius + road_margin


func _compose() -> void:
	_walls()
	_city()
	_north_beacon()
	_three_hours()
	_foundry()
	_furnace()
	_garden()
	_greenhouse()
	_archive()
	_shelves()
	_crater()
	_gate()
	_detours()
	_roadsides()
	_edges()
	_forest()
	_fill_gaps()
	_undergrowth()


## Nome do bioma em volta de um ponto.
func _biome(spot: Vector2) -> String:
	if minf(spot.distance_to(LAYOUT.FOUNDRY) - 40.0, spot.distance_to(LAYOUT.FURNACE)) < 85.0:
		return "foundry"
	if minf(spot.distance_to(LAYOUT.GARDEN) - 40.0, spot.distance_to(LAYOUT.GREENHOUSE)) < 85.0:
		return "garden"
	if minf(spot.distance_to(LAYOUT.ARCHIVE) - 25.0, spot.distance_to(LAYOUT.SHELVES)) < 80.0:
		return "archive"
	if spot.distance_to(LAYOUT.CRATER) < 80.0:
		return "crater"
	return "city" if spot.distance_to(CITY) < WALL_RADIUS else "waste"


## As caixas do kit têm a origem no meio da peça.
func _put(model: String, x: float, z: float, yaw := 0.0, y := 0.0, size := 1.0) -> Node3D:
	return super(model, x, z, yaw, y + (0.5 * size if model.begins_with("f/crate") else 0.1 if model.begins_with("f/vent") else 0.0), size)


func _pick(models: Array) -> String:
	return models[_rng.randi() % models.size()]


## Coloca só se couber; devolve se colocou.
func _try(model: String, spot: Vector2, target: Vector2, room: float, road_margin := 0.4) -> bool:
	if not _is_free(spot, room, road_margin):
		return false
	_face(model, spot.x, spot.y, target)
	return true


# --- Vésper ----------------------------------------------------------------------------------


func _walls() -> void:
	_begin("Muralha")
	for i in 4:
		var out := Vector2.from_angle(PI / 2.0 * i)
		var gate := CITY + out * WALL_RADIUS
		_face("b/ves_gate", gate.x, gate.y, gate + out)
	var from := asin(10.6 / WALL_RADIUS)
	var step := (PI / 2.0 - from * 2.0) / 10.0
	for quarter in 4:
		var start := -PI / 2.0 + PI / 2.0 * quarter + from
		for i in 10:
			var out := Vector2.from_angle(start + step * (i + 0.5))
			var spot := CITY + out * (WALL_RADIUS - 0.3)
			_face({"I": "b/ves_wall", "Q": "b/ves_wall_broken", "E": "b/ves_wall_rubble"}[WALL[quarter][i]], spot.x, spot.y, spot + out)
		for i: int in [5]:
			var out := Vector2.from_angle(start + step * i)
			var spot := CITY + out * (WALL_RADIUS + 0.6)
			_face("b/ves_tower", spot.x, spot.y, spot + out)


func _city() -> void:
	_begin("Vesper")
	_put("b/ves_obelisk", CITY.x, CITY.y, -130)
	# Oficina da Brasa.
	_face("b/ves_forge", 43.5, 177.0, Vector2(36, 186))
	_put("p/anvil_log", 38.6, 183.2, 40)
	_put("f/crate4", 48.6, 185.6, 25)
	_put("f/crate3", 47.0, 187.2, 60)
	_put("f/barrel_large", 30.6, 178.4)
	_put("p/whetstone", 40.6, 187.6, 200)
	# Intendência do Otto.
	_face("b/ves_house_c", -46.5, 178.0, Vector2(-35, 186))
	_put("f/chest", -38.6, 187.6, 120)
	for spot: Vector3 in [Vector3(-32.4, 180.6, 10), Vector3(-34.0, 179.4, 50), Vector3(-40.0, 189.4, 80)]:
		_put("f/crate4", spot.x, spot.y, spot.z)
	_put("f/crate4", -33.1, 180.1, 30, 1.0)
	# Enfermaria da Lúmen.
	_face("b/ves_house_a", -46.0, 232.0, Vector2(-34, 224))
	_face("b/ves_shelter", -33.0, 233.0, Vector2(-32, 224))
	_put("f/itemholder", -38.6, 222.6, 60)
	_put("p/table_large", -37.0, 226.8, 40)
	_put("p/potion_2", -37.2, 226.6, 0, 0.84)
	_put("p/potion_4", -36.6, 227.0, 0, 0.84)
	# Ferro-velho do Zeca.
	_face("b/ves_ruin_b", 45.0, 233.0, Vector2(31, 226))
	_put("b/fdy_gears", 33.6, 236.4, 200)
	for spot: Vector3 in [Vector3(25.4, 224.6, 20), Vector3(36.4, 221.6, 70), Vector3(35.0, 220.0, 5)]:
		_put(_pick(["f/crate3", "f/crate4"]), spot.x, spot.y, spot.z)
	_put("f/cable_1", 27.6, 229.6, 40)
	_put("f/barrel_large", 38.0, 224.8)
	# Cofre da Dona Cida.
	_face("b/ves_house_b", 21.0, 252.0, Vector2(18, 238))
	_put("f/chest", 21.2, 239.6, 210)
	_put("f/chest", 14.4, 240.4, 160)
	# Arquivo do Abílio.
	_face("b/ves_house_a", -22.0, 251.0, Vector2(-20, 238))
	_put("b/arq_books", -24.4, 239.6)
	_put("b/arq_books", -15.6, 240.6, 90)
	_put("p/table_large", -23.4, 236.0, 80)
	# Posto da Íris, junto do portão norte.
	_put("b/ves_generator", 25.0, 155.0, 200)
	_put("f/computer", 14.8, 156.4, 200)
	_put("f/crate4", 7.4, 153.0, 20)
	_face("b/ves_ruin_a", -19.0, 163.0, Vector2(-12, 170))
	_face("b/ves_house_a", 33.0, 163.0, Vector2(20, 172))
	_put("b/ves_house_c", 42.6, 214.6, -90)
	_put("b/ves_ruin_a", -41.6, 214.4, 90)
	_face("b/ves_ruin_a", -36.0, 166.0, Vector2(-26, 178))
	# Tendas dos refugiados em volta do fogo.
	for tent: Vector3 in [Vector3(-28, 213.6, 85), Vector3(-22, 228, 120), Vector3(28.4, 212.6, -90), Vector3(12.6, 230.4, 190), Vector3(-9.0, 229.0, 160), Vector3(-22.0, 188.6, 60), Vector3(21.6, 184.0, -60)]:
		_put("b/ves_shelter", tent.x, tent.y, tent.z)
	for fire: Vector2 in [Vector2(-16.4, 217.8), Vector2(16.6, 218.0), Vector2(-26.0, 196.0)]:
		_put("s/fire", fire.x, fire.y)
		for i in 3:
			var seat := fire + Vector2.from_angle(TAU * i / 3.0 + 0.3) * 2.3
			if _is_free(seat, 0.4, 0.0):
				_put(_pick(["p/stool", "p/bag", "f/crate3"]), seat.x, seat.y, _turn())
	# Defesa de cada portão, por dentro, e postes nas quatro ruas.
	for i in 4:
		var out := Vector2.from_angle(PI / 2.0 * i)
		var side := out.orthogonal()
		for k: float in [-1.0, 1.0]:
			var spot := CITY + out * 53.0 + side * k * 7.4
			_try("b/ves_barricade", spot, spot + out * 5.0, 1.0)
			for along: float in [15.0, 29.0, 43.0]:
				var post := CITY + out * along + side * k * 4.2
				if (int(along) + int(k)) % 4 != 0 and _is_free(post, 0.5, 0.2):
					_face("b/ves_lamp", post.x, post.y, CITY + out * along)
	# Quarteirões: o que sobrou das casas, em três voltas, com as tendas no meio delas.
	for ring: Array in [[52.0, 26, ["b/ves_ruin_a", "b/ves_house_c", "b/ves_ruin_b", "b/ves_house_a"], 5.6], [37.0, 18, ["b/ves_ruin_b", "b/ves_ruin_a", "b/ves_house_b"], 5.4], [25.0, 14, ["b/ves_shelter", "b/ves_ruin_a", "b/ves_shelter"], 3.6]]:
		for i: int in ring[1]:
			var spot: Vector2 = CITY + Vector2.from_angle(TAU * i / ring[1] + 0.12) * (ring[0] + _rng.randf_range(-2.0, 2.0))
			_try(_pick(ring[2]), spot, CITY + (spot - CITY).normalized() * (ring[0] - 12.0), ring[3], 0.8)
	# Cantos de vida: cada um é um punhado de coisas em volta de uma peça maior.
	const CORNERS := [
		["p/stall_empty", ["p/farmcrate_apple", "p/farmcrate_empty", "p/barrel_apples", "p/bag"]], ["p/stall_cart_empty", ["p/crate_wooden", "p/farmcrate_carrot", "p/bag"]],
		["p/table_large", ["p/stool", "p/chair_1", "p/stool", "p/bucket_metal"]], ["p/cauldron", ["p/stool", "p/bag", "p/bucket_wooden_1"]],
		["p/workbench", ["f/crate4", "p/crate_metal", "f/barrel_large"]], ["p/weaponstand", ["p/shield_wooden", "f/crate3", "p/dummy"]],
		["f/column_pipes", ["f/crate3", "p/vase_rubble_medium", "p/crate_metal"]], ["b/ves_generator", ["f/crate4", "f/barrel_large", "f/cable_1"]],
	]
	var corners := 0
	for i in 420:
		if corners >= 34:
			break
		var spot := CITY + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(15.0, 60.0)
		if not _is_free(spot, 2.6, 0.4):
			continue
		var corner: Array = CORNERS[corners % CORNERS.size()]
		_face(corner[0], spot.x, spot.y, CITY)
		for k in corner[1].size():
			var beside := spot + Vector2.from_angle(TAU * k / corner[1].size() + _rng.randf() * 0.8) * _rng.randf_range(1.9, 2.7)
			if _is_free(beside, 0.35, 0.0):
				_put(corner[1][k], beside.x, beside.y, _turn())
		corners += 1
	for i in 16:
		var spot := CITY + Vector2.from_angle(TAU * i / 16.0 + 0.2) * (22.0 if i % 2 == 0 else 45.0)
		_try("b/ves_lamp", spot, CITY, 0.7)
	for i in 150:
		var spot := CITY + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(14.0, 61.0)
		if _is_free(spot, 0.7, 0.4):
			_put(_pick(["f/crate3", "f/crate4", "f/barrel_large", "p/bag", "p/crate_metal", "p/vase_rubble_medium", "p/barrel", "p/crate_wooden", "p/bucket_metal", "p/vase_2"]), spot.x, spot.y, _turn())
	_signpost(4.6, 150.0, "Praça das Três Horas  ↑", 0.2)
	_signpost(-53.0, 200.6, "Fornalha Negra  ←", 0.6)
	_signpost(53.0, 200.6, "Jardim de Vidro  →", -0.6)
	_signpost(5.0, 258.0, "Porta do Amanhã  ↓", 0.2)


func _north_beacon() -> void:
	_begin("FarolNorte")
	var center := Vector2(0, 106)
	for i in 8:
		var way := Vector2.from_angle(TAU * i / 8.0 + 0.39)
		var spot := center + way * 19.5
		_try("b/ves_barricade", spot, spot + way * 4.0, 1.6, 1.6)
	for i in 10:
		var spot := center + Vector2.from_angle(TAU * i / 10.0) * _rng.randf_range(22.0, 27.0)
		_try(_pick(["b/ves_wall_rubble", "f/vent_big", "n/rock_medium_1", "b/mer_shard"]), spot, center, 2.6, 0.8)


# --- Praça das Três Horas --------------------------------------------------------------------


func _three_hours() -> void:
	_begin("TresHoras")
	var center := LAYOUT.PLAZA
	# Um arco sobre cada saída que leva a um bioma, e a torre do sino que marca a hora do chefe.
	_put("b/arq_arch", -36.0, 18.4, 97)
	_put("b/arq_arch", 36.0, 18.4, -97)
	_put("b/arq_arch", 2.2, -21.0, -4)
	_face("b/ves_tower", 25.0, -11.5, center)
	for i in 12:
		var spot := center + Vector2.from_angle(TAU * i / 12.0 + 0.13) * 31.4
		_try("b/ves_lamp" if i % 2 == 0 else "b/arq_hourglass", spot, center, 1.2)
	for angle: float in [0.75, 2.4, 3.9]:
		var spot := center + Vector2.from_angle(angle) * 36.5
		_try("b/arq_clock", spot, center, 3.6)
	for i in 16:
		var spot := center + Vector2.from_angle(TAU * i / 16.0) * _rng.randf_range(33.0, 41.0)
		_try(_pick(["b/mer_shard", "n/rock_medium_1", "b/ves_wall_rubble", "n/deadtree_1"]), spot, center, 1.8)


# --- Fornalha Negra --------------------------------------------------------------------------


func _foundry() -> void:
	_begin("Fornalha")
	var center := LAYOUT.FOUNDRY
	_put("b/fdy_hall", -274.0, 89.0, 90)
	for spot: Vector2 in [Vector2(-303, 88), Vector2(-311, 62), Vector2(-250, 106), Vector2(-236, 92), Vector2(-306, 34)]:
		_face("b/fdy_chimney", spot.x, spot.y, center)
	_face("b/fdy_crucible", -293.0, 55.0, center)
	_face("b/fdy_crucible", -250.0, 40.0, center)
	for i in 3:
		_put("b/fdy_channel", -262.0 + i * 8.0, 28.0 - i * 1.2, 8)
		_put("b/fdy_channel", -304.0 + i * 1.5, 48.0 - i * 8.0, 80)
	_face("b/fdy_crane", -240.0, 78.0, Vector2(-262, 78))
	_face("b/fdy_crane", -318.0, 76.0, center)
	for spot: Vector2 in [Vector2(-256, 74), Vector2(-282, 72), Vector2(-272, 22), Vector2(-234, 44)]:
		_try("b/fdy_gears", spot, center, 2.4)
	# Baltazar vigia a estrada de cima de um monte de sucata.
	_put("f/vent_big", -201.0, 96.0, 40)
	_put("b/ves_barricade", -191.0, 98.6, 40)
	_put("f/crate4", -199.4, 89.4, 20)
	_put("s/fire", -193.0, 88.4)
	_ring_of(SKIRMISHES[1], 19.0, 9, ["b/fdy_gears", "b/ves_barricade", "f/vent_big", "b/fdy_channel"], 2.6)
	for i in 80:
		var spot := center + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(10.0, 50.0)
		_try(_pick(["f/barrel_large", "p/crate_metal", "n/rock_medium_1", "n/rock_medium_3", "f/vent_wide", "b/fdy_gears", "n/deadtree_2"]), spot, center, 1.8)


func _furnace() -> void:
	_begin("BocaDaFornalha")
	var center := LAYOUT.FURNACE
	var back := Vector2(-0.8, -0.6)
	_face("b/fdy_furnace", center.x + back.x * 32.0, center.y + back.y * 32.0, center)
	for i in 18:
		var spot := center + Vector2.from_angle(TAU * i / 18.0 + 0.2) * 30.6
		_try(["b/fdy_channel", "b/fdy_chimney", "b/fdy_gears"][i % 3], spot, center + Vector2.from_angle(TAU * i / 18.0 + 0.2) * 60.0, 3.0, 1.0)


# --- Jardim de Vidro -------------------------------------------------------------------------


func _garden() -> void:
	_begin("Jardim")
	var center := LAYOUT.GARDEN
	_face("b/gdn_dome", 292.0, 84.0, Vector2(278, 74))
	_face("b/gdn_dome", 256.0, 93.0, Vector2(258, 78))
	_face("b/gdn_dome", 252.0, 30.0, Vector2(258, 44))
	for x: float in [236.0, 246.0]:
		_put("b/gdn_arch", x, 62.0, 90)
	_put("b/gdn_arch", 283.0, 33.0, 28)
	for i in 6:
		_put("b/gdn_tube", 276.0 + i * 3.2, 100.0 - i * 1.4, 180)
	# Os canteiros da Olívia.
	for i in 5:
		_try("b/gdn_tube", Vector2(200.0 + i * 0.4, 98.0) + Vector2(i * 2.8, i * 0.6), Vector2(196, 92), 0.9)
		_try("b/gdn_flower", Vector2(188.6 - i * 0.6, 96.0 - i * 2.4), Vector2(196, 92), 0.6)
	_ring_of(SKIRMISHES[2], 20.0, 12, ["b/gdn_tree_b", "b/gdn_tube", "b/gdn_flower", "b/ves_barricade"], 2.0)
	for i in 170:
		var spot := center + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(9.0, 51.0)
		_try(_pick(["b/gdn_tree_a", "b/gdn_tree_b", "b/gdn_flower", "b/gdn_flower", "s/crystal_teal", "n/fern_1"]), spot, center, 1.9)


func _greenhouse() -> void:
	_begin("EstufaMae")
	var center := LAYOUT.GREENHOUSE
	var back := Vector2(0.8, -0.6)
	_face("b/gdn_mother", center.x + back.x * 32.0, center.y + back.y * 32.0, center)
	for i in 20:
		var spot := center + Vector2.from_angle(TAU * i / 20.0) * 30.8
		_try(["b/gdn_tree_a", "b/gdn_tube", "b/gdn_flower", "b/gdn_tree_b"][i % 4], spot, center, 1.8, 1.0)


# --- Arquivo das Horas -----------------------------------------------------------------------


func _archive() -> void:
	_begin("Arquivo")
	var center := LAYOUT.ARCHIVE
	_put("b/arq_arch", -3.0, -158.0, 6)
	_put("b/arq_arch", 38.0, -221.0, 65)
	_put("b/arq_arch", -12.0, -234.0, -20)
	_put("b/arq_arch", -40.0, -194.0, 98)
	_face("b/arq_clock", -14.0, -211.0, center)
	# Três fileiras de estantes em arco: as de dentro ainda de pé, as de fora caindo.
	for ring in 3:
		var radius := 27.0 + ring * 8.5
		var amount := int(TAU * radius / 11.5)
		for i in amount:
			var way := Vector2.from_angle(TAU * i / amount + ring * 0.21)
			var spot := center + way * radius
			if _is_free(spot, 3.4, 1.0):
				_face("b/arq_shelf_fallen" if _rng.randf() < 0.14 + ring * 0.14 else "b/arq_shelf", spot.x, spot.y, center)
	for i in 8:
		_try("b/arq_hourglass", center + Vector2.from_angle(TAU * i / 8.0 + 0.39) * 18.5, center, 1.3)
	_ring_of(SKIRMISHES[3], 18.5, 10, ["b/arq_shelf_fallen", "b/arq_hourglass", "b/ves_barricade"], 2.8)
	for i in 70:
		_try(_pick(["b/arq_books", "b/arq_books", "p/book_stack_1", "n/rock_medium_1", "s/crystal_violet"]), center + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(12.0, 47.0), center, 1.6)


func _shelves() -> void:
	_begin("EstantesParadas")
	var center := LAYOUT.SHELVES
	for i in 18:
		var spot := center + Vector2.from_angle(TAU * i / 18.0) * 30.6
		_try("b/arq_shelf" if i % 4 != 3 else "b/arq_hourglass", spot, center, 3.0, 1.0)
	for i in 14:
		var spot := center + Vector2.from_angle(TAU * i / 14.0 + 0.1) * 38.5
		if _slope(spot) < 0.9:
			_try("b/arq_shelf", spot, center, 3.2, 1.0)


# --- Cratera, chegada e desvios --------------------------------------------------------------


func _crater() -> void:
	_begin("Cratera")
	var center := LAYOUT.CRATER
	for i in 9:
		# Um vão para a estrada, ao sul.
		var spot := center + Vector2.from_angle(PI / 2.0 + TAU * (i + 1) / 10.0) * 35.5
		_face("b/mer_rib", spot.x, spot.y, center)
	for i in 24:
		_try(_pick(["b/mer_shard", "b/mer_shard", "n/rock_medium_1", "s/crystal_violet"]), center + Vector2.from_angle(TAU * i / 24.0 + 0.1) * _rng.randf_range(33.5, 42.0), center, 1.2)


func _gate() -> void:
	_begin("PortaDoAmanha")
	var center := Vector2(0, 372)
	_put("b/ves_tower", -13.0, 380.0, 200)
	_put("b/ves_ruin_a", 14.0, 379.0, 215)
	_put("b/arq_clock", -14.6, 364.0, 60)
	for side: float in [-1.0, 1.0]:
		_put("b/ves_lamp", side * 5.4, 366.0, -90.0 * side)
	_signpost(6.4, 360.0, "Vésper  ↑", -0.2)
	for i in 26:
		var spot := center + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(8.0, 21.0)
		_try(_pick(["b/mer_shard", "b/ves_barricade", "f/crate4", "n/rock_medium_1", "n/deadtree_1"]), spot, center, 1.6)


## Os atalhos entre os biomas misturam o que há dos dois lados.
func _detours() -> void:
	_begin("Desvios")
	_ring_of(Vector2(-215, -150), 14.0, 16, ["b/fdy_gears", "b/arq_shelf_fallen", "b/fdy_channel", "b/mer_shard", "n/deadtree_1"], 2.6)
	_put("b/fdy_crane", -226.0, -164.0, 40)
	_ring_of(Vector2(245, -165), 14.0, 16, ["b/gdn_tree_a", "b/arq_shelf_fallen", "b/gdn_tube", "b/arq_hourglass", "b/gdn_flower"], 2.2)
	_face("b/arq_clock", 256.0, -176.0, Vector2(245, -165))


func _ring_of(center: Vector2, radius: float, amount: int, models: Array, room: float) -> void:
	for i in amount:
		_try(models[i % models.size()], center + Vector2.from_angle(TAU * i / amount + 0.2) * (radius + _rng.randf_range(0.0, 3.0)), center, room, 0.6)


# --- Ligações e vegetação --------------------------------------------------------------------


func _roadsides() -> void:
	_begin("Trilhas")
	const BESIDE := {
		"foundry": ["n/rock_medium_1", "f/barrel_large", "b/fdy_gears", "n/deadtree_2"], "garden": ["b/gdn_flower", "b/gdn_tree_b", "s/crystal_teal", "n/fern_1"],
		"archive": ["b/arq_books", "b/arq_hourglass", "s/crystal_violet", "n/rock_medium_1"], "crater": ["b/mer_shard", "s/crystal_violet"],
		"waste": ["n/rock_medium_1", "b/mer_shard", "f/crate4", "n/deadtree_1", "b/ves_barricade", "n/rock_medium_2"], "city": ["f/crate4", "p/crate_metal", "f/barrel_large", "p/bag"],
	}
	for road in _roads:
		var travelled := 8.0
		var side := 1.0
		for i in road.size() - 1:
			var direction := (road[i + 1] - road[i]).normalized()
			var length := road[i].distance_to(road[i + 1])
			var step := 0.0
			while step < length:
				var point := road[i] + direction * step
				var spot := point + direction.orthogonal() * side * 4.0
				if travelled >= 21.0 and point.distance_to(CITY) > 72.0 and _is_free(spot, 0.4, 0.3):
					_face("b/ves_lamp", spot.x, spot.y, point)
					travelled = 0.0
					side = -side
				elif _rng.randf() < 0.3:
					var beside := point - direction.orthogonal() * side * _rng.randf_range(5.0, 8.0)
					_try(_pick(BESIDE[_biome(beside)]), beside, point, 1.4)
				step += 2.0
				travelled += 2.0


## O que há nas encostas: cada bioma transborda para a montanha em volta dele.
func _forest() -> void:
	_begin("Encostas")
	const SLOPES := {
		"foundry": ["n/deadtree_1", "n/deadtree_2", "b/fdy_chimney", "n/rock_medium_1", "b/fdy_gears"],
		"garden": ["b/gdn_tree_a", "b/gdn_tree_a", "b/gdn_tree_b", "s/crystal_teal"],
		"archive": ["b/arq_shelf", "b/arq_shelf_fallen", "b/mer_shard", "n/deadtree_1"],
		"crater": ["b/mer_shard", "b/mer_rib", "n/rock_medium_3"],
		"waste": ["n/deadtree_1", "n/deadtree_2", "b/mer_shard", "b/ves_wall_rubble", "n/rock_medium_1", "n/deadtree_1"],
		"city": ["b/ves_barricade", "f/crate4"],
	}
	var planted := 0
	for i in 16000:
		if planted >= 420:
			break
		var spot := Vector2(_rng.randf_range(-436, 436), _rng.randf_range(-436, 436))
		var distance := _distance_to_open(spot)
		if distance < 1.5 or distance > 17.0 or _slope(spot) > 0.95 or not _is_free(spot, 2.6, 2.4):
			continue
		var model := _pick(SLOPES[_biome(spot)])
		_put(model, spot.x, spot.y, _turn(), -0.3, _rng.randf_range(0.9, 1.4) if model.contains("tree") or model.contains("rock") else 1.0)
		planted += 1


func _fill_gaps() -> void:
	_begin("Preenchimento")
	const FILL := {
		"foundry": ["n/rock_medium_1", "f/barrel_large", "n/rock_medium_3"], "garden": ["b/gdn_flower", "s/crystal_teal", "b/gdn_tree_b"],
		"archive": ["b/arq_books", "n/rock_medium_1", "s/crystal_violet"], "crater": ["b/mer_shard", "s/crystal_violet"], "waste": ["n/rock_medium_1", "b/mer_shard", "n/deadtree_1"],
		"city": ["f/crate4", "p/crate_metal", "f/barrel_large", "p/bag"],
	}
	for x in range(4 - half_size, half_size - 3, 4):
		for z in range(4 - half_size, half_size - 3, 4):
			var spot := Vector2(x, z)
			if _distance_to_open(spot) > 25.0 or _slope(spot) > 1.0 or _nearest_item(spot) < FILL_DISTANCE:
				continue
			for attempt in 12:
				var near := spot + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, 5.0)
				if _is_free(near, 1.0, 0.5):
					_put(_pick(FILL[_biome(near)]), near.x, near.y, _turn(), -0.05, _rng.randf_range(0.8, 1.1))
					break


func _undergrowth() -> void:
	_begin("Clareiras")
	const LOW := {
		"foundry": ["n/rock_medium_2", "n/rock_medium_1"], "garden": ["n/fern_1", "s/glow_mushrooms_teal", "s/crystal_teal"], "archive": ["n/rock_medium_2", "p/book_stack_1"],
		"crater": ["s/crystal_violet", "n/rock_medium_2"], "waste": ["n/rock_medium_2", "n/rock_medium_3", "n/plant_1_big"],
		"city": ["p/vase_rubble_medium", "p/bag", "p/bucket_metal"],
	}
	for i in 9000:
		if _area.get_child_count() >= 420:
			break
		var spot := Vector2(_rng.randf_range(-430, 430), _rng.randf_range(-430, 430))
		if _distance_to_open(spot) > 5.0 or not _is_free(spot, 1.3, 1.2):
			continue
		_put(_pick(LOW[_biome(spot)]), spot.x, spot.y, _turn(), -0.08, _rng.randf_range(0.5, 1.0))
