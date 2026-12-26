extends SceneTree
## Distribui construções, objetos e árvores pelo Bastião de Valen e salva tudo em
## scenes/world/valen_dressing.tscn. Rode depois de gerar_terreno_valen.gd e de
## gerar_construcoes_valen.gd:
##
##   godot --headless --path godot_project --script res://tools/gerar_cenario_valen.gd
##
## ATENÇÃO: rodar de novo apaga mudanças feitas à mão nessa cena.
##
## Modelos: "b/" construções, "p/" objetos, "n/" natureza, "v/" vila, "s/" cenas prontas.

const OUTPUT := "res://scenes/world/valen_dressing.tscn"
const SOURCES := {
	"b": "res://scenes/world/buildings/%s.tscn",
	"s": "res://scenes/world/props/%s.tscn",
	"p": "res://assets/environment/props/%s.gltf",
	"n": "res://assets/environment/nature/%s.gltf",
	"v": "res://assets/environment/village/%s.gltf",
}
## Distância máxima até algo interessante; maps.json pede 18 m e aqui sobra uma folga.
const FILL_DISTANCE := 13.0
const PATH_CLEARANCE := 2.8
const GUARD_CLEARANCE := 0.9
const PLAZA := Vector2.ZERO

## O que muda de um mapa para outro; os geradores que estendem este trocam os valores em _init.
var output := OUTPUT
var terrain_directory := "res://scenes/world/valen_terrain"
var map_id := "valen_bastion"
var half_size := 256
## Raio livre em volta do centro do mapa.
var plaza_clearance := 15.5

var _flats: Array[Vector4]
var _roads: Array[PackedVector2Array] = []
var _guard_routes: Array[PackedVector2Array]
## Pontos que precisam ficar livres: x, z, raio.
var _keep_clear: Array[Vector3] = []
## O que já foi colocado: x, z, raio.
var _taken: Array[Vector3] = []

var _data: Terrain3DData
var _root: Node3D
var _area: Node3D
var _rng := RandomNumberGenerator.new()
var _scenes: Dictionary[String, PackedScene] = {}
var _radii: Dictionary[String, float] = {}


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_rng.seed = 20
	_read_layout()
	var terrain := Terrain3D.new()
	root.add_child(terrain)
	terrain.data.load_directory(terrain_directory)
	_data = terrain.data

	_root = Node3D.new()
	_root.name = "Dressing"
	_compose()

	var scene := PackedScene.new()
	scene.pack(_root)
	ResourceSaver.save(scene, output)
	for area in _root.get_children():
		print("%-14s %4d itens" % [area.name, area.get_child_count()])
	print("Cenário salvo: %d itens." % _taken.size())
	_root.free()
	quit()


## Ordem em que as áreas são montadas: as primeiras têm prioridade no espaço.
func _compose() -> void:
	_plaza()
	_forge()
	_market()
	_garden()
	_library()
	_stable()
	_training_yard()
	_orchard()
	_watchtower()
	_north_gate()
	_portals()
	_roadsides()
	_edges()
	_forest()
	_fill_gaps()


## As ruas, as áreas planas e as rondas vêm dos scripts que já as definem.
func _read_layout() -> void:
	var terrain_tool: GDScript = load("res://tools/gerar_terreno_valen.gd")
	_flats = terrain_tool.FLATS
	for path: Array in terrain_tool.PATHS:
		_roads.append(PackedVector2Array(path.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.y))))
	var world_script: GDScript = load("res://scripts/world/valen_bastion.gd")
	_guard_routes = world_script.guard_routes
	var spawn: Vector3 = world_script.SPAWN_POINT
	_keep_clear.append(Vector3(spawn.x, spawn.z, 2.5))
	_reserve_map_points()


## Deixa livres os lugares dos NPCs e dos portais, definidos em maps.json.
func _reserve_map_points() -> void:
	var maps: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/maps.json"))
	for map: Dictionary in maps["data"]:
		if map["id"] == map_id:
			for npc: Dictionary in map["npcs"]:
				_keep_clear.append(Vector3(npc["pos"][0], npc["pos"][2], 1.8))
			for portal: Dictionary in map["portals"]:
				_keep_clear.append(Vector3(portal["pos"][0], portal["pos"][2], 4.0))


# --- Pontos de interesse ---------------------------------------------------------------------


