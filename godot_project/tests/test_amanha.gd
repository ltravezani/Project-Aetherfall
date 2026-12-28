extends "res://tests/test_capitulo.gd"
## Teste do Capítulo 3, "Ruínas do Amanhã": mapa, história, faróis, trocas, o Sineiro, os Ponteiros e Meridiano.
##   godot --headless --path godot_project res://tests/test_amanha.tscn
## Para rodar só uma parte: acrescente "-- mapa", "-- missoes", "-- farois", "-- trocas", "-- sineiro", "-- ponteiros" ou "-- meridiano".

const SHARD := "mat_hour_shard"
const RUINS := "tomorrow_ruins"
const DOOR := "q_main_15_door_of_tomorrow"
const FULL := 9999999.0


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	OS.add_logger(_errors)
	Engine.physics_ticks_per_second = 60 * SPEED
	Engine.max_physics_steps_per_frame = 8 * SPEED
	Engine.time_scale = SPEED
	seed(21)
	get_window().size = Vector2i(1152, 648)
	await get_tree().process_frame
	get_tree().current_scene = null
	var parts := OS.get_cmdline_user_args()
	for part in parts if not parts.is_empty() else PackedStringArray(["mapa", "missoes", "farois", "trocas", "sineiro", "ponteiros", "meridiano"]):
		await call("_test_" + part)
	_check(_errors.count == 0, "nenhum erro durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(mini(_failures, 1))


func _ruins() -> TomorrowRuins:
	return _world as TomorrowRuins


func _put(at: Vector2) -> void:
	_world.player.velocity = Vector3.ZERO
	_world.player.global_position = _world.ground_point([at.x, 0.0, at.y]) + Vector3.UP * 0.2


## Deixa o Sineiro fora do caminho dos outros testes.
func _quiet_bell() -> void:
	BellClock.mark_beaten()


# --- Mapa ------------------------------------------------------------------------------------


func _test_mapa() -> void:
	# Pelo portal da Torre, só com a missão concluída.
	await _begin("lost_tower", 75, "q_main_14_echo_of_tomorrow")
	_quiet_bell()
	var gate: MapPortal
	for portal: MapPortal in _world.portals.values():
		if portal.to_map == RUINS:
			gate = portal
	_check(gate != null and not PlayerSession.is_portal_open(gate.data), "a Porta do Amanhã está fechada antes da missão")
	QuestLog.completed.append(DOOR)
	QuestLog.changed.emit()
	await _frames(5)
	gate.interact(_world.player)
	await _wait_map(RUINS)
	var ruins := _ruins()
	var player := ruins.player
	_check(player.is_on_floor() and player.global_position.z > 340.0, "chega pela Porta do Amanhã (%s)" % player.global_position)
	_check(ruins.npcs.size() == 12, "doze moradores com missão ou serviço")
	for npc: Npc in ruins.npcs.values():
		_check(NpcLooks.LOOKS.has(npc.npc_id) and ruins.dialogue_panel.open(npc.npc_id), "aparência e fala de %s" % npc.display_name)
		for choice: String in GameDatabase.get_dialogue(npc.npc_id)["choices"]:
			if not choice in DialoguePanel.SERVICES and not choice in ruins.dialogue_panel._dialogue.get("closing_choices", []):
				ruins.dialogue_panel.choose(choice)
				_check(ruins.dialogue_panel._text_label.text != DialoguePanel.UNAVAILABLE_TEXT, "  responde: %s" % choice)
		ruins.dialogue_panel.hide()
	# Tudo se alcança a pé.
	for list: String in ["npcs", "pois", "skirmishes", "spawn_zones", "summons", "world_bosses"]:
		for entry: Dictionary in ruins.map[list]:
			var spot := Vector2(entry["pos"][0], entry["pos"][2])
			var is_near := false
			for step in 24:
				is_near = is_near or ruins.detail._open.has(MapDetail._cell_of(spot.x + cos(step) * step * 0.2, spot.y + sin(step) * step * 0.2))
			_check(is_near, "dá para chegar a %s" % entry.get("name", entry.get("monster_id", entry["pos"])))
	# Os três biomas.
	for place: Array in [[Vector2(-268, 62), 0], [Vector2(268, 62), 1], [Vector2(0, -200), 2]]:
		_put(place[0])
		await _frames(150)
		var weights := ruins.air._weights
		_check(weights[place[1]] > 0.95 and ruins.air._players[place[1]].playing, "o ar muda em %s (%s)" % [ruins.air.biomes[place[1]]["sound"], weights])
	for id: String in ["slag_beetle", "slag_smith", "glass_stalker", "wire_gardener", "hour_shade", "archive_trilobite"]:
		var alive := ruins.spawners[id].alive()
		_check(not alive.is_empty() and alive.all(func(monster: Monster) -> bool: return ruins._is_spawn_point(monster.global_position)), "%d %s, longe de quem conversa" % [alive.size(), id])
	for id: String in ["slag_beetle", "slag_smith", "glass_stalker", "wire_gardener", "hour_shade", "archive_trilobite"]:
		player.health.maximum = FULL
		player.health.current = FULL
		var monster: Monster = ruins.spawners[id].alive()[0]
		_put(Vector2(monster.global_position.x, monster.global_position.z + 2.0))
		await _frames(10)
		await _fight(id)
	# A caminhada automática atravessa o mapa.
	_put(Vector2(0, 236))
	ruins._travel_goal = {"kind": "point"}
	ruins.auto_travel.go_to(Vector2(0, 40), 3.0)
	await _wait_travel()
	_check(Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(0, 40)) < 6.0, "atravessa o portão norte sozinho até a praça (%s)" % player.global_position)


