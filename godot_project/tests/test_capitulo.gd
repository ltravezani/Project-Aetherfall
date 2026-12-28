extends "res://tests/test_sylvara.gd"
## Teste do Capítulo 2, "O Exército sob o Gelo": sinais, orientação, zonas novas, missões e o chefe Alarico.
##   godot --headless --path godot_project res://tests/test_capitulo.tscn
## Para rodar só uma parte: acrescente "-- sinais", "-- historia" ou "-- alarico".

const TOWER_QUEST := "q_main_05_lost_tower"
const LAST_QUEST := "q_main_10_promised_spring"


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	OS.add_logger(_errors)
	Engine.physics_ticks_per_second = 60 * SPEED
	Engine.max_physics_steps_per_frame = 8 * SPEED
	Engine.time_scale = SPEED
	seed(21)
	await get_tree().process_frame
	get_tree().current_scene = null
	var parts := OS.get_cmdline_user_args()
	for part in parts if not parts.is_empty() else PackedStringArray(["sinais", "historia", "alarico"]):
		await call("_test_" + part)
	_check(_errors.count == 0, "nenhum erro durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(mini(_failures, 1))


## Começa em um mapa com a história concluída até "last", inclusive.
func _begin(map_id: String, level: int, last: String) -> void:
	PlayerSession.reset()
	Inventory.reset()
	QuestLog.reset()
	PlayerSession.level = level
	for quest: Dictionary in GameDatabase.quests:
		if quest["id"] <= last or quest["id"] in ["q_side_01_first_upgrade", "q_side_02_corrupted_roots"]:
			QuestLog.completed.append(quest["id"])
	get_tree().change_scene_to_file(PlayerSession.MAPS[map_id])
	await _wait_map(map_id)
	_world.player.health.maximum = 9999999.0
	_world.player.health.current = 9999999.0


func _finish(quest: Dictionary) -> void:
	for objective: Dictionary in quest["objectives"]:
		for i in int(objective["count"]):
			QuestLog.notify(objective["kind"], objective["target_id"])


func _test_sinais() -> void:
	await _begin("valen_bastion", 1, "")
	var kael: Npc = _world.npcs["npc_guild_captain_kael"]
	_check(QuestLog.signs_for_npc(kael.npc_id) == [["!", QuestLog.MAIN_COLOR], ["!", QuestLog.SIDE_COLOR]], "o Kael começa com ! vermelho da história e ! amarelo do contrato")
	_check(kael._icon.modulate == QuestLog.MAIN_COLOR and kael._second_icon.visible and kael._icon.offset.x < 0.0, "os dois sinais aparecem lado a lado sobre ele")
	var lowest := INF
	for i in 70:
		await _frames(1)
		lowest = minf(lowest, kael._icon.position.y - kael._icon.font_size * kael._icon.pixel_size * 0.4)
	_check(lowest > kael._name_label.position.y + 0.1 and kael._icon.render_priority > kael._name_label.render_priority, "no sobe e desce, o ! nunca encosta no nome nem passa para trás dele")
	var posts := _world.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is Signpost)
	_check(posts.size() == 5 and posts.all(func(post: Signpost) -> bool: return post.text != "" and post.get_node("Board/Text").text == post.text), "as cinco placas da cidade têm o texto na tábua larga")
	_check(_world.detail.chests.size() > 0 and _world.detail.chests.all(func(chest: CryptObject) -> bool: return not chest.has_node("Aura")), "os baús do mapa ficam sem aura")
	var marks := _world.hud.minimap.markers().filter(func(marker: Array) -> bool: return marker[2] == kael.display_name)
	_check(marks.size() == 1 and marks[0][3].size() == 2, "e também no mapa")
	HeroProgress.offer_contract(1)
	HeroProgress.accept_contract()
	_check(QuestLog.signs_for_npc(kael.npc_id) == [["!", QuestLog.MAIN_COLOR]] and not kael._second_icon.visible, "com um contrato em andamento, o ! amarelo some")
	for giver: String in ["npc_ranger_sylph", "npc_commander_valerie"]:
		_check(DialoguePanel.HUNT_CHOICE in GameDatabase.get_dialogue(giver)["choices"], "%s também tem mural de caçadas" % QuestLog.npc_name(giver))
	for i in 40:
		HeroProgress.contract_offer = {}
		if "needs_quest" in "%s" % [_zone_of(HeroProgress.offer_contract(45)["monster_id"])]:
			_check(false, "contrato de espécie que ainda não apareceu")
			break


func _zone_of(monster_id: String) -> Dictionary:
	for map: Dictionary in GameDatabase.maps:
		for zone: Dictionary in map["spawn_zones"]:
			if zone["monster_id"] == monster_id:
				return zone
	return {}


