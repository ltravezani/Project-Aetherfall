extends Node
## Teste automático do Sprint 2: terreno, NPCs e diálogos. Execute na raiz do projeto:
##   godot --headless --path godot_project res://tests/test_sprint2.tscn

const WORLD := preload("res://scenes/world/valen_bastion.tscn")
const CELL := 2.0
const HALF := 254.0
const MAX_SLOPE := 1.0  # 45 graus, o limite que o jogador sobe

var _failures := 0


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	var world := WORLD.instantiate()
	add_child(world)
	await _frames(20)
	var map := GameDatabase.get_map_by_id("valen_bastion")
	_test_terrain(world, map)
	_test_npcs(world, map)
	_test_spawn_view(world)
	_test_dressing(world, map)
	await _test_dialogue(world)
	await _test_guards(world)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _test_terrain(world: Node, map: Dictionary) -> void:
	var data: Terrain3DData = world.terrain.data
	_check(data.get_region_count() == 4, "terreno de 512×512 m em 4 regiões")

	var reached := _flood_fill(data)
	var targets: Array = map["npcs"] + map["pois"] + map["portals"]
	var unreachable: Array[String] = []
	for target: Dictionary in targets:
		if not reached.has(_cell(target["pos"][0], target["pos"][2])):
			unreachable.append(target.get("name", target.get("label", "?")))
	_check(unreachable.is_empty(), "NPCs, pontos e portais alcançáveis a pé %s" % [unreachable])

	var limit := int(HALF / CELL)
	var at_border := reached.keys().filter(func(cell: Vector2i) -> bool: return maxi(absi(cell.x), absi(cell.y)) >= limit)
	_check(at_border.is_empty(), "montanhas fecham a borda do mapa (%d células na borda)" % at_border.size())
	print("     área percorrível: %d m²" % int(reached.size() * CELL * CELL))

	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var wrong: Array[String] = []
	for target: Dictionary in targets:
		var point: Vector3 = world.ground_point(target["pos"]) + Vector3(6.3, 0.0, 6.4)
		point.y = data.get_height(point)
		var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 3.0, point + Vector3.DOWN * 3.0, 1)
		var hit := space.intersect_ray(query)
		if hit.is_empty() or absf(hit["position"].y - point.y) > 0.2:
			wrong.append("%s: %s" % [point, hit.get("position", "sem colisão")])
	_check(wrong.is_empty(), "colisão do terreno coincide com a altura %s" % [wrong])


## Cenário: nada barra os caminhos e nenhum ponto fica longe de algo interessante.
func _test_dressing(world: Node, map: Dictionary) -> void:
	var dressing: Node3D = world.get_node("Dressing")
	var empty: Array[String] = []
	for area: String in ["Praca", "Mercado", "Forja", "PomarInvadido", "TorreDeVigia", "Jardim", "Biblioteca", "Estabulo", "PatioDeTreino", "PortaoNorte"]:
		if not dressing.has_node(area) or dressing.get_node(area).get_child_count() < 10:
			empty.append(area)
	_check(empty.is_empty(), "todos os pontos de interesse têm construções e objetos %s" % [empty])

	var blocked: Array[String] = []
	for route: PackedVector2Array in world.guard_routes:
		for i in route.size() - 1:
			for step in ceili(route[i].distance_to(route[i + 1]) / 0.5):
				var point := route[i].move_toward(route[i + 1], step * 0.5)
				var obstacle := _obstacle(world, point, 0.35)
				if obstacle != "":
					blocked.append("%s em %s" % [obstacle, point])
	_check(blocked.is_empty(), "rondas dos guardas livres %s" % [blocked.slice(0, 4)])

	var reached := _flood_fill(world.terrain.data, world)
	var unreachable: Array[String] = []
	for target: Dictionary in map["npcs"] + map["portals"]:
		var spot := Vector2(target["pos"][0], target["pos"][2])
		var near := reached.keys().any(func(cell: Vector2i) -> bool: return (Vector2(cell) * CELL).distance_to(spot) < 2.5)
		if not near:
			unreachable.append(target.get("name", target.get("label", "?")))
	_check(unreachable.is_empty(), "NPCs e portais alcançáveis com o cenário montado %s" % [unreachable])
	print("     área percorrível com o cenário: %d m²" % int(reached.size() * CELL * CELL))

	var limit: float = map["density_rule"]["max_empty_radius_meters"]
	var items := PackedVector2Array()
	for area in dressing.get_children():
		for item: Node3D in area.get_children():
			items.append(Vector2(item.global_position.x, item.global_position.z))
	var worst := 0.0
	var worst_cell := Vector2i.ZERO
	for cell: Vector2i in reached:
		var nearest := INF
		for item in items:
			nearest = minf(nearest, item.distance_squared_to(Vector2(cell) * CELL))
		if nearest > worst:
			worst = nearest
			worst_cell = cell
	_check(sqrt(worst) <= limit, "nenhum vazio maior que %d m (maior: %.1f m em %s)" % [limit, sqrt(worst), Vector2(worst_cell) * CELL])


## Ao entrar no jogo, a câmera precisa da distância toda e nenhum telhado pode cobrir a tela.
func _test_spawn_view(world: Node) -> void:
	var arm: SpringArm3D = world.player.camera_rig.get_node("SpringArm3D")
	_check(arm.get_hit_length() > arm.spring_length - 0.5, "câmera livre na chegada (%.1f de %.1f m)" % [arm.get_hit_length(), arm.spring_length])


