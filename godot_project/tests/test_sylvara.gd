extends "res://tests/test_caminho.gd"
## Teste automático do Bosque de Sylvara: portais, NPCs, bênção, missões e monstros.
##   godot --headless --path godot_project res://tests/test_sylvara.tscn


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	OS.add_logger(_errors)
	Engine.physics_ticks_per_second = 60 * SPEED
	Engine.max_physics_steps_per_frame = 8 * SPEED
	Engine.time_scale = SPEED
	PlayerSession.level = 14
	QuestLog.completed.append_array(["q_main_01_valen_awakening", "q_side_01_first_upgrade", "q_main_03_ember_seal"])
	await get_tree().process_frame
	get_tree().current_scene = null
	get_tree().change_scene_to_file(PlayerSession.MAPS["valen_bastion"])
	await _wait_map("valen_bastion")
	var gate: MapPortal
	for portal: MapPortal in _world.find_children("*", "MapPortal", true, false):
		if portal.to_map == "sylvara_canopy":
			gate = portal
	gate.interact(_world.player)
	await _wait_map("sylvara_canopy")
	var player := _world.player
	_check(player.is_on_floor() and player.global_position.z > 260.0, "chega pelo portal de Valen")
	_check(_world.npcs.size() == 5, "cinco NPCs")
	for npc: Npc in _world.npcs.values():
		_check(NpcLooks.LOOKS.has(npc.npc_id) and _world.dialogue_panel.open(npc.npc_id), "aparência e fala de %s" % npc.npc_id)
		for choice: String in GameDatabase.get_dialogue(npc.npc_id)["choices"]:
			if not choice in DialoguePanel.SERVICES and not choice in _world.dialogue_panel._dialogue.get("closing_choices", []):
				_world.dialogue_panel.choose(choice)
				_check(_world.dialogue_panel._text_label.text != DialoguePanel.UNAVAILABLE_TEXT, "  responde: %s" % choice)
		_world.dialogue_panel.hide()
	_check(PlayerSession.blessing_left > 100.0, "a bênção foi dada")
	PlayerSession.blessing_left = 0.05
	var blessed := player.combat.attack_power
	await _frames(10)
	_check(player.combat.attack_power < blessed, "e o ataque volta ao normal quando ela acaba")

	player.health.maximum = 99999.0
	player.health.current = 99999.0
	var main := GameDatabase.get_quest_by_id("q_main_02_sylvara_call")
	_alt(KEY_1)
	await _wait_travel()
	_check(_near_npc("npc_ranger_sylph"), "Alt+1 leva até a Sylph")
	QuestLog.accept(main)
	_alt(KEY_1)
	await _wait_travel()
	var spider := _world._nearest_monster("sylvan_stalker")
	_check(spider != null and spider.global_position.distance_to(player.global_position) < 9.0, "atravessa a ponte e acha as Espreitadoras")
	await _fight("sylvan_stalker")
	for i in 8:
		QuestLog.notify("kill", "sylvan_stalker")
	_alt(KEY_1)
	await _wait_travel()
	_check(Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(-95, -110)) < 9.0, "vai até o Santuário")
	await _frames(60)
	_check(QuestLog.is_objective_done(main, 1), "visitar o Santuário conta para a missão")
	_check(QuestLog.turn_in(main), "missão principal entregue")

	var side := GameDatabase.get_quest_by_id("q_side_02_corrupted_roots")
	QuestLog.accept(side)
	player.global_position = _world.ground_point([-150.0, 0.0, 124.0]) + Vector3.UP * 0.2
	await _frames(30)
	await _fight("corrupted_treant")
	for i in 3:
		QuestLog.notify("kill", "corrupted_treant")
	_check(QuestLog.turn_in(side), "missão das raízes entregue")
	for spawner: MonsterSpawner in _world.spawners.values():
		for monster in spawner.get_children():
			if monster is Monster and monster.global_position.y < -0.3:
				_check(false, "monstro dentro da água")
	for portal: MapPortal in _world.find_children("*", "MapPortal", true, false):
		if portal.to_map == "crypt_of_embers":
			portal.interact(player)
	await _wait_map("crypt_of_embers")
	_check(true, "atalho para a Cripta funciona")
	_check(_errors.count == 0, "nenhum erro durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(mini(_failures, 1))


## Apanha um golpe e derruba o monstro.
func _fight(monster_id: String) -> void:
	var player := _world.player
	var monster := _world._nearest_monster(monster_id)
	_check(monster != null, "%s no mapa" % monster_id)
	if monster == null:
		return
	player.global_position = monster.global_position + Vector3(1.8, 0.2, 0)
	var before := player.health.current
	await _frames(240)
	_check(player.health.current < before, "%s ataca" % monster_id)
	monster = _world._nearest_monster(monster_id)
	monster.stun(0.5)
	await _frames(20)
	monster.health.take_damage(99999.0, false, player)
	await _frames(30)
	_check(not is_instance_valid(monster) or not monster.is_alive(), "%s morre" % monster_id)