func _plaza() -> void:
	_begin("Praca")
	_face("b/inn", 1, 32.5, PLAZA)
	_face("b/house_long", 18, 22, PLAZA)
	_face("b/house_medium", 26, -1.5, PLAZA)
	_face("b/house_small", -12, -23, PLAZA)
	_face("b/house_tall", 9.5, -26, PLAZA)
	_face("b/quest_board", 9, 11.5, Vector2(0, 4))
	for angle: float in [48.0, 100.0, 128.0, -65.0, -120.0]:
		var spot := Vector2.from_angle(deg_to_rad(angle))
		_face("p/bench", spot.x * 10.5, spot.y * 10.5, PLAZA)
		_face("b/banner_post_blue", spot.x * 14.5, spot.y * 14.5, PLAZA)
		for side: float in [-1.0, 1.0]:
			var bush := spot * 13.2 + spot.orthogonal() * side * 2.4
			_put("n/bush_common_flowers", bush.x, bush.y, _turn(), 0.0, 0.8)
	_signpost(3.2, -15.5, "Portão Norte  ↑", 0.35)
	_signpost(14.5, -6.0, "Forja do Dragão  →", -0.5)
	_signpost(-12.6, 10.6, "Mercado  ←", 0.7)
	_signpost(-14.5, -3.4, "Jardim da Fonte  ←", 0.9)
	_signpost(15.5, 9.8, "Estábulo  →", -0.6)
	# Conforto na porta da estalagem.
	_put("p/barrel_holder", -4.6, 26.4, 160)
	_put("p/barrel", 6.6, 26.6)
	_put("p/barrel", 7.3, 27.3)
	_put("p/table_large", 10.5, 18.0, 25)
	_put("p/chair_1", 10.0, 16.6, 20)
	_put("p/chair_1", 11.4, 19.4, 200)
	_put("p/crate_wooden", 21.6, 4.0, 30)
	_put("p/bag", 22.4, 4.9, 80)
	_put("p/vase_2", -8.4, -20.0)
	_put("p/barrel_apples", 6.4, -23.0)


func _forge() -> void:
	_begin("Forja")
	var at := Vector2(20.0, -29.0)
	var garin := Vector2(24, -18)
	_face("b/forge", at.x, at.y, garin)
	var yaw := rad_to_deg(atan2(garin.x - at.x, garin.y - at.y))
	_in(at, yaw, "s/fire", Vector2(0.0, -2.0), 0.0, 0.7, 1.6)
	_in(at, yaw, "p/cauldron", Vector2(0.0, -2.0), 0.0, 0.05, 1.1)
	_in(at, yaw, "p/workbench", Vector2(-2.1, -0.4), 90.0)
	_in(at, yaw, "p/shield_wooden", Vector2(-2.1, -0.4), 90.0, 1.0)
	_in(at, yaw, "p/barrel", Vector2(2.2, -3.0))
	_in(at, yaw, "p/crate_metal", Vector2(2.1, 0.6), 12.0)
	_put("p/anvil_log", 21.2, -20.6, 40)
	_put("p/whetstone", 27.2, -23.6, 200)
	_weapon_stand(16.6, -20.6, 60)
	_put("p/bucket_metal", 22.3, -21.6)
	_put("p/crate_metal", 28.6, -25.0, 15)
	_put("p/crate_metal", 28.7, -25.1, 40, 0.9, 0.8)
	_put("p/barrel", 29.8, -24.4)
	_put("b/banner_post_red", 15.6, -23.2, 60)
	_put("b/banner_post_red", 26.4, -26.6, 60)
	_face("b/house_long", 37, -9, Vector2(26, -14))
	_put("p/crate_wooden", 30.5, -13.0, 20)
	_put("p/crate_wooden", 31.6, -12.6, 65)
	_put("p/crate_wooden", 31.0, -12.9, 5, 0.95, 0.85)
	_put("p/bench", 27.5, -11.6, 210)
	_put("p/bag", 32.8, -13.6)
	_put("n/rock_medium_2", 38.5, -18.6, 40)