func _test_historia() -> void:
	# Entregar a missão da Torre conta o fim do capítulo e abre o seguinte.
	await _begin("frostspire_citadel", 36, "q_main_04_frozen_wings")
	_check(not _world.spawners.has("thawed_soldier") and _world.horn.visible == false, "antes do fim da Torre, o lago está quieto")
	var tower := GameDatabase.get_quest_by_id(TOWER_QUEST)
	QuestLog.accept(tower)
	_finish(tower)
	_world._on_talk_requested(_world.npcs[tower["turnin_npc_id"]])
	_check(QuestLog.turn_in(tower), "missão da Torre entregue")
	_world.dialogue_panel.close()
	await _frames(5)
	var story := _world.story_panel
	_check(story.visible and get_tree().paused and story._pages.size() == 3, "a conversa termina e a história do inverno é contada")
	for i in 3:
		story.advance()
	_check(not story.visible and not get_tree().paused, "três páginas depois, o jogo continua")
	var first := _world.hud.tracker.listed_quest(0)
	_check(first.get("id") == "q_main_06_cracked_lake" and _world.hud.tracker.goal_of(first)["id"] == "npc_commander_valerie", "a lista já mostra a missão nova, com a Valerie")
	_check(_world.hud.tracker.listed_quest(1).get("id") == "q_side_03_drowned_plates", "e a secundária do Borin")
	_check(QuestLog.signs_for_npc("npc_commander_valerie")[0] == ["!", QuestLog.MAIN_COLOR] and QuestLog.signs_for_npc("npc_smith_borin") == [["!", QuestLog.SIDE_COLOR]], "vermelho na Valerie, amarelo no Borin")
	await _frames(30)
	var soldiers := _world.spawners["thawed_soldier"].alive()
	_check(soldiers.size() == 7 and soldiers[0].data["level"] == _world.player.combat.level, "sete soldados saem na margem, no nível do herói")
	for monster in soldiers:
		var at := Vector2(monster.global_position.x, monster.global_position.z)
		_check(_world.detail.is_open(at) and at.distance_to(Vector2(125, -40)) > 30.0, "  em chão alcançável, longe da arena %s" % at)
	QuestLog.accept(first)
	_alt(KEY_1)
	await _wait_travel()
	var soldier := _world._nearest_monster("thawed_soldier")
	_check(soldier.global_position.distance_to(_world.player.global_position) < 12.0, "Alt+1 leva até eles")
	await _fight("thawed_soldier")
	_finish(first)
	_alt(KEY_1)
	await _wait_travel()
	_check(_near_npc("npc_hermit_kuro"), "e depois até o Kuro, fora do meio do lago")
	QuestLog.turn_in(first)
	_world.dialogue_panel.close()

	# Os outros três mapas.
	for step: Array in [["sylvara_canopy", 40, "q_main_07_voices_in_water", "drowned_archer"], ["valen_bastion", 43, "q_main_08_north_gate", "siege_breaker"], ["lost_tower", 46, "q_main_09_princes_name", "royal_guard"]]:
		var quest := GameDatabase.get_quest_by_id(step[2])
		await _begin(step[0], step[1], quest["prerequisite_quest_id"])
		await _frames(30)
		_check(_world.spawners[step[3]].alive().size() == _world.spawners[step[3]].max_alive, "%s: %d %s" % [step[0], _world.spawners[step[3]].alive().size(), GameDatabase.get_monster_by_id(step[3])["name"]])
		for monster in _world.spawners[step[3]].alive():
			var at := Vector2(monster.global_position.x, monster.global_position.z)
			_check(_world.has_floor(at) and (_world.terrain == null or _world.detail.is_open(at)), "  em chão alcançável %s" % at)
		_check(QuestLog.accept(quest), "aceita %s" % quest["title"])
		# O caminho segue objetivo por objetivo até a entrega.
		for i in quest["objectives"].size():
			var objective: Dictionary = quest["objectives"][i]
			_check(not _world.hud.tracker.goal_of(quest).is_empty(), "  há caminho para: %s" % objective["description"])
			if objective["kind"] == "kill":
				_alt(KEY_1)
				await _wait_travel()
				_check(_world._nearest_monster(step[3]).global_position.distance_to(_world.player.global_position) < 13.0, "  Alt+1 chega até eles")
				await _fight(step[3])
			for k in int(objective["count"]):
				QuestLog.notify(objective["kind"], objective["target_id"])
		_check(not _world.hud.tracker.goal_of(quest).is_empty() and QuestLog.turn_in(quest), "  e para a entrega")


