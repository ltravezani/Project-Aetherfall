extends "res://tools/gerar_cenario_sylvara.gd"
## Distribui Altacopa, os quatro terraços do norte e o sul sem luz por Ysmerel, e salva em
## scenes/world/ysmerel_dressing.tscn. Rode depois de gerar_terreno_ysmerel.gd e gerar_construcoes_ysmerel.gd:
##
##   godot --headless --path godot_project --script res://tools/gerar_cenario_ysmerel.gd
##
## ATENÇÃO: rodar de novo apaga mudanças feitas à mão nessa cena.

const TERRAIN := preload("res://tools/gerar_terreno_ysmerel.gd")
const LAYOUT := preload("res://scripts/world/ysmerel_layout.gd")
const CITY := LAYOUT.CITY
## Peças que os moradores usam ganham o nome que village_life.gd procura.
const USED_AS := {"b/ysm_bench": "bench", "b/ysm_stall": "stall", "b/ysm_shop": "stall_shop", "b/ysm_bed": "flower_bed", "b/ysm_planter": "flower_pot", "b/smb_fire": "brazier"}


func _init() -> void:
	output = "res://scenes/world/ysmerel_dressing.tscn"
	terrain_directory = "res://scenes/world/ysmerel_terrain"
	map_id = "ysmerel_realm"
	half_size = 384
	plaza_clearance = 0.0


func _read_layout() -> void:
	_flats = TERRAIN.AREAS
	for path: Array in TERRAIN.TRAILS:
		_roads.append(PackedVector2Array(path.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.y))))
	_reserve_map_points()
	for map: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/maps.json"))["data"]:
		if map["id"] != map_id:
			continue
		for pastime: Dictionary in map["pastimes"]:
			_keep_clear.append(Vector3(pastime["pos"][0], pastime["pos"][2], {"dance": 6.0, "bed": 3.4, "well": 3.4, "gift": 2.6}.get(pastime["kind"], 2.2)))
		for event: Dictionary in map["events"]:
			_keep_clear.append(Vector3(event["pos"][0], event["pos"][2], 12.0))
		for escort: Dictionary in map["escorts"]:
			for step: Array in escort["route"]:
				_keep_clear.append(Vector3(step[0], step[1], 3.4))
	var life: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/village_life.json"))["data"][map_id]
	for villager: Dictionary in life["villagers"]:
		for stop: Dictionary in villager.get("stops", []):
			_keep_clear.append(Vector3(stop["at"][0], stop["at"][1], 1.1))
	# A arena do Othrael e a frente dos dois portais.
	_keep_clear.append(Vector3(LAYOUT.GLADE.x, LAYOUT.GLADE.y, 30.0))
	_keep_clear.append(Vector3(-285, 91, 9.0))
	_keep_clear.append(Vector3(0, 335, 8.0))
	_keep_clear.append(Vector3(18.6, -128.6, 2.6))
	for z: float in [-200.0, -207.0, -214.0]:
		_keep_clear.append(Vector3(0, z, 7.6))
	# Os alvos do campo de tiro abrem em leque para leste.
	for i in 7:
		var way := Vector2.from_angle(lerpf(-0.95, 0.95, i / 6.0))
		for far: float in [6.0, 11.0, 16.0]:
			_keep_clear.append(Vector3(168 + way.x * far, -140 + way.y * far, 1.6))


func _is_free(spot: Vector2, radius: float, road_margin: float) -> bool:
	for place in _keep_clear:
		if spot.distance_to(Vector2(place.x, place.y)) < place.z + radius:
			return false
	for item in _taken:
		if spot.distance_to(Vector2(item.x, item.y)) < item.z + radius:
			return false
	if _wet(spot, radius):
		return false
	return _line_distance(_roads, spot) > 2.4 + radius + road_margin


func _wet(spot: Vector2, margin: float) -> bool:
	if LAYOUT.river_distance(spot) < LAYOUT.RIVER_HALF_WIDTH + 1.6 + margin * 0.6:
		return true
	for pool in LAYOUT.POOLS:
		if spot.distance_to(Vector2(pool.x, pool.y)) < pool.z + 0.8 + margin * 0.6:
			return true
	return false


func _put(model: String, x: float, z: float, yaw := 0.0, y := 0.0, size := 1.0) -> Node3D:
	var node := super(model, x, z, yaw, y, size)
	if USED_AS.has(model):
		node.name = USED_AS[model]
	return node


