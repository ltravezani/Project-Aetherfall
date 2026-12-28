extends Node
## Teste da evolução do herói e da vida nas vilas. Execute na raiz do projeto, um mapa por vez:
##   godot --headless --path godot_project res://tests/test_evolucao.tscn -- valen_bastion
## Com "vida" depois do mapa, confere só os moradores e os bichos.

class ErrorCounter extends Logger:
	var count := 0

	func _log_error(_function: String, file: String, _line: int, _code: String, _rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING and not file.contains("rendering/dummy"):
			count += 1


var _failures := 0
var _errors := ErrorCounter.new()
var _world: GameMap


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	process_mode = Node.PROCESS_MODE_ALWAYS
	OS.add_logger(_errors)
	GraphicsQuality.settings_path = "user://teste_evolucao.cfg"
	get_window().size = Vector2i(1152, 648)
	var arguments := OS.get_cmdline_user_args()
	var map_id: String = arguments[0] if not arguments.is_empty() else "valen_bastion"
	var is_full := map_id == "valen_bastion" and not "vida" in arguments
	if is_full:
		_test_rules()
		for player_class: Dictionary in GameDatabase.classes:
			await _test_skills(player_class["id"])
	PlayerSession.class_id = "blade_vanguard"
	PlayerSession.reset()
	# Alguns moradores só chegam depois de uma missão: aqui estão todos.
	for person: Dictionary in GameDatabase.village_life.get(map_id, {}).get("villagers", []):
		if person.get("needs_quest", "") != "" and not person["needs_quest"] in QuestLog.completed:
			QuestLog.completed.append(person["needs_quest"])
	await _load_map(map_id)
	if is_full:
		await _test_screens()
	await _test_life(map_id)
	DirAccess.remove_absolute(GraphicsQuality.settings_path)
	_check(_errors.count == 0, "nenhum erro de script durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _load_map(map_id: String) -> void:
	_world = load(PlayerSession.MAPS[map_id]).instantiate()
	add_child(_world)
	await _seconds(0.6)


func _test_rules() -> void:
	HeroProgress.reset()
	_check(HeroProgress.free_attributes(1) == 0 and HeroProgress.free_attributes(10) == 27, "3 pontos de atributo por nível a partir do 2")
	_check(HeroProgress.free_attributes(60) > HeroProgress.free_attributes(50) and HeroProgress.free_attributes(120) == HeroProgress.free_attributes(110), "os pontos seguem até o nível 110 e param ali")
	_check(not HeroProgress.add_attributes({"str": 19}, 10) and not HeroProgress.add_attributes({"str": 18, "vit": 10}, 10), "limites por atributo e de total são respeitados")
	_check(HeroProgress.add_attributes({"str": 10, "vit": 5}, 10) and HeroProgress.free_attributes(10) == 12, "aplicar gasta os pontos")
	var bonus := HeroProgress.bonus()
	_check(is_equal_approx(bonus["attack"], 5.0) and is_equal_approx(bonus["health"], 20.0), "força dá ataque à Vanguarda e vitalidade dá vida")
	_check(HeroProgress.free_skill_points(10) == 5 and HeroProgress.raise_skill("sk_twisting_slash", 10) and HeroProgress.free_skill_points(10) == 4, "1 ponto de habilidade a cada 2 níveis")
	Inventory.gold = 1000
	_check(HeroProgress.reset_group("attributes", 10) and Inventory.gold == 1000, "refazer é grátis até o nível 10")
	_check(HeroProgress.reset_group("skills", 11) and Inventory.gold == 560 and HeroProgress.rank("sk_twisting_slash") == 1, "depois custa ouro")
	var slime := GameDatabase.get_monster_by_id("slime_aether")
	PlayerSession.level = 10
	for i in 100:
		HeroProgress.record_kill(slime)
	PlayerSession.level = 1
	_check(HeroProgress.bestiary_level("slime_aether") == 0 and HeroProgress.weapon_level() == 0 and HeroProgress.free_mastery_points(1) == 0, "derrotar monstros não dá pontos de maestria")
	_check(HeroProgress.free_mastery_points(10) == 5, "1 ponto de maestria a cada 2 níveis")
	_check(HeroProgress.raise_mastery("weapon", 10) and HeroProgress.raise_mastery("slime_aether", 10) and HeroProgress.free_mastery_points(10) == 3, "o ponto vai para a arma ou para uma espécie")
	for i in 3:
		HeroProgress.raise_mastery("slime_aether", 10)
	_check(HeroProgress.bestiary_level("slime_aether") == 3 and HeroProgress.free_mastery_points(10) == 1 and not HeroProgress.raise_mastery("slime_aether", 10), "o bestiário para no grau III")
	_check(not HeroProgress.raise_mastery("weapon", 2), "sem pontos, nada sobe")
	_check(HeroProgress.worn_titles == (["ttl_orchard"] as Array[String]) and HeroProgress.bonus()["gold"] > 0.0, "o primeiro título é conquistado e já vale")
	_check(not HeroProgress.swear("oath_wall", 19) and HeroProgress.swear("oath_wall", 20) and not HeroProgress.swear("oath_execution", 20), "juramento no nível 20, um só")
	var offer := HeroProgress.offer_contract(5)
	HeroProgress.accept_contract()
	var gold := Inventory.gold
	for i in int(offer["count"]):
		HeroProgress.record_kill(GameDatabase.get_monster_by_id(offer["monster_id"]))
	_check(HeroProgress.contract.is_empty() and Inventory.gold == gold + int(offer["gold"]), "contrato cumprido paga o combinado")
	HeroProgress.raise_skill("sk_valen_leap", 10)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(HeroProgress.to_data()))
	var before := HeroProgress.bonus()
	HeroProgress.from_data(saved)
	_check(HeroProgress.bonus() == before and HeroProgress.rank("sk_valen_leap") == 2 and HeroProgress.worn_titles == (["ttl_orchard"] as Array[String]), "a evolução volta igual do arquivo salvo")
	HeroProgress.from_data({})
	_check(HeroProgress.titles.is_empty() and HeroProgress.free_attributes(5) == 12, "partida antiga, sem evolução, abre e ganha os pontos do nível")
	HeroProgress.reset()


## Usa cada habilidade no nível 5 e no 10 contra um alvo, para o marco de todas rodar de verdade.
func _test_skills(class_id: String) -> void:
	PlayerSession.reset(class_id)
	PlayerSession.level = 20
	await _load_map("valen_bastion")
	var combat := _world.player.combat
	var weak: Array = combat.skills.map(func(skill: Dictionary) -> float: return skill["power_ratio"])
	for skill in combat.skills:
		HeroProgress.ranks[skill["id"]] = 5
	HeroProgress.changed.emit()
	_check(range(4).all(func(i: int) -> bool: return combat.skills[i]["has_milestone"] and combat.skills[i]["power_ratio"] >= weak[i]), "%s: nível 5 libera os marcos" % class_id)
	_world.player.global_position = _world.ground_point([0, 0, 40]) + Vector3.UP * 0.2
	await _seconds(0.2)
	for i in combat.skills.size():
		var monster: Monster = MonsterSpawner.MONSTER_SCENE.instantiate()
		monster.setup("corrupted_treant", _world.player.global_position, 30.0)
		monster.position = _world.ground_point([_world.player.global_position.x, 0, _world.player.global_position.z + 1.8])
		_world.add_child(monster)
		await _seconds(0.1)
		combat.add_fury(100.0)
		_world.player.health.current = _world.player.health.maximum * 0.5
		var used := combat.use_skill(i)
		await _seconds(3.4)
		if not used:
			_check(false, "%s: %s foi usada" % [class_id, combat.skills[i]["name"]])
		else:
			_check(true, "%s: %s com o marco roda sem erro" % [class_id, combat.skills[i]["name"]])
		if is_instance_valid(monster):
			monster.queue_free()
	_world.queue_free()
	await get_tree().process_frame


func _test_screens() -> void:
	_world.player.combat.level = 24
	PlayerSession.level = 24
	var panel: HeroPanel = _world.hero_panel
	panel.open()
	for page: String in HeroPanel.PAGES:
		panel.show_page(page)
		await _seconds(0.1)
		_check(get_viewport().get_visible_rect().encloses(panel._frame.get_global_rect()), "página %s cabe na tela: %s" % [page, panel._frame.size])
	panel.close()
	var chat := _world.hud.chat
	var tracker := _world.hud.tracker
	_check(not chat.get_global_rect().intersects(tracker.get_global_rect()), "chat e missões não se sobrepõem")
	_check(tracker.get_global_rect().position.y >= _world.hud.minimap.get_global_rect().end.y - 1.0, "missões ficam abaixo do minimapa")
	var lines := PlayerSession.chat.size()
	Inventory.add_drop({"kind": "potion", "name": "Poção de vida", "color": Color.WHITE})
	_world.hud.show_notice("teste")
	_check(PlayerSession.chat.size() == lines + 2, "itens e avisos vão para o chat")
	_check(_world.weather != null and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN or DisplayServer.get_name() == "headless", "o ponteiro é o do jogo")


func _test_life(map_id: String) -> void:
	var life: Dictionary = GameDatabase.village_life[map_id]
	_check(_world.life.villagers.size() == life["villagers"].size() and not _world.life.critters.is_empty(), "%s: moradores e bichos no mapa" % map_id)
	# Procura todos os trechos das rotinas, sem poupar tempo de quadro.
	_world.life.path_budget = 12000
	for villager in _world.life.villagers:
		for i in (villager.person["stops"] as Array).size():
			_world.life.route(villager, i, (i + 1) % (villager.person["stops"] as Array).size())
	var limit := Time.get_ticks_msec() + 45000
	while not _world.life._wanted.is_empty() and Time.get_ticks_msec() < limit:
		await get_tree().physics_frame
	_check(_world.life._wanted.is_empty(), "todos os trechos foram procurados")
	var lost: PackedStringArray = []
	for villager in _world.life.villagers:
		var stops: Array = villager.person["stops"]
		for i in stops.size():
			var path: PackedVector2Array = _world.life.route(villager, i, 0)
			var goal: Array = stops[(i + 1) % stops.size()]["at"]
			if path.is_empty() or path[-1].distance_to(Vector2(goal[0], goal[1])) > 2.0:
				lost.append("%s para %s (parou em %s)" % [villager.person["name"], goal, path[-1] if not path.is_empty() else Vector2.INF])
	_check(lost.is_empty(), "os moradores chegam a todas as paradas %s" % ", ".join(lost))
	if _world.life.villagers.is_empty():
		return
	var friend := _world.life.villagers[0]
	_world.player.global_position = friend.global_position + Vector3(1.0, 0.2, 0.0)
	await _seconds(1.0)
	_check(friend.visible and friend.process_mode != Node.PROCESS_MODE_DISABLED, "quem está perto aparece")
	var said := PlayerSession.chat.size()
	friend.interact(_world.player)
	_check(friend.is_talking() and PlayerSession.chat.size() == said + 1, "o morador responde ao cumprimento, também no chat")
	_world.player.global_position = _world.ground_point([friend.global_position.x + 60.0, 0, friend.global_position.z]) + Vector3.UP * 0.3
	await _seconds(0.8)
	_check(not friend.visible, "quem está longe para de ser desenhado")


func _seconds(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _check(passed: bool, text: String) -> void:
	print("[%s] %s" % ["OK" if passed else "FALHA", text])
	if not passed:
		_failures += 1
