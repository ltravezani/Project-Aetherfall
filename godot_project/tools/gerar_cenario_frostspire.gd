extends "res://tools/gerar_cenario_sylvara.gd"
## Distribui muralhas, pinheiros nevados, cristais, estátuas e a caravana pela Cidadela de Gelo Eterno e salva em
## scenes/world/frostspire_dressing.tscn. Rode depois de gerar_terreno_frostspire.gd:
##
##   godot --headless --path godot_project --script res://tools/gerar_cenario_frostspire.gd
##
## ATENÇÃO: rodar de novo apaga mudanças feitas à mão nessa cena.

const WALL_CAMP := Vector2(0, 112)
const CATHEDRAL := Vector2(-30, 38)
const LAKE := Vector2(125, -40)
const CARAVAN := Vector2(-135, -35)
const ALTAR := Vector2(-110, -170)
const STAIRS := Vector2(0, -205)


func _init() -> void:
	output = "res://scenes/world/frostspire_dressing.tscn"
	terrain_directory = "res://scenes/world/frostspire_terrain"
	map_id = "frostspire_citadel"
	half_size = 320
	plaza_clearance = 0.0


func _read_layout() -> void:
	var terrain_tool: GDScript = load("res://tools/gerar_terreno_frostspire.gd")
	_flats = terrain_tool.AREAS
	for path: Array in terrain_tool.TRAILS:
		_roads.append(PackedVector2Array(path.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.y))))
	_reserve_map_points()
	# A nave da catedral e a escadaria são montadas pelo script do mapa.
	for z in range(18, 62, 6):
		_keep_clear.append(Vector3(CATHEDRAL.x, z, 11.0))
	for z in range(-252, -214, 6):
		_keep_clear.append(Vector3(0, z, 8.0))


func _is_free(spot: Vector2, radius: float, road_margin: float) -> bool:
	return _distance_to_roads_ok(spot, radius, road_margin)


func _distance_to_roads_ok(spot: Vector2, radius: float, road_margin: float) -> bool:
	if spot.distance_to(LAKE) < 40.0 + radius and not _on_ice:
		return false
	for place in _keep_clear:
		if spot.distance_to(Vector2(place.x, place.y)) < place.z + radius:
			return false
	for item in _taken:
		if spot.distance_to(Vector2(item.x, item.y)) < item.z + radius:
			return false
	return _on_ice or _line_distance(_roads, spot) > 2.4 + radius + road_margin


var _on_ice := false


func _compose() -> void:
	_wall()
	_cathedral()
	_lake()
	_caravan()
	_altar()
	_tower()
	_gates()
	_roadsides()
	_edges()
	_forest()
	_fill_gaps()
	_undergrowth()


# --- Pontos de interesse ---------------------------------------------------------------------


func _wall() -> void:
	_begin("Muralha")
	# Muralha em arco ao norte do acampamento, com uma passagem na estrada.
	for i in range(-5, 6):
		if i == 0:
			continue
		var x := signf(i) * 6.6 + (i - signi(i)) * 6.0
		var z := 92.0 + absf(x) * absf(x) * 0.012
		var yaw := -rad_to_deg(atan(0.024 * x))
		_put("s/rampart", x, z, yaw)
		if absi(i) % 2 == 1:
			_put("s/brazier_lit" if absi(i) == 1 else "s/brazier", x, z + 2.6)
	_face("b/forge", 34.0, 113.0, Vector2(26, 109))
	_put("p/anvil_log", 27.6, 105.0, 40)
	_put("p/workbench", 31.0, 103.0, 200)
	_weapon_stand(24.4, 113.4, 150)
	_put("p/crate_metal", 36.0, 106.0, 20)
	for tent: Vector3 in [Vector3(-20, 118, 90), Vector3(-19, 108, 70), Vector3(-15, 128, 125), Vector3(17, 128, -125)]:
		_put("s/tent_frost", tent.x, tent.y, tent.z)
	_put("s/brazier_lit", -8.0, 118.0)
	_put("s/brazier", 8.4, 126.0)
	for i in 3:
		var seat := Vector2(-8, 118) + Vector2.from_angle(TAU * i / 3.0 + 0.3) * 2.6
		_face("p/bench", seat.x, seat.y, Vector2(-8, 118))
	_put("p/table_large", 9.0, 116.0, 90)
	_put("p/barrel", 11.4, 118.6)
	_put("p/crate_wooden", 12.0, 114.4, 20)
	_put("b/banner_post_blue", -4.4, 97.0, 0)
	_put("b/banner_post_blue", 4.4, 97.0, 0)
	_put("b/banner_post_blue", 5.0, 124.0, 0)
	_put("p/chest_wood", -23.0, 113.0, 90)
	_signpost(-10.2, 82.2, "Catedral Cristalina  ←", 0.5)
	_signpost(5.4, 82.6, "Lago Congelado  →", -0.5)