func _market() -> void:
	_begin("Mercado")
	var lane := Vector2(-15, 9)
	_stall("p/stall_cart_empty", -17.6, 13.8, Vector2(-8, 11), ["p/farmcrate_apple", "p/vase_4"])
	_stall("p/stall_empty", -9.6, 16.6, lane, ["p/vase_2", "p/potion_2", "p/vase_4"])
	_stall("p/stall_empty", -14.4, 20.2, lane, ["p/farmcrate_apple", "p/farmcrate_empty"])
	_stall("p/stall_cart_empty", -20.4, 22.2, Vector2(-21, 14), ["p/book_stack_1", "p/scroll_1"])
	_stall("p/stall_empty", -13.6, -0.8, Vector2(-14, 6), ["p/vase_4", "p/vase_2", "p/candle_1"])
	_stall("p/stall_empty", -18.8, -2.4, Vector2(-19, 6), ["p/bucket_wooden_1", "p/coin_pile_2"])
	_stall("p/stall_empty", -32.6, 11.6, Vector2(-24, 13), ["p/potion_1", "p/potion_4", "p/potion_2"])
	# Guarda-volumes do Bram.
	_face("b/house_long", -30.5, 2.6, Vector2(-22, 8))
	_put("p/chest_wood", -25.6, 6.6, 60)
	_put("p/chest_wood", -26.4, 8.2, 75)
	_put("p/crate_metal", -24.6, 4.6, 30)
	_put("p/crate_metal", -24.7, 4.7, 5, 0.9, 0.8)
	_face("b/house_medium", -11.5, 28.5, Vector2(-14, 12))
	_face("b/house_tall", -24.0, 30.0, Vector2(-20, 14))
	_put("p/barrel_apples", -11.6, 15.6)
	_put("p/barrel", -7.4, 16.2)
	_put("p/crate_wooden", -16.5, 21.6, 15)
	_put("p/farmcrate_apple", -12.8, 19.4, 40)
	_put("p/bag", -12.2, 0.4, 20)
	_put("p/bag", -11.5, -0.3, 130)
	_put("p/barrel", -16.0, -1.8)
	_put("p/crate_wooden", -33.6, 13.8, 70)
	_put("v/prop_wagon", -28.4, 20.8, 60)
	_put("p/bench", -21.2, 1.0, 10)
	_put("b/banner_post_red", -11.0, 4.2, 200)
	_put("b/banner_post_blue", -23.6, 17.6, 30)
	_put("p/farmcrate_empty", -22.6, 23.4, 30)


func _garden() -> void:
	_begin("Jardim")
	_put("s/fountain", -20.5, -19.5)
	_put("p/workbench", -28.6, -19.6, 10)
	_put("p/potion_1", -29.2, -19.6, 0, 0.9)
	_put("p/potion_2", -28.7, -19.5, 0, 0.9)
	_put("p/potion_4", -28.1, -19.7, 0, 0.9)
	_put("p/cauldron", -25.6, -18.2)
	_put("s/fire", -25.6, -18.2, 0, 0.05, 0.7)
	_put("p/bench", -21.0, -24.0, 5)
	_put("p/bench", -16.6, -17.4, -80)
	_put("p/crate_wooden", -30.6, -20.4, 25)
	_put("n/commontree_5", -33.5, -22.0, 40)
	_put("n/commontree_5", -36.5, -7.5, 140)
	for i in 14:
		var angle := TAU * i / 14.0
		var spot := Vector2(-20.5, -19.5) + Vector2.from_angle(angle) * 4.2
		_scatter(["n/flower_3_group", "n/flower_4_group", "n/bush_common_flowers"][i % 3], spot, 0.55, 0.7)
	for spot: Vector2 in [Vector2(-31, -8), Vector2(-33.5, -10), Vector2(-26, -25), Vector2(-30, -24), Vector2(-24, -7.5)]:
		_scatter("n/bush_common_flowers", spot, 0.8, 1.1)
		_scatter("n/fern_1", spot + Vector2(1.7, 0.8), 0.22, 0.3)