## Raio no chão: nas casas e nas árvores, sem contar a beirada do telhado e a copa.
func _radius(model: String, node: Node3D) -> float:
	const KNOWN := {
		"b/ysm_house_a": 4.4, "b/ysm_house_b": 4.6, "b/ysm_house_c": 6.6, "b/ysm_tree_house": 4.4, "b/ysm_forge": 5.4, "b/ysm_shop": 3.6, "b/ysm_loom": 3.9, "b/ysm_archive": 5.5, "b/ysm_fountain": 5.6,
		"b/ysm_arch": 1.0, "b/ysm_lamp": 0.6, "b/ysm_garland": 0.6, "b/ysm_tree_a": 1.5, "b/ysm_tree_b": 1.4, "b/ysm_tree_c": 1.4, "b/ysm_sapling": 0.9, "b/ysm_bed": 1.9, "b/ysm_planter": 0.7, "b/ysm_bench": 1.1,
		"b/ysm_stall": 1.8, "b/ysm_cascade": 5.0, "b/ysm_pavilion": 4.0, "b/ysm_statue": 1.4, "b/ysm_tower": 2.6, "b/ysm_fence": 2.2, "b/ysm_tent": 2.6, "b/ysm_crown": 14.0, "b/ysm_pier": 1.0, "b/ysm_reeds": 1.0, "b/ysm_workshop": 5.6,
		"b/brk_tree_a": 1.9, "b/brk_tree_b": 1.8, "b/brk_thorns": 1.8, "b/brk_glass": 1.0, "b/smb_tent": 2.6, "b/smb_hall": 5.6, "b/smb_banner": 0.7, "b/smb_fire": 1.3, "b/smb_barricade": 2.4, "b/smb_cache": 1.4,
		"b/rui_arch": 3.8, "b/rui_column": 2.0, "b/rui_wall": 3.4, "b/rui_house": 3.8, "b/rui_lamp": 0.6, "b/ith_tower": 3.4, "b/ith_wall": 4.6, "b/ith_keep": 15.0,
	}
	return KNOWN[model] if KNOWN.has(model) else super(model, node)


func _compose() -> void:
	_city()
	_crown_tree()
	_gardens()
	_terrace()
	_meadow()
	_lake()
	_bridge_heads()
	_outpost()
	_arrival()
	_camp_starless()
	_pitch_wood()
	_bog()
	_glade()
	_watch()
	_castle_gate()
	_lost_town()
	_roadsides()
	_riverside()
	_forest()
	_fill_gaps()
	_undergrowth()


func _pick(models: Array) -> String:
	return models[_rng.randi() % models.size()]


## Coloca só se couber; devolve se colocou.
func _try(model: String, spot: Vector2, target: Vector2, room: float, road_margin := 0.4) -> bool:
	if not _is_free(spot, room, road_margin):
		return false
	_face(model, spot.x, spot.y, target)
	return true


func _ring_of(center: Vector2, radius: float, amount: int, models: Array, room: float, start := 0.2) -> void:
	for i in amount:
		_try(models[i % models.size()], center + Vector2.from_angle(TAU * i / amount + start) * (radius + _rng.randf_range(0.0, 2.0)), center, room, 0.6)


## Nome do lugar em volta de um ponto.
func _biome(spot: Vector2) -> String:
	if LAYOUT.is_north(spot):
		if spot.distance_to(CITY) < 70.0:
			return "city"
		if spot.distance_to(LAYOUT.GARDENS) < 52.0:
			return "gardens"
		return "lake" if spot.distance_to(LAYOUT.LAKE) < 60.0 else "north"
	for place: Array in [[LAYOUT.CAMP, 78.0, "camp"], [LAYOUT.PITCH, 84.0, "pitch"], [LAYOUT.BOG, 50.0, "bog"], [LAYOUT.GLADE, 56.0, "glade"], [LAYOUT.GATE, 60.0, "gate"]]:
		if spot.distance_to(place[0]) < place[1]:
			return place[2]
	return "south"


# --- Altacopa --------------------------------------------------------------------------------


