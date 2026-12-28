extends "res://tests/test_amanha.gd"
## Teste do Capítulo 4, "O Reino do Orvalho": escoltas, os dois lados do reino, passatempos, Othrael e o castelo caído.
##   godot --headless --path godot_project res://tests/test_ysmerel.tscn
## Para rodar só uma parte: acrescente "-- escolta", "-- reino", "-- margem", "-- moradores", "-- passatempos", "-- othrael",
## "-- selos", "-- chefes" ou "-- fim".

const REALM := "ysmerel_realm"
const CASTLE := "ithravel_castle"
const DEW := "mat_dew_drop"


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
	for part in parts if not parts.is_empty() else PackedStringArray(["escolta", "reino", "margem", "moradores", "passatempos", "othrael", "selos", "chefes", "fim"]):
		await call("_test_" + part)
	_check(_errors.count == 0, "nenhum erro durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(mini(_failures, 1))


func _realm() -> YsmerelRealm:
	return _world as YsmerelRealm


func _castle() -> IthravelCastle:
	return _world as IthravelCastle


func _portal(to_map: String) -> MapPortal:
	for portal: MapPortal in _world.portals.values():
		if portal.to_map == to_map:
			return portal
	return null


func _flat(from: Vector3, to: Vector3) -> float:
	return Vector2(from.x - to.x, from.z - to.z).length()


# --- Escoltas --------------------------------------------------------------------------------


## Faz a escolta inteira como um jogador: Alt+1 para o próximo ponto, luta, Alt+1 de novo.
func _escort(escort: Escort) -> void:
	var player := _world.player
	var ambushes := 0
	var was_hit := false
	var widest := 0.0
	for turn in 60:
		if escort.state == Escort.State.DONE or escort.state == Escort.State.OFF and turn > 3:
			break
		player.health.maximum = FULL
		player.health.current = FULL
		if escort.state == Escort.State.AMBUSHED:
			ambushes += 1
			await _frames(110)
			_check(not escort.monsters.is_empty(), "  emboscada %d com %d inimigos" % [ambushes, escort.monsters.size()])
			var wait := 0
			while escort.state == Escort.State.AMBUSHED and wait < 60 * 60:
				wait += 1
				player.health.current = FULL
				was_hit = was_hit or escort.life < 1.0
				if wait > 60 * 8:
					for monster: Variant in escort.monsters.duplicate():
						if is_instance_valid(monster) and monster.is_alive() and randf() < 0.05:
							monster.health.take_damage(99999999.0, false, player)
				await get_tree().physics_frame
			_check(escort.state == Escort.State.FOLLOWING, "  vencida: ela volta a andar")
			continue
		_alt(KEY_1)
		await _frames(4)
		var steps := 0
		while _world.auto_travel.active and escort.state != Escort.State.AMBUSHED and steps < 3000:
			await get_tree().physics_frame
			steps += 1
			if escort.state == Escort.State.FOLLOWING:
				widest = maxf(widest, _flat(escort.global_position, player.global_position))
		await _frames(40)
	_check(escort.state == Escort.State.DONE, "  ela chega ao fim (estado %d, ponto %d)" % [escort.state, escort.step])
	_check(ambushes == (escort.data["ambushes"] as Array).size(), "  todas as emboscadas aconteceram (%d)" % ambushes)
	_check(was_hit, "  os inimigos também vão atrás dela")
	_check(widest < Escort.LOST + 3.0, "  no caminho, ela nunca ficou a mais de %.0f m" % widest)


func _test_escolta() -> void:
	await _begin(RUINS, 90, "q_main_20_last_hour")
	_quiet_bell()
	var ruins := _ruins()
	var quest := GameDatabase.get_quest_by_id("q_main_21_emissary")
	_check(ruins.hud.tracker.listed_quest(0).get("id") == quest["id"], "a missão do reino aparece logo depois do fim do capítulo 3")
	_check(int(quest.get("min_level", quest.get("level", 0))) == 90 or QuestLog.state(quest) == QuestLog.State.AVAILABLE, "e abre no nível 90")
	PlayerSession.level = 89
	_check(QuestLog.state(quest) == QuestLog.State.LOCKED, "no 89 ainda não")
	PlayerSession.level = 90
	_check(not PlayerSession.is_portal_open(_portal(REALM).data), "o arco de raízes ainda dorme")
	_check(_portal(REALM).find_children("*", "ElfPortal", true, false).size() == 1, "e tem a própria forma, sem engrenagens")
	_check(QuestLog.accept(quest), "missão aceita")
	_put(Vector2(-3, 150))
	await _frames(30)
	QuestLog.notify("talk", "npc_ilvane_vesper")
	await _frames(60)
	var escort := ruins.escorts[0]
	_check(escort.state != Escort.State.OFF and escort.visible, "a Ilvane deixa o posto e espera o herói")
	_check(not ruins.npcs.has("npc_ilvane_vesper"), "e só existe uma dela")
	await _escort(escort)
	_check(QuestLog.state(quest) == QuestLog.State.READY, "a escolta conclui a missão")
	_check(_flat(ruins.player.global_position, _portal(REALM).global_position) < 20.0, "diante do arco (%.0f m)" % _flat(ruins.player.global_position, _portal(REALM).global_position))
	_alt(KEY_1)
	await _wait_travel()
	_check(_near_npc("npc_archkeeper_tamiel"), "Alt+1 leva ao guardião do arco")
	ruins._on_talk_requested(ruins.npcs["npc_archkeeper_tamiel"])
	_check(QuestLog.turn_in(quest), "missão entregue")
	ruins.dialogue_panel.close()
	await _frames(300)
	if ruins.story_panel.visible:
		ruins.story_panel.close()
	var portal := _portal(REALM)
	_check(PlayerSession.is_portal_open(portal.data), "as raízes acordam e o arco se abre")
	portal.interact(ruins.player)
	await _wait_map(REALM)
	_check(_world.player.global_position.z > 325.0 and _world.player.is_on_floor(), "a chegada é na ponta de baixo do reino (%s)" % _world.player.global_position)


func _test_margem() -> void:
	await _begin(REALM, 91, "q_main_21_emissary")
	var realm := _realm()
	var quest := GameDatabase.get_quest_by_id("q_main_22_other_shore")
	QuestLog.accept(quest)
	QuestLog.notify("visit_poi", "poi_dew_arch")
	_put(Vector2(0, 338))
	await _frames(60)
	await _escort(realm.escorts[0])
	_check(QuestLog.state(quest) == QuestLog.State.READY, "a escolta da margem conclui a missão")
	_alt(KEY_1)
	await _wait_travel()
	_check(_near_npc("npc_captain_seren"), "Alt+1 leva à capitã do acampamento")


# --- O reino ---------------------------------------------------------------------------------


func _test_reino() -> void:
	await _begin(REALM, 98, "q_main_24_hollow_stag")
	var realm := _realm()
	var player := realm.player
	for list: String in ["npcs", "pois", "spawn_zones", "pastimes", "events", "portals"]:
		for entry: Dictionary in realm.map[list]:
			var spot := Vector2(entry["pos"][0], entry["pos"][2])
			var is_near := false
			# Um lugar conta como visitado dentro do próprio raio; o resto tem que estar à mão.
			var reach: float = entry["radius"] * 0.5 if list == "pois" else 5.6
			for step in 40:
				is_near = is_near or realm.detail._open.has(MapDetail._cell_of(spot.x + cos(step) * step * reach / 40.0, spot.y + sin(step) * step * reach / 40.0))
			_check(is_near, "dá para chegar a %s" % entry.get("name", entry.get("monster_id", entry.get("label", entry["pos"]))))
	for place: Array in [[Vector2(0, -150), 1.0], [Vector2(0, 240), 0.0]]:
		_put(place[0])
		await _frames(200)
		_check(absf(realm.daylight() - place[1]) < 0.1, "%s em %s" % ["manhã" if place[1] > 0.5 else "noite", place[0]])
	for zone: Dictionary in realm.map["spawn_zones"]:
		if zone["monster_id"] == "boss_othrael":
			continue
		var alive := realm.spawners[zone["monster_id"]].alive()
		_check(not alive.is_empty() and alive.all(func(monster: Monster) -> bool: return monster.global_position.z > 40.0 and realm._is_spawn_point(monster.global_position)), "%d %s, só do lado da noite" % [alive.size(), zone["monster_id"]])
	for id: String in ["dusk_blade", "dusk_archer", "dusk_weaver", "gloom_hound", "rot_treant", "moon_wisp"]:
		player.health.maximum = FULL
		player.health.current = FULL
		var monster: Monster = realm.spawners[id].alive()[0]
		_put(Vector2(monster.global_position.x, monster.global_position.z + 2.0))
		await _frames(10)
		await _fight(id)
	# Do acampamento até o palácio, a pé, pela ponte.
	_put(Vector2(0, 150))
	realm._travel_goal = {"kind": "point"}
	realm.auto_travel.go_to(Vector2(0, -196), 3.0)
	await _wait_travel()
	_check(_flat(player.global_position, Vector3(0, 0, -196)) < 6.0, "atravessa a ponte e sobe até o palácio sozinho (%s)" % player.global_position)
	var gate := _portal(CASTLE)
	_check(not PlayerSession.is_portal_open(gate.data), "o portão do castelo ainda não o deixa passar")
	QuestLog.completed.append("q_main_25_borrowed_light")
	QuestLog.changed.emit()
	await _frames(5)
	_check(PlayerSession.is_portal_open(gate.data), "com a luz emprestada, deixa")
	gate.interact(player)
	await _wait_map(CASTLE)
	_check(_world.player.is_on_floor() and _world.player.global_position.z > 115.0, "e chega à barbacã (%s)" % _world.player.global_position)
	_portal(REALM).interact(_world.player)
	await _wait_map(REALM)
	_check(_flat(_world.player.global_position, _portal(CASTLE).global_position) < 14.0, "sair do castelo volta ao portão dele (%s)" % _world.player.global_position)


	# A missão que leva da noite à manhã: Alt+1 encontra Altacopa e depois o Oriel.
	await _begin(REALM, 95, "q_main_22_other_shore")
	var quest := GameDatabase.get_quest_by_id("q_main_23_sunless")
	QuestLog.accept(quest)
	for i in 12:
		QuestLog.notify("kill", "dusk_blade")
		QuestLog.notify("kill", "dusk_archer")
	_put(Vector2(0, 150))
	await _frames(20)
	_alt(KEY_1)
	await _wait_travel()
	await _frames(90)
	_check(QuestLog.state(quest) == QuestLog.State.READY, "Alt+1 leva até Altacopa (%s)" % _world.player.global_position)
	_alt(KEY_1)
	await _wait_travel()
	_check(_near_npc("npc_oriel"), "e depois até o Oriel, no palácio")


func _test_moradores() -> void:
	await _begin(REALM, 106, "q_main_25_borrowed_light")
	for map_id: String in [REALM, CASTLE]:
		if _world.map_id != map_id:
			await _begin(map_id, 106, "q_main_25_borrowed_light")
		for npc: Npc in _world.npcs.values():
			_check(NpcLooks.LOOKS.has(npc.npc_id) and _world.dialogue_panel.open(npc.npc_id), "aparência e fala de %s" % npc.display_name)
			var dialogue := GameDatabase.get_dialogue(npc.npc_id)
			for choice: String in dialogue["choices"]:
				if not choice in DialoguePanel.SERVICES and choice != DialoguePanel.QUEST_CHOICE and not choice in _world.dialogue_panel._dialogue.get("closing_choices", []):
					_world.dialogue_panel.choose(choice)
					_check(_world.dialogue_panel._text_label.text != DialoguePanel.UNAVAILABLE_TEXT, "  responde: %s" % choice)
			_world.dialogue_panel.hide()
			for choice: String in dialogue["choices"]:
				if choice in DialoguePanel.SERVICES:
					_world._on_talk_requested(npc)
					_world._on_service_requested(DialoguePanel.SERVICES[choice])
					await _frames(4)
					var panels := [_world.inventory_panel, _world.forge_panel, _world.hero_panel, _world.hour_panel, _world.mount_panel]
					panels = panels.filter(func(panel: Variant) -> bool: return panel != null and panel.visible)
					_check(panels.size() == 1, "  atende: %s" % choice)
					await _frames(10)
					for panel: Variant in panels:
						_check(Rect2(Vector2.ZERO, panel._frame.get_viewport_rect().size).encloses(panel._frame.get_global_rect()), "  cabe na tela (%s)" % panel._frame.get_global_rect())
					for panel: Variant in panels:
						panel.close()
					await _frames(3)
					_check(_world._talking_to == null and _world.player.input_enabled, "  e a conversa termina ao fechar")


# --- Passatempos -----------------------------------------------------------------------------


func _test_passatempos() -> void:
	await _begin(REALM, 98, "q_main_24_hollow_stag")
	var realm := _realm()
	var first := GameDatabase.get_quest_by_id("q_side_13_first_day")
	QuestLog.accept(first)
	QuestLog.accept(GameDatabase.get_quest_by_id("q_main_25_borrowed_light"))
	QuestLog.accept(GameDatabase.get_quest_by_id("q_side_16_steady_hand"))
	Inventory.gold = 5000
	_check(realm.pastimes.size() == 9, "nove passatempos")
	for pastime in realm.pastimes:
		var before := Inventory.material_count(DEW)
		var at := pastime.global_position
		_put(Vector2(at.x, at.z + 3.2))
		await _frames(20)
		_check(realm.player.is_on_floor(), "%s: o herói fica de pé ao lado" % pastime.data["name"])
		pastime.trigger.used.emit()
		if pastime.data["kind"] == "range":
			await _frames(10)
			var shots := 0
			while pastime.is_busy and shots < 60:
				shots += 1
				var target: RangeTarget = pastime.targets[pastime._lit]
				target.shatter()
				await _frames(12)
			_check(int(HeroProgress.counters.get("range_win", 0)) == 1, "  seis alvos em %d tiros" % shots)
		else:
			_check(not realm.player.input_enabled and realm.player.pose != &"", "  cena com a animação %s" % realm.player.pose)
			var steps := 0
			while pastime.is_busy and steps < 900:
				await get_tree().physics_frame
				steps += 1
		await _frames(10)
		_check(realm.player.input_enabled and realm.player.pose == &"", "  e o controle volta")
		_check(Inventory.material_count(DEW) >= before + Pastime.FIRST_PRIZE, "  %d Gotas do Orvalho na primeira vez" % (Inventory.material_count(DEW) - before))
	_check(QuestLog.state(first) == QuestLog.State.READY, "o dia inteiro do Pim conta")
	_check(QuestLog.is_objective_done(GameDatabase.get_quest_by_id("q_main_25_borrowed_light"), 0), "e a luz emprestada também")
	_check(QuestLog.is_objective_done(GameDatabase.get_quest_by_id("q_side_16_steady_hand"), 0), "e o campo de tiro da Calis")


# --- Othrael ---------------------------------------------------------------------------------


func _test_othrael() -> void:
	await _begin(REALM, 97, "q_main_23_sunless")
	var quest := GameDatabase.get_quest_by_id("q_main_24_hollow_stag")
	QuestLog.accept(quest)
	for kind: String in ["gloom_hound", "rot_treant"]:
		for i in 12:
			QuestLog.notify("kill", kind)
	_put(Vector2(285, 128))
	await _frames(40)
	var boss := _world.spawners["boss_othrael"].alive()[0] as BossMonster
	_put(Vector2(boss.global_position.x, boss.global_position.z + 9.0))
	await _frames(40)
	_check(boss.is_engaged and _world.hud._boss_box.visible, "%s acorda" % boss.display_name())
	await _battle(boss, func(_phase: int) -> bool: return true, "")
	boss.health.take_damage(99999999.0, false, _world.player)
	await _frames(60)
	_check(not _world.hud._boss_box.visible and QuestLog.state(quest) == QuestLog.State.READY, "  e a queda dele conclui a missão")


# --- O castelo -------------------------------------------------------------------------------


func _test_selos() -> void:
	await _begin(CASTLE, 104, "q_main_25_borrowed_light")
	var castle := _castle()
	var player := castle.player
	var quest := GameDatabase.get_quest_by_id("q_main_26_fallen_castle")
	QuestLog.accept(quest)
	QuestLog.accept(GameDatabase.get_quest_by_id("q_side_17_open_cages"))
	_check(castle.npcs.size() == castle.map["npcs"].size() and castle.is_door_closed(), "o castelo abre com a porta dos selos fechada")
	# A ponte de lajes: a caminhada automática espera a hora certa; quem para no vazio cai e volta.
	player.health.maximum = FULL
	player.health.current = FULL
	castle._travel_goal = {"kind": "point"}
	castle.auto_travel.go_to(Vector2(0, 66), 3.0)
	await _wait_travel()
	_check(player.global_position.z < 72.0 and castle.slabs.falls == 0, "atravessa as lajes sozinho, sem cair (%s, %d quedas)" % [player.global_position, castle.slabs.falls])
	# De volta e de novo para dentro, a onda vira junto com ele; também quando ele volta do meio da ponte.
	for trip: Array in [[122.0, "volta para a entrada"], [66.0, "entra de novo"], [94.0, "para na fileira de pedra"], [66.0, "volta dela para o pátio"], [94.0, "para na pedra outra vez"], [122.0, "e dela segue para a entrada"], [66.0, "entra pela terceira vez"]]:
		castle._travel_goal = {"kind": "point"}
		castle.auto_travel.go_to(Vector2(0, trip[0]), 1.0)
		await _wait_travel()
		_check(absf(player.global_position.z - trip[0]) < 3.0 and castle.slabs.falls == 0, "  %s (%.1f, %d quedas)" % [trip[1], player.global_position.z, castle.slabs.falls])
	player.health.maximum = 1000.0
	player.health.current = 1000.0
	_put(Vector2(0, 105))
	for i in 60 * 7:
		await get_tree().physics_frame
		if castle.slabs.falls > 0:
			break
	await _frames(100)
	_check(castle.slabs.falls == 1 and player.health.current < 1000.0 and player.health.current > 800.0, "parado em uma laje, ele cai e perde %d de 1000 de vida" % (1000.0 - player.health.current))
	_check(player.is_on_floor() and player.input_enabled and player.global_position.y > -0.5, "e volta à beira (%s)" % player.global_position)
	player.health.maximum = FULL
	player.health.current = FULL
	# Os espelhos.
	_put(Vector2(-66, 66))
	castle.seals["ithravel_seal_moon"].used.emit()
	_check(castle.broken.is_empty(), "o selo da torre não cede à mão")
	var turns := 0
	for i in 3:
		while castle.mirrors.facing[i] != MoonMirrors.ANSWER[i] and turns < 30:
			castle.mirrors.mirrors[i].used.emit()
			turns += 1
			await _frames(25)
	await _frames(120)
	_check(castle.mirrors.is_solved and "ithravel_seal_moon" in castle.broken, "com %d giros o luar quebra o selo" % turns)
	# O jardim escuro.
	_put(Vector2(60, 36))
	player.health.maximum = 1000.0
	player.health.current = 1000.0
	castle.spawners["gloom_hound"].alive().all(func(monster: Monster) -> bool:
		monster.queue_free()
		return true)
	await _frames(150)
	_check(player.health.current < 1000.0, "no escuro do jardim o frio morde (%d)" % player.health.current)
	player.health.maximum = FULL
	player.health.current = FULL
	for i in castle.garden_lamps.size():
		_put(IthravelCastle.GARDEN_PATH[i] + Vector2(1.2, 0.6))
		await _frames(30)
		_check(castle.garden_lamps[i].is_lit and castle.garden_dark.is_safe(player.global_position), "  lampião %d aceso" % (i + 1))
	castle.seals["ithravel_seal_garden"].used.emit()
	await _frames(10)
	_check(castle.broken.size() == 2 and not castle.garden_dark.visible, "o segundo selo acende o jardim")
	# A galeria.
	_put(Vector2(-22, 6))
	await _frames(40)
	var still := castle.guards.guards.map(func(guard: Dictionary) -> Vector3: return (guard["node"] as Node3D).global_position)
	await _frames(60)
	_check(still == castle.guards.guards.map(func(guard: Dictionary) -> Vector3: return (guard["node"] as Node3D).global_position), "com o herói parado, nenhuma estátua se mexe")
	castle._travel_goal = {"kind": "point"}
	castle.auto_travel.go_to(Vector2(-56, -10), 2.0)
	await _wait_travel()
	_check(still != castle.guards.guards.map(func(guard: Dictionary) -> Vector3: return (guard["node"] as Node3D).global_position), "com ele andando, elas andam (%d encontrões)" % castle.guards.hits)
	castle.seals["ithravel_seal_gallery"].used.emit()
	await _frames(20)
	_check(castle.broken.size() == 3 and not castle.is_door_closed(), "o terceiro selo abre a porta")
	_check(QuestLog.is_objective_done(quest, 0), "e conta para a Corvane")
	# As gaiolas.
	for id: String in castle.cages:
		_put(Vector2(castle.cages[id].global_position.x, castle.cages[id].global_position.z + 3.0))
		await _frames(10)
		castle.cages[id].used.emit()
		await _frames(10)
		_check(id in PlayerSession.opened, "  %s aberta" % id)
	_check(QuestLog.is_objective_done(GameDatabase.get_quest_by_id("q_side_17_open_cages"), 0), "as três gaiolas contam para a missão")
	await _frames(500)
	# Tudo fica como estava ao voltar.
	var opened := PlayerSession.opened.duplicate()
	get_tree().change_scene_to_file(PlayerSession.MAPS[REALM])
	await _wait_map(REALM)
	get_tree().change_scene_to_file(PlayerSession.MAPS[CASTLE])
	await _wait_map(CASTLE)
	_check(PlayerSession.opened == opened and not _castle().is_door_closed() and _castle().broken.size() == 3 and not _castle().garden_dark.visible, "ao voltar, os selos continuam quebrados")
	for id: String in ["fallen_knight", "mirror_maiden", "living_statue"]:
		_world.player.health.maximum = FULL
		_world.player.health.current = FULL
		var monster: Monster = _world.spawners[id].alive()[0]
		_put(Vector2(monster.global_position.x, monster.global_position.z + 2.0))
		await _frames(10)
		await _fight(id)


func _test_chefes() -> void:
	await _begin(CASTLE, 106, "q_main_25_borrowed_light")
	var castle := _castle()
	QuestLog.accept(GameDatabase.get_quest_by_id("q_main_26_fallen_castle"))
	for id: String in ["boss_castellan", "boss_naevra"]:
		var is_queen := id == "boss_naevra"
		if is_queen:
			_check(not castle._hall_door.visible, "a queda do Castelão abre a porta do trono")
			QuestLog.completed.append("q_main_26_fallen_castle")
			QuestLog.accept(GameDatabase.get_quest_by_id("q_main_27_dawnless_queen"))
		var boss := castle.spawners[id].alive()[0] as BossMonster
		_put(Vector2(boss.global_position.x, boss.global_position.z + 8.0))
		await _frames(40)
		_check(boss.is_engaged and castle.hud._boss_box.visible, "%s acorda" % boss.display_name())
		await _battle(boss, func(phase: int) -> bool: return not is_queen or phase < 2 or castle.throne_dark.visible, "")
		boss.health.take_damage(99999999.0, false, castle.player)
		await _frames(60)
		_check(not castle.hud._boss_box.visible, "  e cai")
	_check(castle.has_node("Atalho") and not castle.throne_dark.visible, "a luz volta à sala e abre-se um atalho de saída")
	_check(QuestLog.state(GameDatabase.get_quest_by_id("q_main_27_dawnless_queen")) == QuestLog.State.READY, "a última missão está cumprida")


func _test_fim() -> void:
	await _begin(REALM, 107, "q_main_26_fallen_castle")
	var realm := _realm()
	var quest := GameDatabase.get_quest_by_id("q_main_27_dawnless_queen")
	QuestLog.accept(quest)
	_finish(quest)
	_put(Vector2(0, -203))
	realm._on_talk_requested(realm.npcs["npc_oriel"])
	_check(QuestLog.turn_in(quest), "a última missão é entregue ao Oriel")
	realm.dialogue_panel.close()
	await _frames(10)
	_check(realm.story_panel.visible, "o fim do capítulo é contado em %d páginas" % realm.story_panel._pages.size())
	realm.story_panel.close()
	await _frames(5)
	_check(not realm.hud.tracker.listed_quest(0).is_empty(), "e a lista continua a orientar: %s" % realm.hud.tracker.listed_quest(0).get("title", "?"))
	await _begin(REALM, 107, "q_main_27_dawnless_queen")
	_put(Vector2(0, 240))
	await _frames(200)
	_check(YsmerelRealm.is_healed() and _world.npcs.size() > 0, "e a aurora atravessa a ponte")