func _library() -> void:
	_begin("Biblioteca")
	var at := Vector2(-40.0, 32.0)
	var elena := Vector2(-34, 26)
	_face("b/library", at.x, at.y, elena)
	var yaw := rad_to_deg(atan2(elena.x - at.x, elena.y - at.y))
	for x: float in [-2.2, -0.75, 0.75, 2.2]:
		_in(at, yaw, "p/bookcase_2", Vector2(x, -2.45), 0.0, 0.05)
	_in(at, yaw, "p/table_large", Vector2(0.0, 0.3), 0.0, 0.05, 0.85)
	_in(at, yaw, "p/book_stack_1", Vector2(-0.7, 0.3), 20.0, 0.75)
	_in(at, yaw, "p/book_stack_2", Vector2(0.5, 0.2), 70.0, 0.75)
	_in(at, yaw, "p/scroll_1", Vector2(0.0, 0.5), 30.0, 0.75)
	_in(at, yaw, "p/chair_1", Vector2(0.0, -0.9), 0.0, 0.05)
	_in(at, yaw, "p/candlestick_stand", Vector2(-2.3, 1.9), 0.0, 0.05)
	_in(at, yaw, "p/bookstand", Vector2(1.9, 1.7), 0.0, 0.05)
	_put("p/bench", -31.4, 30.4, 230)
	_put("p/bookstand", -36.8, 24.6, 60)
	_put("b/banner_post_blue", -40.0, 26.4, 130)
	_put("b/banner_post_blue", -33.8, 33.0, 130)
	_put("n/commontree_4", -28.6, 35.0)


func _stable() -> void:
	_begin("Estabulo")
	var at := Vector2(51.0, 20.0)
	var toren := Vector2(42, 16)
	# O lado aberto do estábulo é o +X da construção.
	var yaw := rad_to_deg(atan2(at.y - toren.y, toren.x - at.x))
	_put("b/stable", at.x, at.y, yaw)
	for z: float in [-3.4, 0.0, 3.2]:
		_in(at, yaw, "p/bag", Vector2(-1.9, z), z * 40.0)
		_in(at, yaw, "p/bucket_wooden_1", Vector2(-1.0, z + 0.9))
	var corners: Array[Vector2] = [Vector2(36, 23), Vector2(45, 25), Vector2(43, 34), Vector2(34, 32)]
	for i in 4:
		_fence(corners[i], corners[(i + 1) % 4], i == 0)
	_put("p/barrel_apples", 37.5, 25.4)
	_put("p/farmcrate_apple", 39.0, 31.5, 50)
	_put("p/bag", 41.6, 32.0, 30)
	_put("n/commontree_5", 39.4, 28.6, 70)
	_put("v/prop_wagon", 35.0, 18.6, 100)
	_put("p/barrel", 45.4, 22.6)
	_put("p/crate_wooden", 47.0, 12.0, 35)
	_put("p/farmcrate_empty", 45.8, 11.4, 10)
	_put("p/bucket_metal", 44.8, 19.8)
	_put("b/banner_post_red", 38.4, 11.2, 250)
	_put("p/bench", 43.0, 10.0, 0)


func _training_yard() -> void:
	_begin("PatioDeTreino")
	var center := Vector2(60, -40)
	for angle: float in [60.0, 82.0, 104.0, 126.0, -100.0, -78.0]:
		var spot := center + Vector2.from_angle(deg_to_rad(angle)) * 10.5
		_face("p/dummy", spot.x, spot.y, center)
	_weapon_stand(54.4, -48.4, 40)
	_weapon_stand(66.8, -45.4, -70)
	_face("b/house_long", 47.6, -51.0, center)
	_put("p/bench", 52.6, -31.0, 130)
	_put("p/bench", 71.6, -38.0, -90)
	_put("p/barrel", 53.0, -46.6)
	_put("p/crate_metal", 69.0, -50.4, 20)
	_put("p/crate_wooden", 70.2, -49.4, 50)
	_put("b/banner_post_red", 53.0, -34.6, 40)
	_put("b/banner_post_red", 57.0, -27.6, 100)
	_put("b/banner_post_blue", 70.6, -44.0, -90)
	_put("p/chest_wood", 51.0, -45.6, 40)
	_put("p/table_large", 65.6, -53.6, 10)
	_fence_ring(center, 17.0)