func _city() -> void:
	_begin("Altacopa")
	_put("b/ysm_fountain", CITY.x, CITY.y)
	# Forja de Orvalho.
	_face("b/ysm_forge", 45.4, -164.6, Vector2(37, -160))
	_put("p/weaponstand", 40.4, -154.6, 210)
	_put("b/ysm_planter", 34.0, -165.4)
	# Rua das Pétalas: perfumista, florista, padeiro e o guardião das raízes.
	_face("b/ysm_shop", -39.8, -145.4, Vector2(-31, -151.4))
	_face("b/ysm_stall", -22.4, -155.8, Vector2(-25, -150))
	_put("b/ysm_bed", -33.6, -160.0, 70)
	_put("b/ysm_planter", -18.4, -149.8)
	_face("b/ysm_stall", 30.4, -147.4, Vector2(26, -148))
	_face("b/ysm_stall", 36.0, -150.4, Vector2(32, -151))
	_put("p/barrel_apples", 31.2, -143.4)
	_put("p/farmcrate_apple", 23.2, -152.0, 30)
	_face("b/ysm_tree_house", 30.6, -123.6, Vector2(22, -131))
	_put("p/chest_wood", 25.4, -128.2, 215)
	# Tear de Luar e Arquivo Vivo.
	_face("b/ysm_loom", -42.6, -187.2, Vector2(-34, -181))
	_face("b/ysm_archive", 41.8, -196.0, Vector2(33, -187))
	_put("p/book_stack_1", 35.4, -194.6)
	_put("p/book_stack_2", 41.4, -188.8, 40)
	# Bancos: cada um perto da parada de quem gosta de sentar.
	for bench: Array in [[Vector2(-6.4, -150.2), Vector2(-6, -156)], [Vector2(4.4, -186.0), Vector2(4, -180)], [Vector2(-10.4, -176.0), Vector2(-6, -171)], [Vector2(-17.6, -197.6), Vector2(-12, -192)], [Vector2(-9.8, -129.0), Vector2(-4, -127)], [Vector2(-26.0, -183.2), Vector2(-20, -184)],
			[Vector2(14.6, -167.0), CITY], [Vector2(9.4, -157.2), CITY], [Vector2(-12.0, -162.6), CITY], [Vector2(12.0, -186.4), CITY]]:
		_face("b/ysm_bench", bench[0].x, bench[0].y, bench[1])
	# Baldes e carrinhos de quem trabalha na praça.
	_put("p/bucket_wooden_1", -10.4, -113.6)
	_put("p/bucket_wooden_1", -13.8, -141.4)
	_put("p/table_large", -23.8, -139.2, 40)
	# As saídas da cidade: arcos de árvore, torres e cordões de lanternas.
	_put("b/ysm_arch", 0.0, -114.6)
	_put("b/ysm_arch", -57.0, -162.2, 96)
	_put("b/ysm_arch", 57.0, -162.2, -96)
	_put("b/ysm_tower", -13.4, -108.6, 20)
	_put("b/ysm_tower", 13.4, -108.6, -20)
	for z: float in [-121.0, -130.0, -139.0]:
		_put("b/ysm_garland", 0.0, z)
	for side: float in [-1.0, 1.0]:
		for x: float in [30.0, 41.0, 51.0]:
			_put("b/ysm_garland", side * x, -168.0 + x * 0.1, 90.0 + side * 6.0)
	# Cordões em volta da praça, de poste em poste.
	for i in 8:
		var way := Vector2.from_angle(TAU * (i + 0.5) / 8.0)
		var spot := CITY + way * 20.6
		if _is_free(spot + way.orthogonal() * 4.6, 0.5, 0.0) and _is_free(spot - way.orthogonal() * 4.6, 0.5, 0.0):
			_face("b/ysm_garland", spot.x, spot.y, CITY)
	for i in 12:
		var spot := CITY + Vector2.from_angle(TAU * (i + 0.25) / 12.0) * 9.0
		_try("b/ysm_planter", spot, CITY, 0.7)
	for i in 14:
		_try(["b/ysm_sapling", "b/ysm_bed", "b/ysm_sapling", "b/ysm_statue"][i % 4], CITY + Vector2.from_angle(TAU * i / 14.0 + 0.1) * 25.0, CITY, 1.6)
	# Casas: a de fora em volta da cidade inteira, a de dentro nos vãos entre as ruas.
	const HOUSES := ["b/ysm_house_a", "b/ysm_house_b", "b/ysm_house_c", "b/ysm_house_b", "b/ysm_tree_house", "b/ysm_house_a"]
	for i in 26:
		var spot := CITY + Vector2.from_angle(TAU * i / 26.0 + 0.09) * (53.5 + 2.4 * (i % 3))
		if spot.distance_to(LAYOUT.CROWN) > 30.0:
			var model: String = HOUSES[i % HOUSES.size()]
			_try(model, spot, CITY + (spot - CITY) * 0.6, 6.4 if model.ends_with("house_c") else 4.6, 0.8)
	for i in 18:
		var spot := CITY + Vector2.from_angle(TAU * i / 18.0 + 0.17) * (37.0 + 2.0 * (i % 2))
		_try(["b/ysm_house_b", "b/ysm_house_a", "b/ysm_tree_house"][i % 3], spot, CITY, 4.6, 0.8)
	# Quintais e cantos entre as casas.
	const CORNERS := [
		["b/ysm_stall", ["p/barrel_apples", "p/bag", "p/farmcrate_carrot"]], ["p/table_large", ["p/chair_1", "p/stool", "b/ysm_planter"]], ["b/ysm_bed", ["b/ysm_planter", "p/bucket_metal", "n/flower_3_group"]],
		["b/ysm_tree_b", ["b/ysm_bench", "n/flower_3_group"]], ["b/ysm_tree_a", ["n/bush_common_flowers", "n/fern_1", "b/ysm_planter"]], ["b/ysm_statue", ["b/ysm_bed", "b/ysm_planter"]], ["b/ysm_tree_c", ["n/bush_common_flowers", "p/bucket_wooden_1"]],
	]
	var corners := 0
	for i in 900:
		if corners >= 44:
			break
		var spot := CITY + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(26.0, 63.0)
		if not _is_free(spot, 2.4, 0.5) or spot.distance_to(LAYOUT.CROWN) < 24.0:
			continue
		var corner: Array = CORNERS[corners % CORNERS.size()]
		_face(corner[0], spot.x, spot.y, CITY)
		for k in corner[1].size():
			var beside := spot + Vector2.from_angle(TAU * k / corner[1].size() + _rng.randf() * 0.8) * _rng.randf_range(2.2, 3.1)
			if _is_free(beside, 0.5, 0.0):
				_face(corner[1][k], beside.x, beside.y, spot)
		corners += 1
	for i in 260:
		_try(_pick(["b/ysm_lamp", "b/ysm_planter", "n/bush_common_flowers", "n/flower_3_group", "n/flower_4_group", "b/ysm_bed"]), CITY + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(15.0, 64.0), CITY, 1.0)
	_signpost(5.0, -103.0, "Altacopa  ↑", -0.2)
	_signpost(-27.6, -166.6, "Jardins do Orvalho  ←", 0.6)
	_signpost(27.0, -170.6, "Terraço dos Artesãos  →", -0.6)
	_signpost(-37.0, -204.0, "Prado dos Cervos  ↑", 0.4)
	_signpost(37.0, -207.0, "Lago das Lanternas  ↑", -0.4)


