extends "res://tools/gerar_cenario_valen.gd"
## Distribui árvores, ruínas, cogumelos luminosos e o acampamento pelo Bosque de Sylvara e salva em
## scenes/world/sylvara_dressing.tscn. Rode depois de gerar_terreno_sylvara.gd:
##
##   godot --headless --path godot_project --script res://tools/gerar_cenario_sylvara.gd
##
## ATENÇÃO: rodar de novo apaga mudanças feitas à mão nessa cena.

const DUNGEON := "res://assets/environment/dungeon/%s.fbx"
const TREE := Vector2(-40, 6)
const SHRINE := Vector2(-95, -128)
const HOLLOW := Vector2(110, 50)
const THEATER := Vector2(-150, 118)
const CAMP := Vector2(10, 140)
const ABYSS := Vector2(150, -190)

var _river: PackedVector2Array
var _pools: Array[Vector4]


func _init() -> void:
	output = "res://scenes/world/sylvara_dressing.tscn"
	terrain_directory = "res://scenes/world/sylvara_terrain"
	map_id = "sylvara_canopy"
	half_size = 320
	plaza_clearance = 0.0


func _read_layout() -> void:
	var terrain_tool: GDScript = load("res://tools/gerar_terreno_sylvara.gd")
	_flats = terrain_tool.AREAS
	_river = terrain_tool.RIVER
	_pools = terrain_tool.POOLS
	for path: Array in terrain_tool.TRAILS:
		_roads.append(PackedVector2Array(path.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.y))))
	_reserve_map_points()
	# A Árvore-Mãe e as raízes dela são montadas pelo script do mapa.
	_keep_clear.append(Vector3(TREE.x, TREE.y, 11.0))


func _compose() -> void:
	_bridge()
	_shrine()
	_theater()
	_camp()
	_mother_tree()
	_hollow()
	_abyss()
	_gates()
	_roadsides()
	_riverside()
	_edges()
	_forest()
	_fill_gaps()
	_undergrowth()


func _is_free(spot: Vector2, radius: float, road_margin: float) -> bool:
	for pool in _pools:
		if spot.distance_to(Vector2(pool.x, pool.y)) < pool.z + radius + 0.5:
			return false
	if _line_distance([_river] as Array[PackedVector2Array], spot) < 4.6 + radius:
		return false
	return super(spot, radius, road_margin)


# --- Pontos de interesse ---------------------------------------------------------------------


func _bridge() -> void:
	_begin("Ponte")
	_put("s/lantern_bridge", 78.0, -32.2, -7.0)
	# Oficina da Lirael, na margem oeste.
	_face("p/stall_cart_empty", 55.0, -22.0, Vector2(60, -30))
	_put("p/anvil_log", 63.4, -21.8, 200)
	_put("p/workbench", 58.6, -18.6, 180)
	_weapon_stand(52.6, -26.4, 70)
	_put("p/barrel", 65.8, -22.4)
	_put("p/crate_metal", 56.4, -17.6, 20)
	_put("b/lamp_post", 52.0, -20.4, 120)
	_put("p/bench", 66.0, -38.0, -60)
	_put("b/banner_post_blue", 68.8, -24.0, 200)
	_signpost(53.0, -34.6, "Ponte das Lanternas  →", 0.3)
	_signpost(97.0, -28.4, "Covil das Teias  ↓", 0.2)


func _shrine() -> void:
	_begin("Santuario")
	# Colunas ao redor do espelho d'água, abertas para o sul.
	for i in 9:
		var angle := PI + PI * i / 8.0
		var spot := SHRINE + Vector2.from_angle(angle) * 15.5
		_ruin("column" if i % 2 == 0 else "column2", spot, 0.0, Vector3(1.1, 4.0, 1.1))
	for i in 4:
		var angle := PI * (0.2 + 0.2 * i)
		var spot := SHRINE + Vector2.from_angle(angle) * 15.0
		_face("s/rune_stone", spot.x, spot.y, spot * 2.0 - SHRINE)
	_ruin("statue_horse", Vector2(-108, -106), 40.0, Vector3(1.7, 4.0, 1.7))
	_ruin("statue_horse", Vector2(-80, -112), -40.0, Vector3(1.7, 4.0, 1.7))
	_ruin("pedestal2", Vector2(-101, -104), 0.0, Vector3(1.0, 1.2, 1.0))
	for i in 10:
		var spot := SHRINE + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(17.0, 26.0)
		_scatter(["s/crystal_teal", "s/glow_mushrooms_teal", "n/fern_1", "n/rock_medium_2"][i % 4], spot, 0.6, 1.0)