func _orchard() -> void:
	_begin("PomarInvadido")
	var center := Vector2(95, -110)
	# História: a colheita foi largada às pressas quando os slimes chegaram.
	_face("b/house_small", 119.0, -101.0, center)
	_tipped("v/prop_wagon", 84.6, -99.6, 40, 78.0, 0.9)
	for i in 6:
		var spot := Vector2(84.6, -99.6) + Vector2.from_angle(i * 1.05 + 0.3) * _rng.randf_range(2.4, 4.0)
		_put(["p/farmcrate_apple", "p/barrel_apples", "p/farmcrate_empty"][i % 3], spot.x, spot.y, _turn())
	_put("p/barrel_apples", 113.8, -103.6)
	_put("p/farmcrate_apple", 112.6, -102.2, 20)
	_put("p/dummy", 96.4, -96.6, 200)
	_put("p/bag", 114.6, -98.4)
	_put("p/crate_wooden", 104.0, -122.0, 10)
	_put("p/bench", 101.6, -106.6, 60)
	var row := Basis(Vector3.UP, 0.45)
	for ix in range(-4, 5):
		for iz in range(-4, 5):
			var offset := row * Vector3(ix * 8.5, 0.0, iz * 8.5)
			var spot := center + Vector2(offset.x, offset.z) + Vector2(_rng.randf_range(-0.8, 0.8), _rng.randf_range(-0.8, 0.8))
			if spot.distance_to(center) < 34.0 and _is_free(spot, 1.6, 1.4):
				_put("n/commontree_5", spot.x, spot.y, _turn(), -0.1, _rng.randf_range(0.7, 0.9))
				if _rng.randf() < 0.45:
					_scatter("n/bush_common", spot + Vector2(2.4, 1.2), 0.5, 0.8)
	_fence_ring(center, 36.0, 0.72)


func _watchtower() -> void:
	_begin("TorreDeVigia")
	var center := Vector2(-115, -90)
	# História: a torre ruiu, os goblins acamparam na sombra dela e esconderam o que saquearam.
	_face("b/ruined_tower", -121.0, -97.0, center)
	_tipped("b/fallen_roof", -108.6, -101.0, 25, 64.0, 1.2)
	_put("p/chest_wood", -128.6, -101.0, 60)
	_put("p/coin_pile_2", -127.6, -100.4)
	_put("p/vase_rubble_medium", -127.4, -102.2)
	_put("s/fire", -111.0, -82.0)
	for i in 7:
		var stone := Vector2(-111, -82) + Vector2.from_angle(TAU * i / 7.0) * 0.75
		_put("v/prop_brick%d" % (i % 3 + 1), stone.x, stone.y, rad_to_deg(-TAU * i / 7.0) + 90.0, 0.08, 1.2)
	for i in 3:
		var seat := Vector2(-111, -82) + Vector2.from_angle(TAU * i / 3.0 + 0.4) * 2.2
		_put("p/stool", seat.x, seat.y, _turn())
	_put("p/bag", -107.4, -81.0, 30)
	_put("p/crate_wooden", -106.2, -83.6, 20)
	_tipped("p/barrel", -107.8, -85.4, 70, 90.0, 0.32)
	_tipped("p/crate_wooden", -118.0, -84.6, 15, 24.0, 0.1)
	_put("p/farmcrate_empty", -113.8, -78.6, 50)
	for spot: Vector2 in [Vector2(-116.6, -100.6), Vector2(-112.6, -96.4), Vector2(-122.0, -89.0)]:
		_tipped("p/sword_bronze", spot.x, spot.y, _turn(), 168.0, 0.85, 1.1)
	_weapon_stand(-105.0, -88.4, 250)
	_put("b/banner_post_red", -104.6, -92.6, 60)
	for spot: Vector2 in [Vector2(-131, -88), Vector2(-124, -108), Vector2(-101, -99), Vector2(-122, -74)]:
		_put("n/deadtree_%d" % _rng.randi_range(1, 2), spot.x, spot.y, _turn(), -0.1, 0.75)
	for i in 14:
		var spot := center + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(9.0, 23.0)
		_scatter("n/rock_medium_%d" % _rng.randi_range(1, 3), spot, 0.4, 1.0)


func _north_gate() -> void:
	_begin("PortaoNorte")
	_put("b/north_gate", 0.7, -153.0)
	for side: float in [-1.0, 1.0]:
		_put("s/fire", 0.7 + side * 4.4, -150.2, 0, 2.9, 0.8)
		_put("b/lamp_post", side * 5.4, -142.0, -90.0 * side)
	_weapon_stand(-6.4, -146.6, 70)
	_put("p/bench", 6.4, -145.6, -90)
	_put("p/crate_metal", 7.6, -148.6, 20)
	_put("p/barrel", 6.6, -149.2)
	_put("p/crate_wooden", -7.8, -148.8, 35)
	_put("p/barrel_apples", -6.4, -149.4)