func _crown_tree() -> void:
	_begin("ArvoreCoroa")
	_put("b/ysm_crown", 0.0, -231.0)
	for side: float in [-1.0, 1.0]:
		for i in 4:
			_put("b/ysm_lamp", side * 8.6, -196.0 - i * 5.4, -90.0 * side)
		_put("b/ysm_statue", side * 13.0, -203.0, 0)
		_try("b/ysm_tree_b", Vector2(side * 21.0, -209.0), CITY, 1.4)
	for i in 40:
		var spot := LAYOUT.CROWN + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(16.0, 32.0)
		_try(_pick(["b/ysm_tree_a", "b/ysm_tree_c", "b/ysm_bed", "n/fern_1", "b/ysm_sapling", "n/bush_common_flowers"]), spot, LAYOUT.CROWN, 1.7)


# --- Os quatro terraços ----------------------------------------------------------------------


func _gardens() -> void:
	_begin("Jardins")
	var center := LAYOUT.GARDENS
	_put("b/ysm_cascade", -147.0, -184.0)
	_face("b/ysm_pavilion", -131.0, -168.0, center)
	_face("b/ysm_house_a", -179.0, -167.0, center)
	_face("b/ysm_house_b", -122.0, -132.0, center)
	_face("b/ysm_tree_house", -182.0, -142.0, center)
	_put("b/ysm_bed", -163.4, -148.4, 30)
	_put("b/ysm_bed", -172.4, -145.4, 80)
	_put("p/bucket_wooden_1", -157.6, -162.0)
	for ring: Array in [[9.5, 12], [15.5, 16], [21.5, 22], [28.0, 26]]:
		for i: int in ring[1]:
			var spot: Vector2 = center + Vector2.from_angle(TAU * i / ring[1] + ring[0]) * ring[0]
			_try(["b/ysm_bed", "b/ysm_planter", "b/ysm_bed", "b/ysm_sapling"][i % 4] if ring[0] < 25.0 else ["b/ysm_tree_b", "b/ysm_bench", "b/ysm_bed"][i % 3], spot, center, 1.5)
	_ring_of(center, 34.0, 24, ["b/ysm_tree_b", "b/ysm_tree_a", "b/ysm_statue", "b/ysm_tree_b", "b/ysm_lamp"], 1.7)


func _terrace() -> void:
	_begin("Terraco")
	var center := LAYOUT.TERRACE
	_face("b/ysm_workshop", 130.0, -168.0, Vector2(138, -157))
	_put("p/anvil_log", 145.8, -171.4, 30)
	_put("p/workbench", 151.6, -163.8, 160)
	_face("b/ysm_shop", 149.0, -178.6, Vector2(148, -168))
	_put("p/workbench", 165.6, -166.0, 210)
	_put("p/crate_wooden", 157.6, -158.0, 20)
	_put("p/crate_wooden", 170.4, -158.0, 50)
	_put("b/ysm_bed", 171.0, -154.0, 90)
	_face("b/ysm_house_b", 180.0, -166.0, center)
	_face("b/ysm_house_a", 124.0, -134.0, center)
	_put("p/dummy", 170.4, -116.4, 200)
	_put("p/dummy", 164.8, -114.4, 180)
	_put("p/weaponstand", 155.0, -127.6, 130)
	_ring_of(center, 20.0, 16, ["b/ysm_lamp", "p/barrel", "b/ysm_planter", "p/crate_metal"], 1.0)
	_ring_of(center, 29.0, 20, ["b/ysm_house_a", "b/ysm_stall", "b/ysm_tree_c", "b/ysm_lamp", "b/ysm_house_b"], 3.4)
	_ring_of(center, 36.0, 24, ["b/ysm_tree_c", "b/ysm_fence", "b/ysm_tree_a", "b/ysm_statue"], 2.2)
	for i in 60:
		_try(_pick(["p/crate_wooden", "p/crate_metal", "p/barrel", "b/ysm_planter", "n/bush_common_flowers", "p/bag"]), center + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(11.0, 38.0), center, 0.9)


func _meadow() -> void:
	_begin("Prado")
	var center := LAYOUT.MEADOW
	_face("b/ysm_house_c", -116.6, -264.0, Vector2(-128, -273))
	_face("b/ysm_house_a", -181.0, -302.0, center)
	_put("p/farmcrate_apple", -136.4, -274.4, 20)
	_put("p/barrel_apples", -139.8, -274.0)
	_put("p/barrel", -147.8, -295.4)
	_put("p/farmcrate_apple", -161.6, -289.6, 60)
	_put("p/farmcrate_empty", -127.0, -267.6, 30)
	_put("p/bucket_metal", -124.8, -274.6)
	for i in 38:
		var way := Vector2.from_angle(TAU * i / 38.0)
		var spot := center + way * 35.5
		if i % 6 != 5:
			_try("b/ysm_fence", spot, spot + way * 4.0, 1.6, 1.4)
	_ring_of(center, 26.0, 14, ["b/ysm_tree_c", "b/ysm_bench", "n/bush_common_flowers", "b/ysm_tree_a"], 1.8)
	_ring_of(center, 40.0, 26, ["b/ysm_tree_a", "b/ysm_tree_c"], 1.8)
	for i in 90:
		_try(_pick(["n/flower_3_group", "n/flower_4_group", "n/fern_1", "n/bush_common_flowers"]), center + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(12.0, 38.0), center, 1.2)