func _theater() -> void:
	_begin("Anfiteatro")
	_put("s/theater", THEATER.x, THEATER.y)
	_taken[-1].z = 1.0
	_keep_clear.append(Vector3(THEATER.x, THEATER.y, 13.0))
	for spot: Vector2 in [Vector2(-162, 106), Vector2(-138, 110), Vector2(-150, 134)]:
		_put("s/dark_machine", spot.x, spot.y, _turn() * 0.15)
	for side: float in [-1.0, 1.0]:
		_ruin("column", THEATER + Vector2(side * 13.0, 9.0), 0.0, Vector3(1.1, 4.0, 1.1))
		_ruin("column2", THEATER + Vector2(side * 19.0, 9.0), 0.0, Vector3(1.1, 4.0, 1.1))
	for i in 12:
		var spot := THEATER + Vector2.from_angle(_rng.randf() * PI) * _rng.randf_range(14.0, 34.0)
		_scatter(["n/rock_medium_3", "s/glow_mushrooms_violet", "n/rock_medium_1", "s/crystal_violet"][i % 4], spot, 0.6, 1.0)


func _camp() -> void:
	_begin("Acampamento")
	for tent: Vector3 in [Vector3(-2, 148, 125), Vector3(23, 149, -125), Vector3(-3, 132, 60), Vector3(25, 134, -65)]:
		_put("s/tent_green", tent.x, tent.y, tent.z)
	_put("s/fire", 14.0, 146.0, 0, 0.0, 1.3)
	for i in 8:
		var stone := Vector2(14, 146) + Vector2.from_angle(TAU * i / 8.0) * 0.95
		_put("v/prop_brick%d" % (i % 3 + 1), stone.x, stone.y, rad_to_deg(-TAU * i / 8.0) + 90.0, 0.08, 1.2)
	for i in 3:
		var seat := Vector2(14, 146) + Vector2.from_angle(TAU * i / 3.0 + 0.6) * 2.5
		_face("p/bench", seat.x, seat.y, Vector2(14, 146))
	_weapon_stand(3.4, 131.0, 20)
	_put("p/table_large", 19.4, 141.0, 90)
	for i in 3:
		_put("p/dummy", 22.0 + i * 2.6, 124.0 - i * 0.6, 200)
	_put("b/banner_post_blue", 4.6, 127.6, 0)
	_put("b/banner_post_blue", 16.4, 127.6, 0)
	_put("b/lamp_post", 5.0, 143.4, 60)
	_put("p/crate_wooden", 0.4, 139.4, 20)
	_put("p/barrel_apples", 1.6, 141.0)
	_put("p/chest_wood", -1.4, 140.6, 70)
	_signpost(3.6, 121.6, "Árvore-Mãe  ↑", 0.3)
	_signpost(16.8, 118.8, "Covil das Teias  →", -0.3)


func _mother_tree() -> void:
	_begin("ArvoreMae")
	for i in 16:
		var spot := TREE + Vector2.from_angle(TAU * i / 16.0 + 0.1) * _rng.randf_range(12.5, 20.0)
		_scatter(["s/glow_mushrooms_lit", "s/glow_mushrooms_violet", "n/fern_1", "s/crystal_teal", "n/flower_4_group"][i % 5], spot, 0.7, 1.1)
	_put("p/bench", -50.0, 22.6, 120)
	_put("p/table_large", -50.4, 18.0, 30)
	_put("p/potion_2", -50.4, 18.0, 0, 0.86)
	_put("p/bucket_wooden_1", -47.6, 23.4)
	_put("p/farmcrate_carrot", -48.8, 25.4, 30)
	_put("b/lamp_post", -35.0, 26.0, -90)
	for i in 9:
		var spot := TREE + Vector2.from_angle(TAU * i / 9.0 + 0.3) * 27.0
		if _is_free(spot, 1.6, 1.0):
			_put("n/commontree_%d" % (3 + i % 3), spot.x, spot.y, _turn(), -0.2, 1.2)