func _portals() -> void:
	_begin("Portais")
	# Cripta das Brasas: terra morta e tochas.
	var rift := Vector2(155, -155)
	for i in 6:
		var spot := rift + Vector2.from_angle(TAU * i / 6.0 + 0.25) * 11.5
		if _is_free(spot, 1.0, 0.5):
			_put("n/deadtree_%d" % (i % 2 + 1), spot.x, spot.y, _turn(), -0.2, _rng.randf_range(0.55, 0.8))
	for i in 9:
		var spot := rift + Vector2.from_angle(TAU * i / 9.0) * _rng.randf_range(6.0, 8.5)
		_scatter("n/rock_medium_%d" % (i % 3 + 1), spot, 0.6, 1.3)
	for spot: Vector2 in [Vector2(147.6, -153.4), Vector2(153.6, -147.2)]:
		_put("p/cauldron", spot.x, spot.y)
		_put("s/fire", spot.x, spot.y, 0, 0.6, 1.2)
	_put("p/vase_rubble_medium", 150.0, -159.0)
	_tipped("p/sword_bronze", 159.0, -149.6, 20, 170.0, 0.85, 1.1)
	_put("b/banner_post_red", 146.0, -149.0, 45)
	# Bosque de Sylvara: a floresta já avança sobre a estrada.
	var grove := Vector2(0, -230)
	for i in 12:
		var spot := grove + Vector2.from_angle(TAU * i / 12.0 + 0.2) * _rng.randf_range(7.0, 11.0)
		_scatter(["n/fern_1", "n/mushroom_common", "n/plant_1_big", "n/mushroom_laetiporus"][i % 4], spot, 0.35, 0.6)
	for i in 8:
		var spot := grove + Vector2.from_angle(TAU * i / 8.0 + 0.5) * 12.0
		if _is_free(spot, 1.0, 1.0):
			_put("n/pine_%d" % (4 + i % 2), spot.x, spot.y, _turn(), -0.1, _rng.randf_range(0.8, 1.1))


# --- Ligações e vegetação --------------------------------------------------------------------


## Postes, cercas e pedras ao longo das estradas.
func _roadsides() -> void:
	_begin("Estradas")
	_tipped("v/prop_wagon", 9.0, -78.0, 205, 80.0, 0.9)
	for spot: Vector2 in [Vector2(6.8, -74.6), Vector2(9.6, -73.8), Vector2(11.4, -80.6)]:
		_tipped("p/crate_wooden", spot.x, spot.y, _turn(), _rng.randf_range(0.0, 30.0), 0.1)
	_tipped("p/barrel", 7.0, -81.0, 40, 90.0, 0.32)
	for road in _roads:
		var travelled := 0.0
		var side := 1.0
		for i in road.size() - 1:
			var direction := (road[i + 1] - road[i]).normalized()
			var length := road[i].distance_to(road[i + 1])
			var step := 0.0
			while step < length:
				var point := road[i] + direction * step
				var spot := point + direction.orthogonal() * side * 3.7
				if travelled >= 14.0 and point.length() > 13.0 and _is_free(spot, 0.4, 0.3):
					_put("b/lamp_post", spot.x, spot.y, rad_to_deg(atan2(point.x - spot.x, point.y - spot.y)))
					travelled = 0.0
					side = -side
				elif _rng.randf() < 0.22 and point.length() > 40.0:
					var beside := point - direction.orthogonal() * side * _rng.randf_range(4.2, 6.0)
					if _rng.randf() < 0.4 and _is_free(beside, 2.2, 0.4):
						_fence(beside - direction * 2.0, beside + direction * 2.0, false)
					else:
						_scatter(["n/rock_medium_2", "n/bush_common", "n/flower_3_group", "n/bush_common_flowers"][_rng.randi() % 4], beside, 0.5, 0.9)
				step += 2.0
				travelled += 2.0


## Pedras e arbustos na beira das áreas planas, onde a montanha começa.
func _edges() -> void:
	_begin("Bordas")
	for i in 6000:
		var spot := Vector2(_rng.randf_range(11 - half_size, half_size - 11), _rng.randf_range(11 - half_size, half_size - 11))
		var distance := _distance_to_open(spot)
		if distance < -3.0 or distance > 6.0 or not _is_free(spot, 1.6, 2.0):
			continue
		var models: Array[String] = ["n/bush_common", "n/bush_common", "n/bush_common_flowers", "n/rock_medium_1", "n/rock_medium_3", "n/fern_1", "n/plant_1_big"]
		var model := models[_rng.randi() % models.size()]
		_scatter(model, spot, 0.25 if model == "n/fern_1" else 0.6, 0.4 if model == "n/fern_1" else 1.2)