# --- História --------------------------------------------------------------------------------


func _test_missoes() -> void:
	await _begin(RUINS, 75, DOOR)
	_quiet_bell()
	var level := 75
	for id: String in ["q_main_16_city_without_hours", "q_main_17_hour_hand", "q_main_18_minute_hand", "q_main_19_second_hand"]:
		var quest := GameDatabase.get_quest_by_id(id)
		PlayerSession.level = level
		_world.player.combat.level = level
		_check(QuestLog.state(quest) == QuestLog.State.AVAILABLE, "%s está disponível" % quest["title"])
		QuestLog.accept(quest)
		for objective: Dictionary in quest["objectives"]:
			_check(_world.hud.tracker._objective_position(objective) != null, "  a lista sabe onde fica: %s %s" % [objective["target_id"], _world.hud.tracker._objective_position(objective)])
			for i in int(objective["count"]):
				QuestLog.notify(objective["kind"], objective["target_id"])
		_check(QuestLog.state(quest) == QuestLog.State.READY, "  objetivos cumpridos")
		_put(Vector2(_world.npcs[quest["turnin_npc_id"]].global_position.x, _world.npcs[quest["turnin_npc_id"]].global_position.z + 1.6))
		_world._on_talk_requested(_world.npcs[quest["turnin_npc_id"]])
		_check(QuestLog.turn_in(quest), "  entregue a %s" % QuestLog.npc_name(quest["turnin_npc_id"]))
		_world.dialogue_panel.close()
		await _frames(5)
		if _world.story_panel.visible:
			_world.story_panel.close()
		level += 4
	var last := GameDatabase.get_quest_by_id("q_main_20_last_hour")
	_check(QuestLog.state(last) == QuestLog.State.AVAILABLE, "a última missão se abre")


# --- Faróis ----------------------------------------------------------------------------------


func _test_farois() -> void:
	await _begin(RUINS, 80, "q_main_19_second_hand")
	_quiet_bell()
	HeroProgress.counters[Skirmishes.BEST] = 3
	_check(Skirmishes.problem(3, 88) != "" and Skirmishes.problem(2, 88) == "", "a Última Hora pede o fim da história (%s)" % Skirmishes.problem(3, 88))
	QuestLog.completed.append("q_main_20_last_hour")
	var first := GameDatabase.get_quest_by_id("q_side_07_first_beacon")
	QuestLog.accept(first)
	var ruins := _ruins()
	ruins.player.health.maximum = FULL
	var index := 0
	for site: Skirmish in ruins.skirmishes:
		PlayerSession.event_rest.clear()
		HeroProgress.counters[Skirmishes.BEST] = index
		_put(Vector2(site.position.x, site.position.z + 3.0))
		ruins.player.health.current = FULL
		await _frames(10)
		site.start()
		_check(ruins.skirmish_panel.visible, "%s abre a escolha de dificuldade" % site.data["name"])
		ruins.skirmish_panel.chosen.emit(index)
		ruins.skirmish_panel.close()
		await _frames(5)
		_check(site.state == MapEvent.State.RUNNING, "  %s começa" % Skirmishes.grades()[index]["name"])
		var met_captain := false
		var time := 0.0
		while site.state == MapEvent.State.RUNNING and time < 160.0:
			ruins.player.health.current = FULL
			ruins.player.input_enabled = true
			for monster: Monster in site.monsters.duplicate():
				if is_instance_valid(monster) and monster.is_alive() and randf() < 0.05:
					monster.health.take_damage(99999999.0, false, ruins.player)
			if site.captain != null and is_instance_valid(site.captain) and site.captain.is_alive():
				met_captain = true
				if randf() < 0.02:
					site.captain.health.take_damage(99999999.0, false, ruins.player)
			await get_tree().physics_frame
			time += 1.0 / 60.0
		_check(site.state == MapEvent.State.RESTING and met_captain == bool(Skirmishes.grades()[index]["captain"]), "  vencido em %.0f s%s" % [time, ", com capitão" if met_captain else ""])
		_check(site.chest != null, "  o prêmio está no baú")
		var shards := Inventory.material_count(SHARD)
		site.chest.used.emit()
		await _frames(120)
		for drop: LootDrop in ruins.find_children("*", "LootDrop", true, false):
			if drop.data["kind"] == "material":
				drop.collect()
		_check(Inventory.material_count(SHARD) > shards, "  %d Fragmentos de Hora" % (Inventory.material_count(SHARD) - shards))
		index += 1
	_check(QuestLog.state(first) == QuestLog.State.READY, "a missão da Íris conta a vitória")
	_check(int(HeroProgress.counters[Skirmishes.BEST]) == 4, "as quatro dificuldades vencidas")