func _hollow() -> void:
	_begin("Covil")
	for i in 11:
		var spot := HOLLOW + Vector2.from_angle(TAU * i / 11.0) * _rng.randf_range(22.0, 38.0)
		if _is_free(spot, 1.8, 0.8):
			_put("s/web", spot.x, spot.y, _rng.randf_range(-35.0, 35.0), 0.0, _rng.randf_range(0.9, 1.3))
	for i in 16:
		var spot := HOLLOW + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(6.0, 40.0)
		_scatter("s/eggs", spot, 0.8, 1.6)
	for i in 14:
		var spot := HOLLOW + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(14.0, 42.0)
		if _is_free(spot, 1.6, 1.0):
			_put("n/deadtree_%d" % (1 + i % 2), spot.x, spot.y, _turn(), -0.2, _rng.randf_range(0.7, 1.0))
	for spot: Vector2 in [Vector2(118, 36), Vector2(96, 62), Vector2(130, 62)]:
		_put("s/dark_machine", spot.x, spot.y, _rng.randf_range(-30.0, 30.0))
	for i in 10:
		var spot := HOLLOW + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(10.0, 42.0)
		_scatter(["n/rock_medium_1", "n/rock_medium_3", "s/glow_mushrooms_violet_lit"][i % 3], spot, 0.6, 1.2)


func _abyss() -> void:
	_begin("Abismo")
	for i in 9:
		var spot := ABYSS + Vector2.from_angle(TAU * i / 9.0 + 0.3) * _rng.randf_range(9.0, 14.0)
		_scatter(["s/crystal_violet", "n/rock_medium_1", "n/deadtree_1"][i % 3], spot, 0.7, 1.2)
	_tipped("v/prop_wagon", 137.0, -190.0, 60, 78.0, 0.9)
	_put("p/crate_wooden", 143.4, -177.0, 20)
	_put("p/barrel", 145.0, -176.0)
	_put("p/pickaxe_bronze", 143.4, -177.0, 40, 0.95)
	_put("s/fire", 137.2, -177.6)
	_put("p/stool", 136.0, -179.6, 30)
	_put("b/lamp_post", 143.0, -183.0, 60)


func _gates() -> void:
	_begin("Portais")
	for i in 10:
		var spot := Vector2(0, 290) + Vector2.from_angle(TAU * i / 10.0 + 0.2) * _rng.randf_range(7.0, 11.0)
		_scatter(["s/glow_mushrooms_lit", "n/fern_1", "n/bush_common_flowers", "n/rock_medium_2"][i % 4], spot, 0.6, 0.9)
	_put("b/lamp_post", 5.2, 280.0, -90)
	_signpost(-5.4, 277.0, "Acampamento  ↑", 0.3)
	# A neve da Cidadela já chega aqui: pedra nua e cristais.
	for i in 12:
		var spot := Vector2(0, -290) + Vector2.from_angle(TAU * i / 12.0) * _rng.randf_range(6.5, 11.0)
		_scatter(["s/crystal_teal", "n/rock_medium_1", "n/pine_4"][i % 3], spot, 0.5, 0.9)


# --- Ligações e vegetação --------------------------------------------------------------------


func _roadsides() -> void:
	_begin("Trilhas")
	for road in _roads:
		var travelled := 8.0
		var side := 1.0
		for i in road.size() - 1:
			var direction := (road[i + 1] - road[i]).normalized()
			var length := road[i].distance_to(road[i + 1])
			var step := 0.0
			while step < length:
				var point := road[i] + direction * step
				var spot := point + direction.orthogonal() * side * 3.8
				if travelled >= 17.0 and _is_free(spot, 0.4, 0.3):
					if _rng.randf() < 0.5:
						_put("b/lamp_post", spot.x, spot.y, rad_to_deg(atan2(point.x - spot.x, point.y - spot.y)))
					else:
						_scatter("s/glow_mushrooms_lit" if _rng.randf() < 0.6 else "s/glow_mushrooms_violet_lit", spot, 0.8, 1.2)
					travelled = 0.0
					side = -side
				elif _rng.randf() < 0.3:
					var beside := point - direction.orthogonal() * side * _rng.randf_range(4.2, 6.5)
					_scatter(["n/fern_1", "n/bush_common", "s/glow_mushrooms_teal", "n/plant_1_big", "n/rock_medium_2", "n/mushroom_common"][_rng.randi() % 6], beside, 0.5, 0.9)
				step += 2.0
				travelled += 2.0