func _lake() -> void:
	_begin("Lago")
	var center := LAYOUT.LAKE
	var pool := LAYOUT.POOLS[0]
	# O cais sai da margem e entra na água na direção do aterro.
	var way := LAYOUT.PIER[1] - LAYOUT.PIER[0]
	var pier := _put("b/ysm_pier", LAYOUT.PIER[0].x, LAYOUT.PIER[0].y, rad_to_deg(atan2(-way.x, -way.y)))
	pier.position.y = LAYOUT.PIER_TOP - 0.56
	_face("b/ysm_pavilion", 122.0, -262.0, Vector2(134, -272))
	_face("b/ysm_house_b", 176.0, -258.0, Vector2(164, -264))
	_face("b/ysm_tree_house", 118.0, -300.0, center)
	for i in 30:
		var angle := TAU * i / 30.0
		var out := Vector2.from_angle(angle)
		var spot := Vector2(pool.x, pool.y) + out * (pool.z - 0.4)
		if spot.distance_to(LAYOUT.PIER[0]) > 7.0:
			var reeds := _put("b/ysm_reeds", spot.x, spot.y, _turn())
			reeds.position.y = pool.w - 0.02
			_taken.pop_back()
	_ring_of(Vector2(pool.x, pool.y), pool.z + 5.0, 22, ["b/ysm_lamp", "b/ysm_tree_b", "b/ysm_bench", "n/rock_medium_1", "b/ysm_tree_a"], 1.5)
	_ring_of(Vector2(pool.x, pool.y), pool.z + 11.0, 20, ["b/ysm_tree_a", "b/ysm_tree_b", "b/ysm_bed"], 1.8)
	# A queda que leva as luzes, na outra margem.
	_face("b/ysm_cascade", 170.0, -324.0, Vector2(162, -300))


## As duas cabeceiras da ponte e os mirantes do rio.
func _bridge_heads() -> void:
	_begin("Ponte")
	for side: float in [-1.0, 1.0]:
		_put("b/ysm_tower", side * 10.0, -9.0, -side * 20.0)
		_put("b/ysm_lamp", side * 5.4, 0.6, -90.0 * side)
		_put("b/rui_lamp", side * 5.6, 47.0, -90.0 * side)
		_put("b/rui_wall", side * 12.0, 54.0, -side * 12.0)
		_put("b/ysm_statue", side * 7.4, 58.6, 180)
		_face("b/ysm_pavilion", side * 66.0, -52.0 + side * 1.0, Vector2(side * 58.0, -40.0))
		_ring_of(Vector2(side * 59.0, -45.0), 12.0, 10, ["b/ysm_tree_b", "b/ysm_bench", "b/ysm_bed", "b/ysm_tree_a", "b/ysm_lamp"], 1.6)
	_put("b/smb_barricade", -8.6, 62.4, 190)
	_put("b/ysm_arch", 0.0, -22.0)
	_signpost(4.8, 60.4, "Ponte da Alvorada  ↑", -0.2)
	_signpost(5.4, -16.0, "Posto da Raiz  ↓", -0.2)


# --- O sul: aliados e chegada ----------------------------------------------------------------


func _outpost() -> void:
	_begin("PostoDaRaiz")
	var center := LAYOUT.OUTPOST
	for tent: Array in [[Vector2(-20.0, 142.0), Vector2(-12, 144)], [Vector2(-21.0, 163.4), Vector2(-15, 157)], [Vector2(18.6, 142.0), Vector2(10, 146)], [Vector2(22.0, 160.0), Vector2(16, 155)], [Vector2(-9.0, 131.0), Vector2(-8, 140)]]:
		_face("b/ysm_tent", tent[0].x, tent[0].y, tent[1])
	_face("b/ysm_tower", 11.0, 134.0, center)
	_put("s/fire", -21.0, 153.4)
	_put("s/fire", 21.0, 151.8)
	for fire: Vector2 in [Vector2(-21.0, 153.4), Vector2(21.0, 151.8)]:
		for i in 5:
			var seat := fire + Vector2.from_angle(TAU * i / 5.0 + 0.9) * 2.4
			if _is_free(seat, 0.4, 0.0):
				_put(_pick(["p/stool", "p/bag", "p/barrel"]), seat.x, seat.y, _turn())
	_put("b/ysm_statue", 9.6, 157.6, 200)
	_put("p/dummy", -24.6, 171.4, 140)
	_put("p/dummy", -20.4, 174.0, 170)
	_put("p/table_large", 12.4, 145.0, 30)
	_put("p/scroll_1", 12.4, 145.0, 60, 0.84)
	_put("p/potion_2", -14.6, 139.8, 0, 0.0)
	_put("p/crate_wooden", -15.4, 140.0, 20)
	_put("p/weaponstand", 5.6, 160.4, 200)
	for i in 30:
		var way := Vector2.from_angle(TAU * i / 30.0)
		var spot := center + way * 29.0
		_try("b/ysm_fence" if i % 5 != 2 else "b/ysm_lamp", spot, spot + way * 4.0, 1.5, 1.2)
	_ring_of(center, 33.5, 14, ["b/brk_thorns", "b/rui_wall", "b/brk_tree_b", "b/smb_barricade"], 2.4)
	for i in 40:
		_try(_pick(["b/ysm_planter", "p/crate_wooden", "b/ysm_lamp", "p/bag", "p/barrel"]), center + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(10.0, 27.0), center, 1.0)
	_signpost(5.0, 118.0, "Altacopa  ↑", -0.2)
	_signpost(-30.0, 141.4, "Portão de Ithravel  ←", 0.4)
	_signpost(31.0, 139.0, "Clareira Oca  →", -0.4)