# --- Trocas ----------------------------------------------------------------------------------


func _test_trocas() -> void:
	await _begin(RUINS, 80, DOOR)
	_quiet_bell()
	for service: Array in [["npc_vault_dona_cida", "stash", _world.inventory_panel], ["npc_copyist_abilio", "bestiary", _world.hero_panel]]:
		_world._on_talk_requested(_world.npcs[service[0]])
		_world._on_service_requested(service[1])
		_check(service[2].visible, "%s atende" % _world.npcs[service[0]].display_name)
		service[2].close()
		await _frames(3)
		_check(_world._talking_to == null and _world.player.input_enabled, "  e a conversa termina ao fechar")
	var panel := _world.hour_panel
	_world._on_talk_requested(_world.npcs["npc_quartermaster_otto"])
	_world._on_service_requested("hours")
	await _frames(12)
	_check(panel.visible and panel.buttons.values().all(func(button: Button) -> bool: return button.disabled), "o Otto mostra as trocas, e sem fragmentos nada está à venda")
	_check(Rect2(Vector2.ZERO, panel._frame.get_viewport_rect().size).encloses(panel._frame.get_global_rect()), "o balcão cabe na tela (%s)" % panel._frame.get_global_rect())
	Inventory.add_drop(LootTable.shards(1000))
	panel._refresh()
	for offer: Dictionary in GameDatabase.economy["hour_shop"]:
		var before := Inventory.material_count(SHARD)
		var items := Inventory.items.size()
		_check(panel.trade(offer) and Inventory.material_count(SHARD) == before - int(offer["cost"]), "%s por %d%s" % [offer["name"], offer["cost"], "" if Inventory.items.size() == items else ": %s" % Inventory.items[-1]["item_id"]])
	panel.close()


# --- O Sineiro -------------------------------------------------------------------------------


func _test_sineiro() -> void:
	BellClock.shift = 0
	await _begin(RUINS, 82, "q_main_19_second_hand")
	var ruins := _ruins()
	_check(ruins.square.boss != null, "quem ainda não o venceu neste horário já o encontra na praça")
	ruins.square.boss.queue_free()
	ruins.square.boss = null
	BellClock.mark_beaten()
	await _frames(200)
	_check(ruins.square.boss == null and "volta em" in ruins.square._label.text, "vencido neste horário, ele não está na praça (%s)" % ruins.square._label.text.replace("\n", ": "))
	# Faltam quatro minutos: o aviso. Depois, a chegada.
	BellClock.shift += BellClock.until_next() - 240
	await _frames(700)
	_check(BellNotice._told.has(["antes", BellClock.block()]), "o aviso vem antes da hora")
	BellClock.shift += 300
	await _frames(200)
	var boss := ruins.square.boss
	_check(boss != null and boss.data["level"] == 82, "três horas depois ele volta, no nível do herói")
	_put(Vector2(0, 23))
	await _battle(boss, func(phase: int) -> bool: return phase == 0 or not boss._helpers.is_empty(), "")
	var quest := GameDatabase.get_quest_by_id("q_side_11_bell_man")
	QuestLog.accept(quest)
	boss.health.take_damage(99999999.0, false, ruins.player)
	await _frames(30)
	_check(not BellClock.is_waiting() and ruins.square.boss == null and ruins.square.chest != null and not ruins.hud._boss_box.visible, "a vitória vale por este horário e rende um baú")
	_check(QuestLog.state(quest) == QuestLog.State.READY, "e conta para a missão da Nina")
	await _frames(400)
	_check(ruins.square.boss == null, "ele não volta antes da hora")
	BellClock.shift = 0


# --- Os Ponteiros ----------------------------------------------------------------------------