## Pedras e samambaias nas margens do rio e do lago.
func _riverside() -> void:
	_begin("Margens")
	for i in 700:
		var spot := Vector2(_rng.randf_range(0, 100), _rng.randf_range(-105, 85))
		var distance := _line_distance([_river] as Array[PackedVector2Array], spot)
		distance = minf(distance, spot.distance_to(Vector2(_pools[0].x, _pools[0].y)) - _pools[0].z + 4.0)
		if distance > 5.2 and distance < 8.5 and _is_free(spot, 0.8, 1.4):
			_scatter(["n/rock_medium_1", "n/fern_1", "n/rock_medium_2", "n/plant_1_big", "s/glow_mushrooms_teal"][_rng.randi() % 5], spot, 0.35, 0.9)


func _forest() -> void:
	_begin("Floresta")
	var planted := 0
	for i in 9000:
		if planted >= 380:
			break
		var spot := Vector2(_rng.randf_range(-309, 309), _rng.randf_range(-309, 309))
		var distance := _distance_to_open(spot)
		# Algumas árvores entram nas clareiras; a maioria fecha a mata nas encostas.
		if distance > 19.0 or not _is_free(spot, 2.6, 2.4) or _slope(spot) > 0.95 or (distance < 2.0 and _rng.randf() > 0.12):
			continue
		if distance < 2.0 and (_near(spot, THEATER, 38.0) or _near(spot, HOLLOW, 40.0) or _near(spot, CAMP, 24.0)):
			continue
		var model := "n/commontree_%d" % _rng.randi_range(3, 5)
		if _near(spot, HOLLOW, 60.0) or _near(spot, THEATER, 55.0) or _near(spot, ABYSS, 35.0):
			model = "n/deadtree_%d" % _rng.randi_range(1, 2)
		elif spot.y < -150.0 or _rng.randf() < 0.3:
			model = "n/pine_%d" % _rng.randi_range(4, 5)
		_put(model, spot.x, spot.y, _turn(), -0.25, _rng.randf_range(0.95, 1.55))
		planted += 1


## Moitas, samambaias e cogumelos em grupos, para as clareiras não ficarem lisas.
func _undergrowth() -> void:
	_begin("Clareiras")
	for i in 6000:
		if _area.get_child_count() >= 420:
			break
		var spot := Vector2(_rng.randf_range(-300, 300), _rng.randf_range(-300, 300))
		if _distance_to_open(spot) > 4.0 or not _is_free(spot, 1.6, 1.6):
			continue
		var dark := _near(spot, HOLLOW, 55.0) or _near(spot, THEATER, 45.0)
		var center: String = (["n/rock_medium_1", "n/rock_medium_3", "s/glow_mushrooms_violet"] if dark else ["n/bush_common", "n/rock_medium_1", "n/fern_1", "n/plant_1_big"])[_rng.randi() % (3 if dark else 4)]
		_scatter(center, spot, 0.8, 1.3)
		for k in 3:
			var near := spot + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.6, 2.6)
			if _is_free(near, 0.4, 0.8):
				_scatter(["n/fern_1", "n/mushroom_common", "s/glow_mushrooms_teal", "n/rock_medium_2", "n/plant_1_big"][_rng.randi() % 5], near, 0.4, 0.8)


# --- Apoio -----------------------------------------------------------------------------------


func _near(spot: Vector2, place: Vector2, radius: float) -> bool:
	return spot.distance_to(place) < radius


## Peça de pedra do conjunto de masmorra, com uma caixa de colisão.
func _ruin(piece: String, spot: Vector2, yaw: float, size: Vector3) -> void:
	var node: Node3D = load(DUNGEON % piece).instantiate()
	_area.add_child(node, true)
	node.owner = _root
	node.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), Vector3(spot.x, _data.get_height(Vector3(spot.x, 0, spot.y)) - 0.05, spot.y))
	_taken.append(Vector3(spot.x, spot.y, 0.9))
	var body := StaticBody3D.new()
	body.name = "Colisao"
	body.collision_layer = 16
	body.collision_mask = 0
	body.position = node.position + Vector3.UP * size.y / 2.0
	_area.add_child(body, true)
	body.owner = _root
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	shape.owner = _root