func _arrival() -> void:
	_begin("Chegada")
	var center := LAYOUT.ARRIVAL
	_ring_of(center, 15.0, 16, ["b/rui_column", "b/brk_thorns", "b/rui_lamp", "b/brk_glass"], 1.6)
	_put("b/rui_arch", 0.0, 314.6, 0)
	_ring_of(center, 23.0, 22, ["b/brk_tree_a", "b/rui_wall", "b/brk_tree_b", "b/brk_glass"], 2.0)
	_signpost(5.6, 322.0, "Posto da Raiz  ↑", -0.3)


# --- O sul: Semluz ---------------------------------------------------------------------------


func _camp_starless() -> void:
	_begin("SemEstrelas")
	var center := LAYOUT.CAMP
	_face("b/smb_hall", -204.0, 200.0, Vector2(-190, 213))
	for fire: Vector2 in [Vector2(-186, 204), Vector2(-206, 232), Vector2(-164, 236), Vector2(-226, 212), Vector2(-160, 196), Vector2(-196, 256)]:
		_put("b/smb_fire", fire.x, fire.y)
		for i in 5:
			var spot := fire + Vector2.from_angle(TAU * i / 5.0 + _rng.randf() * 0.4) * _rng.randf_range(7.0, 8.4)
			_try("b/smb_tent" if i != 3 else "b/smb_cache", spot, fire, 2.6, 0.8)
	for i in 26:
		var way := Vector2.from_angle(TAU * i / 26.0)
		var spot := center + way * 55.0
		_try("b/smb_barricade", spot, spot + way * 5.0, 2.2, 2.4)
	_ring_of(center, 59.0, 20, ["b/brk_tree_a", "b/smb_banner", "b/brk_glass", "b/brk_thorns"], 1.8)
	for banner: Vector2 in [Vector2(-142.0, 214.4), Vector2(-142.0, 225.6), Vector2(-149.0, 233.0), Vector2(-144.0, 246.0), Vector2(-219.0, 180.0), Vector2(-208.0, 191.0)]:
		_try("b/smb_banner", banner, center, 0.7, 0.2)
	for i in 110:
		_try(_pick(["b/smb_cache", "b/brk_glass", "b/smb_banner", "b/rui_column", "n/rock_medium_1", "b/rui_wall"]), center + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(12.0, 52.0), center, 2.0, 0.8)
	# O campo dos desertores.
	var field := Vector2(-62, 262)
	for i in 5:
		_try("b/smb_tent", field + Vector2.from_angle(TAU * i / 5.0 + 0.7) * 13.0, field, 2.6)
	_put("b/smb_fire", -66.0, 268.6)
	_ring_of(field, 22.0, 14, ["b/brk_tree_a", "b/smb_cache", "b/brk_glass", "b/rui_wall"], 2.2)
	# A subida para o castelo.
	_ring_of(Vector2(-232, 146), 17.0, 14, ["b/smb_barricade", "b/smb_tent", "b/brk_glass", "b/smb_banner"], 2.4)


func _pitch_wood() -> void:
	_begin("Breu")
	var center := LAYOUT.PITCH
	_ring_of(Vector2(150, 252), 13.0, 10, ["b/brk_tree_a", "s/glow_mushrooms_violet"], 1.6)
	for i in 420:
		var spot := center + Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * 62.0
		_try(_pick(["b/brk_tree_a", "b/brk_tree_b", "b/brk_tree_a", "b/brk_thorns", "b/brk_glass", "s/glow_mushrooms_violet", "n/deadtree_2"]), spot, center, 2.9, 1.0)
	# Os cães rondam em volta do que sobrou de um celeiro.
	var field := Vector2(58, 276)
	_face("b/rui_house", 70.0, 289.0, field)
	_ring_of(field, 20.0, 14, ["b/brk_tree_b", "b/rui_wall", "b/brk_thorns", "b/rui_column"], 2.4)
	_ring_of(Vector2(248, 164), 16.0, 12, ["b/brk_tree_a", "b/brk_thorns", "b/rui_column", "b/brk_tree_b"], 2.2)


func _bog() -> void:
	_begin("Charco")
	var center := LAYOUT.BOG
	for k in range(1, LAYOUT.POOLS.size()):
		var pool := LAYOUT.POOLS[k]
		for i in 9:
			var spot := Vector2(pool.x, pool.y) + Vector2.from_angle(TAU * i / 9.0 + k) * (pool.z - 0.3)
			var reeds := _put("b/ysm_reeds" if i % 3 != 0 else "s/glow_mushrooms_teal", spot.x, spot.y, _turn())
			if i % 3 != 0:
				reeds.position.y = pool.w - 0.02
			_taken.pop_back()
	_ring_of(center, 31.0, 22, ["b/brk_tree_b", "s/glow_mushrooms_teal", "b/rui_lamp", "b/brk_thorns"], 1.8)
	for i in 90:
		_try(_pick(["s/glow_mushrooms_teal", "n/fern_1", "b/brk_tree_b", "b/brk_glass", "n/plant_1_big", "s/glow_mushrooms_violet"]), center + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(6.0, 38.0), center, 1.9)


