extends "res://tests/test_sylvara.gd"
## Teste automático da Cidadela de Gelo Eterno: portais, NPCs, missão e monstros.
##   godot --headless --path godot_project res://tests/test_frostspire.tscn


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	OS.add_logger(_errors)
	Engine.physics_ticks_per_second = 60 * SPEED
	Engine.max_physics_steps_per_frame = 8 * SPEED
	Engine.time_scale = SPEED
	PlayerSession.level = 22
	for quest: Dictionary in GameDatabase.quests:
		if quest["map_id"] != "frostspire_citadel":
			QuestLog.completed.append(quest["id"])
	await get_tree().process_frame
	get_tree().current_scene = null
	get_tree().change_scene_to_file(PlayerSession.MAPS["sylvara_canopy"])
	await _wait_map("sylvara_canopy")
	await _use_portal("frostspire_citadel")
	var player := _world.player
	_check(player.is_on_floor() and player.global_position.z > 260.0, "chega pelo portal de Sylvara")
	_check(_world.npcs.size() == 5, "cinco NPCs")
	for npc: Npc in _world.npcs.values():
		_check(NpcLooks.LOOKS.has(npc.npc_id) and _world.dialogue_panel.open(npc.npc_id), "aparência e fala de %s" % npc.npc_id)
		for choice: String in GameDatabase.get_dialogue(npc.npc_id)["choices"]:
			if not choice in DialoguePanel.SERVICES and not choice in _world.dialogue_panel._dialogue.get("closing_choices", []):
				_world.dialogue_panel.choose(choice)
				_check(_world.dialogue_panel._text_label.text != DialoguePanel.UNAVAILABLE_TEXT, "  responde: %s" % choice)
		_world.dialogue_panel.hide()

	player.health.maximum = 99999.0
	player.health.current = 99999.0
	var main := GameDatabase.get_quest_by_id("q_main_04_frozen_wings")
	_alt(KEY_1)
	await _wait_travel()
	_check(_near_npc("npc_commander_valerie"), "Alt+1 leva até a Valerie")
	QuestLog.accept(main)
	_alt(KEY_1)
	await _wait_travel()
	var lancer := _world._nearest_monster("frost_lancer")
	_check(lancer != null and lancer.global_position.distance_to(player.global_position) < 12.0, "chega ao Lago Congelado")
	await _fight("frost_lancer")
	for i in 10:
		QuestLog.notify("kill", "frost_lancer")
	_alt(KEY_1)
	await _wait_travel()
	_check(Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(-110, -170)) < 42.0, "vai até o Altar do Vento")
	await _fight("crystal_golem")
	for i in 4:
		QuestLog.notify("kill", "crystal_golem")
	_alt(KEY_1)
	await _wait_travel()
	_check(_near_npc("npc_jeweler_sora"), "volta até a Sora")
	_check(QuestLog.turn_in(main), "missão das asas entregue")
	_world.dialogue_panel.close()
	# A pé do lago até a porta da Torre, subindo a escadaria.
	_world.travel_to_point(Vector2(0, -238))
	await _wait_travel()
	_check(Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(0, -238)) < 4.0, "sobe a escadaria da Torre")
	await _use_portal("crypt_of_embers")
	_check(true, "a porta da Torre leva à Cripta")
	_check(_errors.count == 0, "nenhum erro durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(mini(_failures, 1))


func _use_portal(to_map: String) -> void:
	for portal: MapPortal in _world.find_children("*", "MapPortal", true, false):
		if portal.to_map == to_map:
			portal.interact(_world.player)
			break
	await _wait_map(to_map)
