extends Node
## Teste automático dos mapas cheios: peças, baús escondidos, caminhos livres, clima e armaduras visíveis.
##   godot --headless --path godot_project res://tests/test_mapas_vivos.tscn -- valen_bastion
## Sem argumento, passa pelos quatro mapas.

var _failures := 0


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	process_mode = Node.PROCESS_MODE_ALWAYS
	GraphicsQuality.settings_path = "user://teste_ajustes.cfg"
	var tree := get_tree()
	await tree.process_frame
	tree.current_scene = null
	var ids: Array = OS.get_cmdline_user_args()
	if ids.is_empty():
		ids = PlayerSession.MAPS.keys()
	for id: String in ids:
		print("== ", id)
		PlayerSession.opened.clear()
		PlayerSession.travel("", id)
		await tree.scene_changed
		await tree.create_timer(1.5).timeout
		var map := tree.current_scene as GameMap
		map.player.health.maximum = 1e6
		map.player.health.current = 1e6
		_check_pieces(map)
		_check_paths(map)
		await _check_chests(map)
		await _check_weather(map)
	await _check_armor(tree.current_scene as GameMap)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	tree.quit(_failures)


func _check_pieces(map: GameMap) -> void:
	var pieces := map.detail.pieces
	var kinds: Dictionary[String, bool] = {}
	for piece in pieces:
		kinds[piece.kind] = true
	_check(pieces.size() >= (20 if map.terrain != null else 9) and kinds.size() >= 5, "%d conjuntos, %d tipos" % [pieces.size(), kinds.size()])
	var nearest := INF
	for piece in pieces:
		for list: String in ["npcs", "portals"]:
			for entry: Dictionary in map.map[list]:
				nearest = minf(nearest, Vector2(piece.position.x - entry["pos"][0], piece.position.z - entry["pos"][2]).length() - SetPiece.REACH[piece.kind])
	_check(nearest > 4.0, "NPCs e portais com espaço livre (%.1f m)" % nearest)


## Tudo o que dava para alcançar a pé continua ao alcance, e os baús também.
func _check_paths(map: GameMap) -> void:
	var goals: Array[Array] = []
	for chest in map.detail.chests:
		goals.append([chest.name, Vector2(chest.position.x, chest.position.z), 2.6])
	for list: String in ["npcs", "portals"] if map.terrain != null else []:
		for entry: Dictionary in map.map[list]:
			goals.append([entry.get("id", entry.get("to_map", list)), Vector2(entry["pos"][0], entry["pos"][2]), 3.0])
	var from := Vector2(map.spawn_point.x, map.spawn_point.z)
	for goal in goals:
		var finder := PathFinder.new(map, from, goal[1], goal[2])
		while not finder.finished:
			finder.advance(200000)
		_check(finder.reached, "caminho até %s" % goal[0])


func _check_chests(map: GameMap) -> void:
	_check(map.detail.chests.size() == MapDetail.TREASURES[map.map_id][0], "%d baús escondidos" % map.detail.chests.size())
	var chest := map.detail.chests[0]
	var drops := map.find_children("*", "LootDrop", true, false).size()
	chest.interact(map.player)
	await get_tree().process_frame
	_check(PlayerSession.opened.size() == 1 and map.find_children("*", "LootDrop", true, false).size() >= drops + 3, "baú solta ouro, gema e equipamento")
	chest.interact(map.player)
	await get_tree().process_frame
	_check(PlayerSession.opened.size() == 1, "baú abre uma vez só")


func _check_weather(map: GameMap) -> void:
	var weather := map.weather
	GraphicsQuality.set_option("weather", true)
	var environment := (map.get_node("WorldEnvironment") as WorldEnvironment).environment
	weather.set_strong(true)
	await get_tree().create_timer({"ash": 2.0, "dusk": 4.0}.get(weather.kind, 14.5)).timeout
	_check(weather.strength > 0.9, "clima forte (%.2f)" % weather.strength)
	_check(weather._emitters.keys().any(func(emitter: GPUParticles3D) -> bool: return emitter.emitting), "partículas no ar")
	if weather.kind == "rain":
		weather.strike()
		await get_tree().create_timer(1.5).timeout
	elif weather.kind == "ash":
		weather.quake()
	GraphicsQuality.set_option("weather", false)
	await get_tree().process_frame
	_check(not weather.visible and weather.strength == 0.0 and is_equal_approx(environment.ambient_light_energy, weather._ambient_energy), "opção desliga o clima")
	GraphicsQuality.set_option("weather", true)


func _check_armor(map: GameMap) -> void:
	var model: Node3D = map.player.get_node("Model")
	var armor := ArmorVisual.new()
	armor.setup_on(model)
	for id in ArmorVisual.STYLES:
		var worn := {}
		for item: Dictionary in GameDatabase.equipment:
			if item["slot"] in ArmorVisual.PLACES and ArmorVisual.style_of(item["id"]) == id:
				worn[item["slot"]] = {"item_id": item["id"], "level": 9}
		armor.show_items(worn)
		var pieces := 1 if id.begins_with("unq_") else 4 if id == "traveler" else 5
		_check(worn.size() == pieces and worn.keys().all(func(place: String) -> bool: return armor.is_shown(place)), "conjunto %s aparece inteiro" % id)
	armor.show_items({})
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not armor.is_shown() and model.find_children("Armor*", "MeshInstance3D", true, false).size() == map.player.combat._armor.nodes().size(), "sem armadura, as peças saem")


func _check(passed: bool, what: String) -> void:
	print("[%s] %s" % ["OK" if passed else "FALHA", what])
	if not passed:
		_failures += 1