func _glade() -> void:
	_begin("ClareiraOca")
	var center := LAYOUT.GLADE
	for i in 26:
		var spot := center + Vector2.from_angle(TAU * i / 26.0) * 33.5
		_try(["b/brk_tree_a", "b/brk_thorns", "b/brk_tree_b"][i % 3], spot, center, 1.9, 1.6)
	_ring_of(center, 39.0, 22, ["b/brk_tree_a", "b/rui_column", "b/brk_glass"], 2.0)
	_face("b/rui_arch", 263.6, 131.0, Vector2(248, 160))


func _watch() -> void:
	_begin("VigiaDaLua")
	var center := LAYOUT.WATCH
	_ring_of(center, 15.0, 12, ["b/rui_column", "b/rui_lamp", "b/rui_column", "b/brk_glass"], 1.6)
	_ring_of(center, 21.0, 14, ["b/rui_wall", "b/brk_tree_b", "b/rui_arch", "b/smb_barricade"], 2.8)


func _castle_gate() -> void:
	_begin("Ithravel")
	_put("b/ith_keep", -285.0, 50.0)
	for side: float in [-1.0, 1.0]:
		_put("b/ith_tower", -285.0 + side * 10.6, 73.0)
		_put("b/ith_wall", -285.0 + side * 18.8, 72.0, -side * 4.0)
		_put("b/ith_wall", -285.0 + side * 28.4, 74.6, -side * 20.0)
		_put("b/rui_lamp", -285.0 + side * 8.4, 90.0, -90.0 * side)
		_put("b/smb_banner", -285.0 + side * 6.8, 82.0)
		_put("b/rui_arch", -285.0 + side * 21.0, 92.0, side * 40.0)
	_ring_of(LAYOUT.GATE, 24.0, 18, ["b/brk_glass", "b/rui_column", "b/brk_thorns", "b/rui_wall"], 2.2)
	_ring_of(LAYOUT.GATE, 31.0, 18, ["b/brk_tree_a", "b/rui_house", "b/brk_tree_b"], 3.0)


## O sul também era Altacopa: casas iguais às do norte, ao longo da estrada, um século depois.
func _lost_town() -> void:
	_begin("CidadePerdida")
	for side: float in [-1.0, 1.0]:
		for z: float in [200.0, 228.0, 252.0, 296.0]:
			for away: float in [12.0, 24.0, 36.0]:
				var spot := Vector2(side * away + _rng.randf_range(-2.0, 2.0), z + _rng.randf_range(-4.0, 4.0))
				if _slope(spot) < 0.7:
					_try("b/rui_house" if _rng.randf() < 0.7 else "b/rui_wall", spot, Vector2(0, z), 3.9, 0.8)
		for z: float in [78.0, 96.0]:
			_try("b/rui_house", Vector2(side * 13.0, z), Vector2(0, z), 3.9, 0.8)


# --- Ligações e vegetação --------------------------------------------------------------------