func _test_ponteiros() -> void:
	await _begin(RUINS, 86, "q_main_16_city_without_hours")
	_quiet_bell()
	for id: String in ["boss_hand_hours", "boss_hand_minutes", "boss_hand_seconds"]:
		var boss := _world.spawners[id].alive()[0] as BossMonster
		_put(Vector2(boss.global_position.x, boss.global_position.z + 9.0))
		await _frames(30)
		_check(boss.is_engaged and _world.hud._boss_box.visible, "%s acorda" % boss.display_name())
		await _battle(boss, func(_phase: int) -> bool: return true, "")
		boss.health.take_damage(99999999.0, false, _world.player)
		await _frames(40)
		_check(not _world.hud._boss_box.visible, "  e cai")


## Três fases com o herói andando em volta: o chefe tem que acertar golpes, e quem fica parado tem que sofrer.
func _battle(boss: BossMonster, extra: Callable, _note: String) -> void:
	var player := _world.player
	await _frames(20)
	for phase in 3:
		var limits: Array = boss.data.get("phases", [])
		boss.health.current = boss.health.maximum * [0.95, 0.6, 0.25][phase]
		var hurt := 0.0
		var seen_extra := false
		var specials := 0
		var last_special := boss._special_left
		var center := boss._home
		for i in 60 * 22:
			player.input_enabled = true
			var angle := i * 0.004
			var spot := Vector2(center.x + cos(angle) * 8.0, center.z + sin(angle) * 8.0)
			player.global_position = _world.ground_point([spot.x, 0.0, spot.y]) + Vector3.UP * 0.1
			player.velocity = Vector3.ZERO
			player.health.current = player.health.maximum
			await get_tree().physics_frame
			hurt += player.health.maximum - player.health.current
			seen_extra = seen_extra or extra.call(phase)
			if boss._special_left > last_special + 0.5:
				specials += 1
			last_special = boss._special_left
		_check(boss.phase == phase and boss.is_engaged, "  fase %d (%d limites)" % [phase + 1, limits.size()])
		_check(hurt > 0.0 and specials >= 2 and seen_extra, "  %d golpes especiais, %d de dano em 22 s" % [specials, hurt])


# --- Meridiano -------------------------------------------------------------------------------


func _test_meridiano() -> void:
	await _begin(RUINS, 88, "q_main_19_second_hand")
	_quiet_bell()
	var ruins := _ruins()
	var gong := ruins.gong
	_check(gong != null and not gong.can_call(), "sem a missão, o gongo não atende")
	var quest := GameDatabase.get_quest_by_id("q_main_20_last_hour")
	QuestLog.accept(quest)
	_alt(KEY_1)
	await _wait_travel()
	_check(gong.global_position.distance_to(ruins.player.global_position) < 7.0, "Alt+1 leva até o gongo")
	await _frames(40)
	_check(gong.can_call(), "que agora atende")
	gong.call_boss()
	_check(not gong.can_call(), "e não atende duas vezes")
	for i in 900:
		ruins.player.input_enabled = true
		if gong.boss != null and gong.boss.is_engaged:
			break
		if gong.boss != null:
			_put(Vector2(0, -358))
		await get_tree().physics_frame
	var boss := gong.boss as MeridianBoss
	_check(boss != null and boss.is_engaged and boss.data["level"] == 88, "Meridiano acorda no centro da cratera")
	await _battle(boss, func(phase: int) -> bool: return phase < 2 or boss.bell() != null, "")
	# Fugir devolve o gongo; vencer conclui a missão.
	_put(Vector2(0, -290))
	await _frames(60)
	_check(gong.boss == null and gong.visible, "fugir encerra a luta")
	_put(Vector2(7, -339))
	await _frames(40)
	gong.call_boss()
	for i in 900:
		if gong.boss != null and gong.boss.is_engaged:
			break
		if gong.boss != null:
			_put(Vector2(0, -358))
		await get_tree().physics_frame
	gong.boss.health.take_damage(99999999.0, false, ruins.player)
	await _frames(40)
	_check(QuestLog.state(quest) == QuestLog.State.READY and gong.rest_left() > 0.0, "vencer conclui o objetivo, e o gongo descansa")
	_put(Vector2(9, 213))
	ruins._on_talk_requested(ruins.npcs["npc_commander_vera"])
	_check(QuestLog.turn_in(quest), "a última missão é entregue à Vera")
	ruins.dialogue_panel.close()
	await _frames(5)
	_check(ruins.story_panel.visible, "e o fim do capítulo é contado")
	ruins.story_panel.close()
	await _frames(5)
	_check(not ruins.hud.tracker.listed_quest(0).is_empty() or ruins.hud.tracker.visible, "a lista continua a orientar")