func _cathedral() -> void:
	_begin("Catedral")
	for i in 12:
		var angle := TAU * i / 12.0 + 0.26
		var spot := CATHEDRAL + Vector2(cos(angle) * 21.0, sin(angle) * 27.0)
		if _is_free(spot, 1.0, 0.4):
			_put("s/ice_pillar" if i % 2 == 0 else "s/crystal_teal", spot.x, spot.y, _turn(), -0.1, _rng.randf_range(0.8, 1.15))
	for side: float in [-1.0, 1.0]:
		_ruin("statue_horse", CATHEDRAL + Vector2(side * 13.5, 24.0), side * -30.0, Vector3(1.7, 4.0, 1.7))
		_put("s/crystal_teal", CATHEDRAL.x + side * 15.4, CATHEDRAL.y + 22.6, _turn(), -0.3, 0.6)
	_put("p/workbench", -20.0, 46.0, -90)
	_put("p/table_large", -20.0, 50.4, 90)


func _lake() -> void:
	_begin("Lago")
	_on_ice = true
	for i in 26:
		var spot := LAKE + Vector2.from_angle(TAU * i / 26.0 + 0.1) * _rng.randf_range(43.0, 50.0)
		if _line_distance(_roads, spot) > 5.0:
			_scatter(["s/ice_pillar", "n/rock_medium_1", "s/crystal_teal", "n/rock_medium_3"][i % 4], spot, 0.8, 1.4)
	for i in 9:
		var spot := LAKE + Vector2.from_angle(TAU * i / 9.0 + 0.4) * _rng.randf_range(18.0, 36.0)
		if _line_distance(_roads, spot) > 4.0:
			_put("s/ice_pillar", spot.x, spot.y, _turn(), -0.1, _rng.randf_range(0.35, 0.6))
	# Lanceiros que congelaram em marcha.
	for i in 4:
		var spot := LAKE + Vector2.from_angle(TAU * i / 4.0 + 0.8) * 27.0
		_ruin("statue_horse", spot, _turn(), Vector3(1.7, 4.0, 1.7))
	_on_ice = false
	# O canto do Kuro: fogo, banco e um buraco no gelo.
	_put("s/fire", 128.4, -42.0)
	_put("p/stool", 126.8, -43.6, 30)
	_put("s/tent_frost", 131.0, -47.0, -40)
	_put("p/bucket_wooden_1", 122.6, -43.0)


func _caravan() -> void:
	_begin("Caravana")
	_tipped("v/prop_wagon", CARAVAN.x - 5.0, CARAVAN.y - 6.0, 60, 78.0, 0.8)
	_tipped("v/prop_wagon", CARAVAN.x + 8.0, CARAVAN.y - 9.0, 200, 70.0, 0.7)
	_put("v/prop_wagon", CARAVAN.x - 9.0, CARAVAN.y + 7.0, 110, -0.5)
	for i in 14:
		var spot := CARAVAN + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(4.0, 17.0)
		_scatter(["p/crate_wooden", "p/barrel", "p/bag", "p/crate_metal"][i % 4], spot, 0.9, 1.1)
	for i in 8:
		var spot := CARAVAN + Vector2.from_angle(TAU * i / 8.0) * _rng.randf_range(12.0, 20.0)
		_scatter("s/snow_drift", spot, 0.9, 1.6)
	_put("p/chest_wood", CARAVAN.x - 2.0, CARAVAN.y - 8.0, 30)
	_put("s/dark_machine", CARAVAN.x + 12.0, CARAVAN.y + 4.0, 20)


func _altar() -> void:
	_begin("Altar")
	for i in 10:
		var angle := TAU * (i + 0.5) / 10.0
		var spot := ALTAR + Vector2.from_angle(angle) * 13.0
		if _line_distance(_roads, spot) > 3.5:
			_ruin("column" if i % 3 > 0 else "column2", spot, 0.0, Vector3(1.1, 4.0, 1.1))
	_ruin("pedestal2", ALTAR, 0.0, Vector3(1.4, 1.2, 1.4))
	for i in 12:
		var spot := ALTAR + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(17.0, 32.0)
		_scatter(["s/ice_pillar", "s/crystal_teal", "s/rune_stone_ice", "n/rock_medium_3"][i % 4], spot, 0.7, 1.1)