func _roadsides() -> void:
	_begin("Trilhas")
	const BESIDE := {
		"city": ["b/ysm_planter", "n/flower_3_group"], "gardens": ["b/ysm_bed", "b/ysm_tree_b", "n/flower_4_group"], "lake": ["b/ysm_tree_b", "n/fern_1", "b/ysm_bench"],
		"north": ["b/ysm_tree_a", "n/bush_common_flowers", "b/ysm_bench", "b/ysm_tree_b", "n/flower_3_group", "b/ysm_statue", "b/ysm_fence"],
		"camp": ["b/smb_banner", "b/brk_glass", "b/smb_cache"], "pitch": ["b/brk_tree_a", "s/glow_mushrooms_violet", "b/brk_thorns"], "bog": ["s/glow_mushrooms_teal", "n/fern_1"], "glade": ["b/brk_thorns", "b/brk_glass"],
		"gate": ["b/rui_column", "b/brk_glass"], "south": ["b/rui_wall", "b/brk_tree_b", "b/rui_column", "b/brk_glass", "s/glow_mushrooms_violet", "b/brk_thorns"],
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
				var north := LAYOUT.is_north(point)
				var spot := point + direction.orthogonal() * side * 3.9
				if travelled >= (17.0 if north else 21.0) and _is_free(spot, 0.4, 0.3):
					_face("b/ysm_lamp" if north else "b/rui_lamp", spot.x, spot.y, point)
					travelled = 0.0
					side = -side
				elif _rng.randf() < 0.34:
					var beside := point - direction.orthogonal() * side * _rng.randf_range(5.0, 8.0)
					_try(_pick(BESIDE[_biome(beside)]), beside, point, 1.6)
				step += 2.0
				travelled += 2.0


## Juncos e pedras nas margens: verdes de um lado, vidro e raiz do outro.
func _riverside() -> void:
	_begin("Margens")
	for i in LAYOUT.RIVER.size() - 1:
		var from := LAYOUT.RIVER[i]
		var to := LAYOUT.RIVER[i + 1]
		var steps := int(from.distance_to(to) / 5.0)
		for k in steps:
			for side: float in [-1.0, 1.0]:
				var point := from.lerp(to, (k + _rng.randf()) / steps)
				var out := (to - from).normalized().orthogonal() * side
				var spot := point + out * _rng.randf_range(9.6, 12.4)
				if absf(spot.x) < 9.0 or absf(spot.x) > 372.0:
					continue
				var north := out.y < 0.0
				var model := _pick(["b/ysm_reeds", "n/rock_medium_1", "n/fern_1", "b/ysm_reeds", "n/rock_medium_2", "b/ysm_tree_b"] if north else ["n/rock_medium_1", "b/brk_glass", "b/ysm_reeds", "n/rock_medium_2", "s/glow_mushrooms_violet", "b/brk_tree_b"])
				_put(model, spot.x, spot.y, _turn(), -0.1, _rng.randf_range(0.7, 1.1))


## O que cobre as encostas de cada lado do rio.
func _forest() -> void:
	_begin("Encostas")
	const SLOPES := {
		"north": ["b/ysm_tree_a", "n/commontree_3", "b/ysm_tree_b", "n/commontree_5", "b/ysm_tree_c", "n/commontree_4"], "city": ["b/ysm_tree_a", "b/ysm_tree_c", "n/commontree_4"],
		"gardens": ["b/ysm_tree_b", "b/ysm_tree_b", "b/ysm_tree_a"], "lake": ["b/ysm_tree_a", "b/ysm_tree_b", "n/commontree_3"],
		"camp": ["b/brk_tree_a", "n/deadtree_1", "b/brk_glass"], "pitch": ["b/brk_tree_a", "b/brk_tree_b", "b/brk_tree_a"], "bog": ["b/brk_tree_b", "n/deadtree_2"], "glade": ["b/brk_tree_a", "b/brk_tree_b"],
		"gate": ["b/brk_tree_a", "b/rui_wall", "b/brk_glass"], "south": ["b/brk_tree_a", "b/brk_tree_b", "n/deadtree_1", "b/rui_house", "b/brk_tree_b", "n/rock_medium_1"],
	}
	var planted := 0
	for i in 20000:
		if planted >= 520:
			break
		var spot := Vector2(_rng.randf_range(-372, 372), _rng.randf_range(-372, 372))
		var distance := _distance_to_open(spot)
		if distance < 1.0 or distance > 18.0 or _slope(spot) > 0.95 or not _is_free(spot, 2.6, 2.4):
			continue
		var model := _pick(SLOPES[_biome(spot)])
		_put(model, spot.x, spot.y, _turn(), -0.3, _rng.randf_range(0.95, 1.35) if model.contains("tree") else 1.0)
		planted += 1


func _fill_gaps() -> void:
	_begin("Preenchimento")
	const FILL := {
		"city": ["b/ysm_planter", "n/flower_3_group", "b/ysm_bed"], "gardens": ["b/ysm_bed", "b/ysm_sapling"], "lake": ["n/bush_common_flowers", "n/rock_medium_1"], "north": ["n/bush_common_flowers", "b/ysm_sapling", "n/flower_4_group", "b/ysm_tree_b"],
		"camp": ["b/brk_glass", "n/rock_medium_1", "b/smb_cache"], "pitch": ["b/brk_tree_b", "s/glow_mushrooms_violet"], "bog": ["s/glow_mushrooms_teal", "n/fern_1"], "glade": ["b/brk_glass", "b/brk_thorns"],
		"gate": ["b/brk_glass", "b/rui_column"], "south": ["b/brk_glass", "b/rui_column", "b/brk_thorns", "n/rock_medium_1"],
	}
	for x in range(4 - half_size, half_size - 3, 4):
		for z in range(4 - half_size, half_size - 3, 4):
			var spot := Vector2(x, z)
			if _distance_to_open(spot) > 25.0 or _slope(spot) > 1.0 or _nearest_item(spot) < FILL_DISTANCE:
				continue
			for attempt in 12:
				var near := spot + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, 5.0)
				if _is_free(near, 1.0, 0.5):
					_put(_pick(FILL[_biome(near)]), near.x, near.y, _turn(), -0.05, _rng.randf_range(0.85, 1.1))
					break


func _undergrowth() -> void:
	_begin("Rasteiras")
	const LOW := {
		"city": ["n/flower_3_group", "n/flower_4_group", "n/fern_1"], "gardens": ["n/flower_3_group", "n/flower_4_group"], "lake": ["n/fern_1", "n/flower_4_group", "n/plant_1_big"], "north": ["n/flower_3_group", "n/fern_1", "n/bush_common_flowers", "n/flower_4_group"],
		"camp": ["n/rock_medium_2", "n/rock_medium_3"], "pitch": ["s/glow_mushrooms_violet", "n/mushroom_laetiporus", "n/rock_medium_2"], "bog": ["s/glow_mushrooms_teal", "n/fern_1"], "glade": ["n/mushroom_laetiporus", "n/rock_medium_2"],
		"gate": ["n/rock_medium_2", "n/rock_medium_3"], "south": ["n/rock_medium_2", "s/glow_mushrooms_violet", "n/plant_1_big"],
	}
	for i in 12000:
		if _area.get_child_count() >= 560:
			break
		var spot := Vector2(_rng.randf_range(-368, 368), _rng.randf_range(-368, 368))
		if _distance_to_open(spot) > 5.0 or not _is_free(spot, 1.2, 1.0):
			continue
		_put(_pick(LOW[_biome(spot)]), spot.x, spot.y, _turn(), -0.08, _rng.randf_range(0.6, 1.0))