## Árvores nas encostas: pinheiros ao norte, árvores secas perto da cripta, copas verdes no resto.
func _forest() -> void:
	_begin("Floresta")
	var planted := 0
	for i in 5000:
		if planted >= 230:
			break
		var spot := Vector2(_rng.randf_range(11 - half_size, half_size - 11), _rng.randf_range(11 - half_size, half_size - 11))
		var distance := _distance_to_open(spot)
		if distance < 3.0 or distance > 20.0 or not _is_free(spot, 2.6, 2.0) or _slope(spot) > 0.9:
			continue
		var model := "n/commontree_%d" % _rng.randi_range(3, 5)
		if spot.distance_to(Vector2(155, -155)) < 45.0:
			model = "n/deadtree_%d" % _rng.randi_range(1, 2)
		elif spot.y < -70.0 and _rng.randf() < 0.75 or _rng.randf() < 0.25:
			model = "n/pine_%d" % _rng.randi_range(4, 5)
		_put(model, spot.x, spot.y, _turn(), -0.25, _rng.randf_range(0.8, 1.25))
		planted += 1


## Garante a regra de densidade: completa os vazios que sobraram nas áreas de passagem.
func _fill_gaps() -> void:
	_begin("Preenchimento")
	for x in range(4 - half_size, half_size - 3, 4):
		for z in range(4 - half_size, half_size - 3, 4):
			var spot := Vector2(x, z)
			# As encostas suaves também são percorríveis, mesmo longe das áreas planas.
			if _distance_to_open(spot) > 45.0 or _slope(spot) > 1.0 or _nearest_item(spot) < FILL_DISTANCE:
				continue
			for attempt in 12:
				var near := spot + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, 5.0)
				if _is_free(near, 1.0, 0.5):
					_scatter(["n/rock_medium_1", "n/bush_common_flowers", "n/commontree_5", "n/bush_common"][_rng.randi() % 4], near, 0.7, 1.0)
					break


# --- Peças compostas -------------------------------------------------------------------------


func _stall(model: String, x: float, z: float, target: Vector2, goods: Array) -> void:
	_face(model, x, z, target)
	var yaw := rad_to_deg(atan2(target.x - x, target.y - z))
	var top := 1.14 if model.contains("cart") else 0.84
	for i in goods.size():
		_in(Vector2(x, z), yaw, goods[i], Vector2(-0.5 + i * 0.5, 0.0), 0.0, top)


func _weapon_stand(x: float, z: float, yaw: float) -> void:
	_put("p/weaponstand", x, z, yaw)
	for offset: float in [-0.4, 0.0, 0.4]:
		_in(Vector2(x, z), yaw, "p/sword_bronze", Vector2(offset, 0.12), 0.0, 0.42)


func _signpost(x: float, z: float, text: String, yaw: float) -> void:
	var node := _put("b/signpost", x, z, rad_to_deg(yaw))
	var label := Label3D.new()
	label.name = "Text"
	label.text = text
	label.font_size = 40
	label.outline_size = 8
	label.pixel_size = 0.0042
	label.modulate = Color("#fff1cf")
	label.visibility_range_end = 30.0
	label.transform = node.transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.0, 0.14))
	_area.add_child(label, true)
	label.owner = _root


## Cerca reta entre dois pontos; com portão, deixa o trecho do meio aberto.
func _fence(from: Vector2, to: Vector2, with_gate: bool) -> void:
	var pieces := maxi(1, roundi(from.distance_to(to) / 2.0))
	var direction := (to - from) / pieces
	var yaw := rad_to_deg(atan2(-direction.y, direction.x))
	for i in pieces:
		if with_gate and i == pieces / 2:
			continue
		var spot := from + direction * (i + 0.5)
		if _is_free(spot, 0.2, 0.2):
			_put("v/prop_woodenfence_extension1" if i > 0 else "v/prop_woodenfence_single", spot.x, spot.y, yaw)


func _fence_ring(center: Vector2, radius: float, keep := 1.0) -> void:
	var pieces := int(TAU * radius / 2.0)
	for i in pieces:
		var angle := TAU * i / pieces
		var spot := center + Vector2.from_angle(angle) * radius
		if _rng.randf() <= keep and _is_free(spot, 0.3, 1.6):
			_put("v/prop_woodenfence_single", spot.x, spot.y, 90.0 - rad_to_deg(angle))