func _tower() -> void:
	_begin("Torre")
	for side: float in [-1.0, 1.0]:
		for i in 4:
			_put("s/brazier_lit" if i % 2 == 0 else "s/brazier", side * 7.4, -214.0 - i * 8.0)
		_face("b/ruined_tower", side * 17.0, -246.0, Vector2(0, -230))
		_ruin("statue_horse", Vector2(side * 10.0, -206.0), side * -20.0, Vector3(1.7, 4.0, 1.7))
		for i in 3:
			_put("s/ice_pillar", side * (9.0 + i * 3.4), -254.0 - i * 1.6, _turn(), -0.3, 1.5 - i * 0.2)


func _gates() -> void:
	_begin("Portais")
	for i in 10:
		var spot := Vector2(0, 290) + Vector2.from_angle(TAU * i / 10.0 + 0.2) * _rng.randf_range(7.0, 11.0)
		_scatter(["s/crystal_teal", "n/rock_medium_1", "n/pine_4", "s/snow_drift"][i % 4], spot, 0.6, 1.0)
	_put("s/brazier_lit", 5.4, 281.0)
	_signpost(-5.4, 278.0, "Muralha dos Braseiros  ↑", 0.3)


# --- Ligações e vegetação --------------------------------------------------------------------


func _roadsides() -> void:
	_begin("Trilhas")
	for road in _roads:
		var travelled := 6.0
		var side := 1.0
		for i in road.size() - 1:
			var direction := (road[i + 1] - road[i]).normalized()
			var length := road[i].distance_to(road[i + 1])
			var step := 0.0
			while step < length:
				var point := road[i] + direction * step
				var spot := point + direction.orthogonal() * side * 4.0
				if travelled >= 19.0 and _is_free(spot, 0.4, 0.3):
					if _rng.randf() < 0.55:
						_put("s/brazier_lit", spot.x, spot.y)
					else:
						_put("b/lamp_post", spot.x, spot.y, rad_to_deg(atan2(point.x - spot.x, point.y - spot.y)))
					travelled = 0.0
					side = -side
				elif _rng.randf() < 0.22:
					var beside := point - direction.orthogonal() * side * _rng.randf_range(4.6, 7.0)
					_scatter(["n/rock_medium_1", "s/snow_drift", "s/crystal_small", "n/rock_medium_2"][_rng.randi() % 4], beside, 0.5, 0.9)
				step += 2.0
				travelled += 2.0


func _forest() -> void:
	_begin("Floresta")
	var planted := 0
	for i in 9000:
		if planted >= 330:
			break
		var spot := Vector2(_rng.randf_range(-309, 309), _rng.randf_range(-309, 309))
		var distance := _distance_to_open(spot)
		if distance > 19.0 or not _is_free(spot, 2.4, 2.4) or _slope(spot) > 0.95 or (distance < 2.0 and _rng.randf() > 0.1):
			continue
		if distance < 2.0 and (_near(spot, WALL_CAMP, 40.0) or _near(spot, CATHEDRAL, 32.0) or _near(spot, ALTAR, 34.0)):
			continue
		_put("n/pine_%d" % _rng.randi_range(4, 5) if _rng.randf() < 0.86 else "n/deadtree_%d" % _rng.randi_range(1, 2), spot.x, spot.y, _turn(), -0.25, _rng.randf_range(0.95, 1.6))
		planted += 1


func _undergrowth() -> void:
	_begin("Clareiras")
	for i in 6000:
		if _area.get_child_count() >= 330:
			break
		var spot := Vector2(_rng.randf_range(-300, 300), _rng.randf_range(-300, 300))
		if _distance_to_open(spot) > 4.0 or not _is_free(spot, 1.6, 1.6):
			continue
		_scatter(["n/rock_medium_1", "s/snow_drift", "s/crystal_teal", "n/rock_medium_3", "s/snow_drift"][_rng.randi() % 5], spot, 0.8, 1.4)
		for k in 2:
			var near := spot + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.8, 2.8)
			if _is_free(near, 0.4, 0.8):
				_scatter(["s/crystal_small", "n/rock_medium_2", "s/snow_drift"][_rng.randi() % 3], near, 0.4, 0.8)