func _test_alarico() -> void:
	await _begin("frostspire_citadel", 49, "q_main_09_princes_name")
	var citadel := _world
	var player := citadel.player
	var horn: LakeHorn = citadel.horn
	var quest := GameDatabase.get_quest_by_id(LAST_QUEST)
	_check(horn.visible and not horn.can_call(), "a trompa só atende com a missão aceita")
	QuestLog.accept(quest)
	_alt(KEY_1)
	await _wait_travel()
	_check(player.global_position.distance_to(horn.global_position) < 8.0, "Alt+1 leva até a trompa")
	player.input_enabled = false
	await _call(horn)
	var boss := horn.boss
	_check(boss != null and boss.is_engaged and citadel.hud._boss_box.visible and GameAudio.current == "alaric", "a trompa chama Alarico, com música própria")
	_check(citadel.spawners["frost_lancer"].alive().is_empty() and not horn.visible, "e os lanceiros deixam o lago")

	# Fase 1: a fileira fere em toda parte, menos na faixa livre.
	var hold := func() -> void:
		boss._busy_left = 99.0
		boss._special_left = 99.0
		boss._cancel_telegraph()
		boss._enter(Monster.State.CHASE)
	hold.call()
	boss._pending.clear()
	boss._clear_marks()
	var hits: Array[float] = []
	for in_free: bool in [true, false]:
		player.global_position = horn.global_position + Vector3(0, 0.1, 6)
		player.health.current = player.health.maximum
		boss._start_march()
		boss._run_pending(AlaricBoss.MARCH_WARNING + 0.1)
		var lane: int = boss._march["free"]
		var place: Transform3D = boss._march["place"]
		player.global_position = place * Vector3(boss._lane_x(lane if in_free else lane + 1), 0.1, 0.0)
		var last := player.global_position
		while not boss._march.is_empty():
			hold.call()
			player.global_position = last
			await get_tree().physics_frame
		hits.append(player.health.maximum - player.health.current)
	_check(hits[0] == 0.0 and hits[1] > 0.0, "a marcha poupa a faixa livre e fere ao lado dela (%d)" % hits[1])

	# Fase 2: o gelo estoura onde o herói estava.
	boss.health.current = boss.health.maximum * 0.6
	await _frames(3)
	_check(boss.phase == 1, "fase 2 aos 65%")
	boss._pending.clear()
	hold.call()
	player.health.current = player.health.maximum
	boss._crack(3)
	await _until_calm(boss, hold)
	_check(player.health.current < player.health.maximum, "parado, o herói é atingido pelo gelo rachado")

	# Fase 3: a onda só poupa quem está na abertura.
	boss.health.current = boss.health.maximum * 0.25
	await _frames(3)
	_check(boss.phase == 2, "fase 3 aos 30%")
	boss._pending.clear()
	hits.clear()
	for in_gap: bool in [true, false]:
		player.health.current = player.health.maximum
		player.global_position = boss.global_position + Vector3(0, 0.1, 10)
		boss._start_rings(1)
		var ring: Dictionary = boss._rings._rings[0]
		var angle: float = ring["gap"] + (0.0 if in_gap else 1.0)
		var spot := boss.global_position + Vector3(sin(angle), 0.0, cos(angle)) * 10.0
		while boss._rings.is_running():
			hold.call()
			player.global_position = spot + Vector3.UP * 0.1
			await get_tree().physics_frame
		hits.append(player.health.maximum - player.health.current)
	_check(hits[0] == 0.0 and hits[1] > 0.0, "a onda poupa a abertura e fere fora dela (%d)" % hits[1])

	# Fugir recomeça do zero, com a trompa de volta.
	player.global_position = citadel.ground_point([60.0, 0.0, -45.0]) + Vector3.UP * 0.2
	await _frames(20)
	_check(horn.boss == null and horn.visible and horn.can_call() and not citadel.hud._boss_box.visible, "fugir encerra a luta, e a trompa volta a atender")
	player.global_position = horn.global_position + Vector3(0, 0.1, 3)
	await _call(horn)
	boss = horn.boss
	boss.health.take_damage(99999999.0, false, player)
	await _frames(20)
	_check(QuestLog.state(quest) == QuestLog.State.READY and horn.boss == null and horn.rest_left() > 0.0, "vencer conclui o objetivo, e a trompa descansa")
	player.input_enabled = true
	citadel._on_talk_requested(citadel.npcs["npc_keeper_nea"])
	_check(QuestLog.turn_in(quest), "missão final entregue à Nea")
	citadel.dialogue_panel.close()
	await _frames(5)
	_check(citadel.story_panel.visible, "o fim do capítulo é contado")
	citadel.story_panel.close()
	_check(Inventory.items.any(func(item: Dictionary) -> bool: return item["item_id"] == "wpn_spring_oath"), "a Jura da Primavera está na mochila")

	# Sem missão nenhuma, a lista continua a orientar.
	for left: Dictionary in GameDatabase.quests:
		if not left["id"] in QuestLog.completed:
			QuestLog.completed.append(left["id"])
	QuestLog.changed.emit()
	for map_id: String in ["frostspire_citadel", "valen_bastion", "crypt_of_embers", "lost_tower"]:
		if map_id != "frostspire_citadel":
			get_tree().change_scene_to_file(PlayerSession.MAPS[map_id])
			await _wait_map(map_id)
		var tracker := _world.hud.tracker
		var names: Array = tracker._listed.map(func(entry: Dictionary) -> String: return entry["title"])
		_check(names.size() >= 3 and tracker._listed.all(func(entry: Dictionary) -> bool: return not tracker.goal_of(entry).is_empty()), "%s: a lista sugere %s" % [map_id, names])


func _call(horn: LakeHorn) -> void:
	horn.call_boss()
	for i in 600:
		if horn.boss != null and horn.boss.is_engaged:
			return
		# O chefe só acorda para quem pode lutar.
		_world.player.input_enabled = true
		await get_tree().physics_frame


func _until_calm(boss: AlaricBoss, hold: Callable) -> void:
	while not boss._pending.is_empty():
		hold.call()
		await get_tree().physics_frame