## Nome do que ocupa o ponto na altura do corpo do jogador, sem contar o terreno.
func _obstacle(world: Node, spot: Vector2, radius: float) -> String:
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = 1.2
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1 | 16
	var height: float = world.terrain.data.get_height(Vector3(spot.x, 0.0, spot.y))
	query.transform.origin = Vector3(spot.x, height + 1.1, spot.y)
	for hit: Dictionary in world.get_world_3d().direct_space_state.intersect_shape(query, 8):
		if hit["collider"] is StaticBody3D and world.get_node("Dressing").is_ancestor_of(hit["collider"]):
			return hit["collider"].get_parent().name
	return ""


func _test_npcs(world: Node, map: Dictionary) -> void:
	_check(world.npcs.size() == 8, "8 NPCs posicionados")
	_check(world.find_children("*", "MapPortal", true, false).size() == 2, "2 portais posicionados")
	var problems: Array[String] = []
	for data: Dictionary in map["npcs"]:
		var npc: Npc = world.npcs[data["id"]]
		if absf(npc.global_position.y - world.terrain.data.get_height(npc.global_position)) > 0.05:
			problems.append("%s fora do chão" % data["id"])
		if not npc.character.animation_player.is_playing():
			problems.append("%s sem animação" % data["id"])
		if not NpcLooks.LOOKS.has(data["id"]):
			problems.append("%s sem aparência própria" % data["id"])
	_check(problems.is_empty(), "NPCs no chão, animados e com aparência própria %s" % [problems])
	_check(world.npcs["npc_guild_captain_kael"].get_node("Icon").text == Npc.QUEST_ICON, "Kael mostra ícone de missão")
	_check(world.npcs["npc_blacksmith_garin"].get_node("Icon").text == Npc.TALK_ICON, "Garin mostra ícone de conversa")


func _test_dialogue(world: Node) -> void:
	var player: Player = world.player
	var panel: DialoguePanel = world.dialogue_panel
	var kael: Npc = world.npcs["npc_guild_captain_kael"]
	_check(player.interaction_target == null, "sem alvo longe dos NPCs")
	player.global_position = kael.global_position + Vector3(0.0, 0.1, 1.6)
	await _frames(10)
	_check(player.interaction_target == kael, "Kael vira o alvo de perto")

	await _press(KEY_E)
	_check(panel.is_open() and not player.input_enabled, "E abre a conversa e trava o jogador")
	_check(panel._text_label.text == GameDatabase.get_dialogue(kael.npc_id)["greeting"], "saudação lida do JSON")
	await _press(KEY_3)
	_check(panel._text_label.text == GameDatabase.lore["premise"], "tecla 3 responde sobre os cristais")
	await _press(KEY_1)
	_check(panel._choices_box.get_child_count() == 3, "Voltar mostra as opções de novo")
	await _press(KEY_2)
	_check(not HeroProgress.contract_offer.is_empty() and panel._text_label.text.begins_with(HeroProgress.contract_text(HeroProgress.contract_offer)), "o mural de caçadas oferece um contrato")
	await _press(KEY_ESCAPE)
	_check(not panel.is_open() and player.input_enabled, "Esc encerra e libera o jogador")

	var broken: Array[String] = []
	for npc: Npc in world.npcs.values():
		if not panel.open(npc.npc_id) or panel._text_label.text.is_empty():
			broken.append(npc.npc_id)
		panel.hide()
	_check(broken.is_empty(), "todos os NPCs têm conversa %s" % [broken])


func _test_guards(world: Node) -> void:
	var guards := world.find_children("*", "PatrolGuard", true, false)
	var before := guards.map(func(guard: Node3D) -> Vector3: return guard.global_position)
	await _frames(60)
	var walking := 0
	for i in guards.size():
		walking += int(guards[i].global_position.distance_to(before[i]) > 1.0)
	_check(guards.size() == 3 and walking == 3, "3 guardas em ronda (%d andando)" % walking)


## Células de 2 m alcançáveis a partir da praça sem passar por rampas acima de 45 graus.
## Com o mundo informado, os objetos do cenário também barram a passagem.
func _flood_fill(data: Terrain3DData, world: Node = null) -> Dictionary[Vector2i, bool]:
	var start := _cell(0.0, 10.0)
	var reached: Dictionary[Vector2i, bool] = {start: true}
	var heights: Dictionary[Vector2i, float] = {start: _height(data, start)}
	var queue: Array[Vector2i] = [start]
	var limit := int(HALF / CELL)
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			if reached.has(next) or maxi(absi(next.x), absi(next.y)) > limit:
				continue
			if not heights.has(next):
				heights[next] = _height(data, next)
			if absf(heights[next] - heights[cell]) / CELL <= MAX_SLOPE and (world == null or _obstacle(world, Vector2(next) * CELL, 0.4) == ""):
				reached[next] = true
				queue.append(next)
	return reached


func _height(data: Terrain3DData, cell: Vector2i) -> float:
	return data.get_height(Vector3(cell.x * CELL, 0.0, cell.y * CELL))


func _cell(x: float, z: float) -> Vector2i:
	return Vector2i(roundi(x / CELL), roundi(z / CELL))


func _press(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await _frames(2)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	print("[%s] %s" % ["OK" if condition else "FALHA", description])
	if not condition:
		_failures += 1