# --- Colocação -------------------------------------------------------------------------------


func _begin(area_name: String) -> void:
	_area = Node3D.new()
	_area.name = area_name
	_root.add_child(_area)
	_area.owner = _root


func _put(model: String, x: float, z: float, yaw := 0.0, y := 0.0, size := 1.0) -> Node3D:
	if not _scenes.has(model):
		_scenes[model] = load(SOURCES[model[0]] % model.substr(2))
	var node: Node3D = _scenes[model].instantiate()
	_area.add_child(node, true)
	node.owner = _root
	var ground := _data.get_height(Vector3(x, 0.0, z))
	node.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * size), Vector3(x, ground + y, z))
	_taken.append(Vector3(x, z, _radius(model, node) * size))
	return node


## Coloca com a frente (+Z) voltada para um ponto.
func _face(model: String, x: float, z: float, target: Vector2) -> Node3D:
	return _put(model, x, z, rad_to_deg(atan2(target.x - x, target.y - z)))


## Coloca usando coordenadas locais de uma construção.
func _in(origin: Vector2, origin_yaw: float, model: String, local: Vector2, yaw := 0.0, y := 0.0, size := 1.0) -> void:
	var offset := Basis(Vector3.UP, deg_to_rad(origin_yaw)) * Vector3(local.x, 0.0, local.y)
	_put(model, origin.x + offset.x, origin.y + offset.z, origin_yaw + yaw, y, size)


func _tipped(model: String, x: float, z: float, yaw: float, tilt: float, y: float, size := 1.0) -> void:
	var node := _put(model, x, z, yaw, y, size)
	node.transform.basis = node.transform.basis * Basis(Vector3.FORWARD, deg_to_rad(tilt))


func _scatter(model: String, spot: Vector2, smallest: float, largest: float) -> void:
	if _is_free(spot, 0.5, 0.2):
		_put(model, spot.x, spot.y, _turn(), -0.08, _rng.randf_range(smallest, largest))


func _turn() -> float:
	return _rng.randf() * 360.0


## Raio ocupado no chão. Copas não contam: só o tronco.
func _radius(model: String, node: Node3D) -> float:
	if not _radii.has(model):
		var radius := 0.6
		if not model.contains("tree") and not model.contains("pine"):
			for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
				var box := mesh.get_aabb()
				radius = maxf(radius, Vector2(box.size.x, box.size.z).length() * 0.42)
		_radii[model] = radius
	return _radii[model]


func _is_free(spot: Vector2, radius: float, road_margin: float) -> bool:
	for item in _keep_clear:
		if spot.distance_to(Vector2(item.x, item.y)) < item.z + radius:
			return false
	for item in _taken:
		if spot.distance_to(Vector2(item.x, item.y)) < item.z + radius:
			return false
	if spot.length() < plaza_clearance + road_margin and radius > 0.45:
		return false
	return _line_distance(_roads, spot) > PATH_CLEARANCE + road_margin and _line_distance(_guard_routes, spot) > GUARD_CLEARANCE + radius


func _line_distance(lines: Array[PackedVector2Array], spot: Vector2) -> float:
	var nearest := INF
	for line in lines:
		for i in line.size() - 1:
			nearest = minf(nearest, spot.distance_to(Geometry2D.get_closest_point_to_segment(spot, line[i], line[i + 1])))
	return nearest


## Negativo dentro das áreas planas; positivo na encosta.
func _distance_to_open(spot: Vector2) -> float:
	var nearest := _line_distance(_roads, spot) - PATH_CLEARANCE
	for flat in _flats:
		nearest = minf(nearest, spot.distance_to(Vector2(flat.x, flat.y)) - flat.z)
	return nearest


func _nearest_item(spot: Vector2) -> float:
	var nearest := INF
	for item in _taken:
		nearest = minf(nearest, spot.distance_to(Vector2(item.x, item.y)))
	return nearest


func _slope(spot: Vector2) -> float:
	var here := Vector3(spot.x, 0.0, spot.y)
	var dx := _data.get_height(here + Vector3.RIGHT) - _data.get_height(here + Vector3.LEFT)
	var dz := _data.get_height(here + Vector3.BACK) - _data.get_height(here + Vector3.FORWARD)
	return Vector2(dx, dz).length() / 2.0
