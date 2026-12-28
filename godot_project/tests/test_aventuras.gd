extends "res://tests/test_unicos.gd"
## Teste das aparências, montarias, eventos do mapa, ecos da Cripta e Torre Perdida.
##   godot --headless --path godot_project res://tests/test_aventuras.tscn -- montaria


const CRYPT := "crypt_of_embers"


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	OS.add_logger(_errors)
	Engine.physics_ticks_per_second = 60 * SPEED
	Engine.max_physics_steps_per_frame = 8 * SPEED
	Engine.time_scale = SPEED
	GraphicsQuality.settings_path = "user://teste_aventuras.cfg"
	SaveGame.path = "user://teste_aventuras_%d.save" % OS.get_process_id()
	_rng.seed = 5
	get_window().size = Vector2i(1152, 648)
	await get_tree().process_frame
	get_tree().current_scene = null
	var parts := OS.get_cmdline_user_args()
	for part in parts if not parts.is_empty() else PackedStringArray(["montaria", "eventos", "ecos", "torre", "ajustes", "ossomante"]):
		await call("_test_" + part)
	DirAccess.remove_absolute(SaveGame.path)
	DirAccess.remove_absolute(GraphicsQuality.settings_path)
	_check(_errors.count == 0, "nenhum erro durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(mini(_failures, 1))


# --- Montarias e aparências ------------------------------------------------------------------


func _test_montaria() -> void:
	_check(GameDatabase.economy["mounts"].size() == 6 and GameDatabase.economy["mounts"].all(func(entry: Dictionary) -> bool: return Mount.LOOKS.has(entry["id"])), "seis montarias, todas com visual")
	await _enter("blade_vanguard")
	var player := _world.player
	var notices: Array[String] = []
	player.ride_denied.connect(func(text: String) -> void: notices.append(text))
	await _press("mount")
	_check(player.mount == null and notices.size() == 1 and "Toren" in notices[0], "sem montaria, a tecla X explica onde comprar")
	# Compra no estábulo, pela conversa com o Toren.
	Inventory.gold = 3000
	_world._on_talk_requested(_world.npcs["npc_stable_toren"])
	_world._on_service_requested("mounts")
	await _frames(5)
	var panel := _world.mount_panel
	_check(panel.visible and panel._parts.size() == 6, "o Toren abre o estábulo com seis montarias")
	var area := panel._frame.get_global_rect()
	_check(Rect2(Vector2.ZERO, panel._frame.get_viewport_rect().size).encloses(area), "o estábulo cabe na tela de 1152 x 648 (%s)" % area)
	get_window().size = Vector2i(949, 1149)
	panel.open()
	await _frames(5)
	area = panel._frame.get_global_rect()
	_check(Rect2(Vector2.ZERO, panel._frame.get_viewport_rect().size).encloses(area), "e cabe na janela em pé (%s)" % area)
	get_window().size = Vector2i(1152, 648)
	panel.open()
	await _frames(5)
	_check(panel._parts["mnt_winter_courser"]["button"].disabled, "a montaria da Torre não está à venda")
	_check(panel._parts["mnt_steam_stag"]["button"].disabled, "falta ouro para o Cervo a Vapor")
	panel._parts["mnt_brass_steed"]["button"].pressed.emit()
	_check(Inventory.gold == 500 and Inventory.mount == "mnt_brass_steed" and Inventory.mounts.size() == 1, "compra o Corcel de Latão por 2500 e já o escolhe")
	_check(not Inventory.buy_mount("mnt_brass_steed", 30) and Inventory.gold == 500, "não compra a mesma montaria duas vezes")
	panel.close()
	await _frames(10)
	_check(player.input_enabled and _world._talking_to == null, "fechar o estábulo devolve o controle")
	# Montar, correr e descer.
	player.combat._since_hurt = 99.0
	await _press("mount")
	_check(player.mount != null and player.character.position.y > 0.5, "a tecla X monta e o herói sobe na sela")
	var walk := await _pace(player)
	player.dismount()
	var foot := await _pace(player)
	_check(absf(walk / foot - 1.2) < 0.05, "a montaria anda 20%% mais rápido (%.2f contra %.2f)" % [walk, foot])
	_check(player.ride() and player.ride(), "monta de novo")
	_check(player.character._player.current_animation.contains("Driving") if player.character.get("_player") != null else true, "montado, usa a pose de quem conduz")
	player.try_dash(Vector3.RIGHT)
	_check(player.mount == null and is_zero_approx(player.character.position.y), "a esquiva põe o herói no chão")
	await _frames(60)
	player.ride()
	_world.player.combat.attack()
	_check(player.mount == null, "atacar desmonta")
	await _frames(90)
	player.combat._guard_left = 0.0
	_check(player.ride(), "depois da luta, monta outra vez")
	player.health.take_damage(5.0)
	_check(player.mount == null, "levar dano desmonta")
	_check(not player.ride() and "luta" in notices[-1], "logo depois do golpe, precisa esperar")
	player.combat._since_hurt = 99.0
	player.combat._guard_left = 0.0
	player.can_ride = false
	_check(not player.ride() and "dentro" in notices[-1], "lugar fechado não deixa montar")
	player.can_ride = true
	# Viagem longa monta sozinha; a curta, não.
	var here := player.global_position
	_world.travel_to_point(Vector2(here.x - 12.0, here.z))
	_check(player.mount == null, "viagem curta é a pé")
	_world.auto_travel.stop()
	_world.travel_to_point(Vector2(0, 20))
	_check(player.mount != null, "viagem longa começa montada")
	_world.auto_travel.stop()
	player.dismount()
	GraphicsQuality.options["auto_mount"] = false
	_world.travel_to_point(Vector2(0, 20))
	_check(player.mount == null, "a opção dos menus desliga a montaria automática")
	GraphicsQuality.options["auto_mount"] = true
	_world.auto_travel.stop()
	Inventory.add_mount("mnt_winter_courser")
	_check(Inventory.mount == "mnt_brass_steed", "a montaria nova não troca a escolhida")
	Inventory.choose_mount("mnt_winter_courser")
	player.ride()
	_check(player.mount.mount_id == "mnt_winter_courser" and player.ride_speed() > player.move_speed * 1.33, "a do Inverno é a mais rápida")
	player.dismount()
	await _test_looks()
	# Tudo isso fica salvo.
	SaveGame.active = true
	_check(SaveGame.save(), "salva a partida")
	Inventory.reset()
	_check(Inventory.mounts.is_empty() and Inventory.looks.is_empty(), "partida nova começa sem montaria nem aparências")
	_check(SaveGame.continue_game(), "continua a partida salva")
	SaveGame.active = false
	await get_tree().scene_changed
	await _wait_map("valen_bastion")
	_check(Inventory.mount == "mnt_winter_courser" and Inventory.mounts.size() == 2, "as montarias voltam com a partida")
	_check("unq_vengeance_plate" in Inventory.looks and Inventory.outfit.get("armor", "") == "unq_vengeance_plate", "as aparências também")


## Velocidade em linha reta, já embalado.
func _pace(player: Player) -> float:
	_stand(Vector3.ZERO)
	player.auto_direction = Vector3.RIGHT
	await _frames(24)
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	player.auto_direction = Vector3.ZERO
	await _frames(20)
	return speed


func _test_looks() -> void:
	var player := _world.player
	_wear("arm_valen_plate")
	var attack := player.combat.attack_power if "attack_power" in player.combat else 0.0
	var piece := Inventory.make_item(GameDatabase.get_item_by_id("unq_vengeance_plate"), "ancient", [])
	Inventory.items.append(piece)
	_check(Inventory.looks_for("armor").size() > 2 and Inventory.looks.is_empty(), "a coleção de armaduras começa vazia")
	Inventory.clear_out(Inventory.items.duplicate(), true)
	_check("unq_vengeance_plate" in Inventory.looks, "desmontar guarda o visual da peça")
	Inventory.set_look("armor", "arm_sap_plate")
	_check(not Inventory.outfit.has("armor"), "não usa visual que não está na coleção")
	Inventory.set_look("armor", "unq_vengeance_plate")
	_check(Inventory.shown()["armor"]["item_id"] == "unq_vengeance_plate" and Inventory.equipped["armor"]["item_id"] == "arm_valen_plate", "o visual muda e a peça continua a mesma")
	_check(attack == (player.combat.attack_power if "attack_power" in player.combat else 0.0), "os atributos não mudam")
	var inventory := _world.inventory_panel
	inventory.open()
	await _frames(4)
	inventory.toggle_dressing()
	await _frames(4)
	_check(inventory._dressing, "o botão Visual mostra a coleção")
	inventory.wear_look("armor", "unq_vengeance_plate")
	_check(not Inventory.outfit.has("armor"), "clicar de novo tira o visual")
	inventory.wear_look("armor", "unq_vengeance_plate")
	inventory.toggle_dressing()
	inventory.close()
	await _frames(4)


# --- Eventos do mapa -------------------------------------------------------------------------


func _go(map_id: String, level: int, class_id := "blade_vanguard") -> void:
	print("--- ", map_id)
	SaveGame.new_game(class_id)
	SaveGame.active = false
	await get_tree().scene_changed
	await _wait_map("valen_bastion")
	if map_id != "valen_bastion":
		PlayerSession.travel("valen_bastion", map_id)
		await get_tree().scene_changed
		await _wait_map(map_id)
	for spawner: MonsterSpawner in _world.spawners.values():
		spawner.process_mode = Node.PROCESS_MODE_DISABLED
	var player := _world.player
	player.combat.level = level
	player.combat._update_stats()
	player.health.maximum = 999999.0
	player.health.current = 999999.0


func _slay(monster: Monster) -> void:
	monster.health.take_damage(9999999.0, false, _world.player)


func _stand_by(event: MapEvent, offset: Vector3) -> void:
	var at := event.global_position + offset
	_world.player.global_position = _world.ground_point([at.x, 0, at.z]) + Vector3.UP * 0.1
	_world.player.velocity = Vector3.ZERO


func _test_eventos() -> void:
	_test_scaling()
	await _test_waves()
	await _test_giant()
	await _test_hold()


func _test_scaling() -> void:
	print("--- Níveis dos monstros")
	for id in ["goblin_scavenger", "ember_skeleton", "frost_lancer"]:
		var monster := MonsterSpawner.create(id, Vector3.ZERO, 10.0, 30)
		var base := GameDatabase.get_monster_by_id(id)
		_check(monster.data["level"] == 30 and monster.data["hp"] > base["hp"] * 1.4 and monster.data["atk"] > base["atk"] and monster.data["xp"] > base["xp"], "%s de nível 30: %d de vida, %d de ataque, %d de experiência" % [monster.data["name"], monster.data["hp"], monster.data["atk"], monster.data["xp"]])
		_check(base["level"] < 30, "os dados da espécie não mudam")
		monster.free()
	var same := MonsterSpawner.create("frost_lancer", Vector3.ZERO, 10.0, 22)
	_check(same.data["hp"] == GameDatabase.get_monster_by_id("frost_lancer")["hp"], "no próprio nível, nada muda")
	same.free()


func _test_waves() -> void:
	await _go("valen_bastion", 12)
	var event := _world.events[0]
	var player := _world.player
	_check(event.data["kind"] == "waves" and event.state == MapEvent.State.READY, "a Torre de Vigia espera o desafio")
	_check(_world.hud.minimap.markers().any(func(marker: Array) -> bool: return marker[1] == "event" and marker[3] == [["!", QuestLog.SIDE_COLOR]]), "o evento aparece no mapa")
	_stand_by(event, Vector3(0, 0, 2.2))
	await _frames(20)
	_check(player.interaction_target == event.trigger, "a sirene responde ao E")
	event.trigger.interact(player)
	_check(event.state == MapEvent.State.RUNNING and _world.hud._boss_box.visible, "tocar a sirene começa o desafio")
	var total := 0
	for wave in MapEvent.WAVES.size():
		await _until(func() -> bool: return not event.monsters.is_empty(), 8.0)
		_check(event.monsters.size() == MapEvent.WAVES[wave], "onda %d traz %d monstros" % [wave + 1, event.monsters.size()])
		_check(event.monsters.all(func(monster: Monster) -> bool: return monster.data["level"] == 12), "todos no nível do herói")
		_check(event.monsters.all(func(monster: Monster) -> bool: return _world.detail.reached().has(MapDetail._cell_of(monster.global_position.x, monster.global_position.z))), "nascem onde o herói chega")
		if wave == 2:
			_check(event.monsters.filter(func(monster: Monster) -> bool: return monster.elite != "").size() == 1, "a última onda tem um líder de elite")
		await _frames(40)
		_check(event.monsters.any(func(monster: Monster) -> bool: return monster.is_chasing()), "eles vêm atrás do herói")
		total += event.monsters.size()
		for monster in event.monsters.duplicate():
			_slay(monster)
	await _until(func() -> bool: return event.state == MapEvent.State.RESTING, 8.0)
	_check(event.state == MapEvent.State.RESTING and total == 15, "vencer as três ondas termina o evento")
	_check(HeroProgress.counters["event"] == 1 and HeroProgress.kills["goblin_scavenger"] == 15, "a vitória e as derrotas contam")
	_check(not _world.hud._boss_box.visible, "a barra do evento some")
	var chest := event.chest
	var before := _drops()
	_check(chest != null and _world.detail.is_open(Vector2(chest.global_position.x, chest.global_position.z)), "o baú aparece em lugar livre")
	_check(chest.has_node("Aura"), "e já aparece com a aura em volta")
	chest.interact(player)
	await _frames(5)
	_check(_drops() - before == 5, "a primeira vitória solta cinco prêmios (%d)" % (_drops() - before))
	_check(not PlayerSession.opened.has(chest.id), "baú de prêmio não conta como tesouro")
	event.start()
	_check(event.state == MapEvent.State.RESTING and event.rest_left() > 200.0, "o evento descansa antes de voltar")
	# Outra visita: descansou. Fugir cancela sem prêmio.
	PlayerSession.event_rest.clear()
	await _until(func() -> bool: return event.state == MapEvent.State.READY, 6.0)
	_check(event.state == MapEvent.State.READY, "depois do descanso, volta a aceitar")
	event.start()
	await _until(func() -> bool: return not event.monsters.is_empty(), 8.0)
	_stand_by(event, Vector3(70, 0, 30))
	await _frames(20)
	_check(event.state == MapEvent.State.READY and event.monsters.is_empty() and HeroProgress.counters["event"] == 1, "fugir encerra o desafio sem prêmio")
	_stand_by(event, Vector3(0, 0, 2.2))
	event.start()
	await _until(func() -> bool: return not event.monsters.is_empty(), 8.0)
	player.health.take_damage(99999999.0)
	await _frames(20)
	_check(event.state == MapEvent.State.READY and event.monsters.is_empty(), "cair também encerra")


func _test_giant() -> void:
	await _go("sylvara_canopy", 24)
	var event := _world.events[0]
	_stand_by(event, Vector3(0, 0, 3.0))
	await _frames(20)
	_check(_world.player.interaction_target == event.trigger, "o realejo responde ao E")
	event.trigger.interact(_world.player)
	await _frames(20)
	var giant := event.giant
	var usual: float = GameDatabase.get_monster_by_id("corrupted_treant")["hp"]
	_check(giant != null and giant.data["hp"] > usual * 4.0 and giant.data["level"] == 24, "a Raiz Esquecida tem %d de vida" % giant.data["hp"])
	_check(giant.data["name"] == "Raiz Esquecida" and GameDatabase.get_monster_by_id("corrupted_treant")["name"] != "Raiz Esquecida", "só o gigante muda de nome")
	giant.health.take_damage(giant.health.maximum * 0.8, false, _world.player)
	await _frames(10)
	_check(event.monsters.size() == 3, "com dois terços da vida, chama duas espreitadoras")
	while giant.health.current > giant.health.maximum * 0.3:
		giant.health.take_damage(giant.health.maximum * 0.1, false, _world.player)
	await _frames(10)
	_check(event.monsters.size() == 5, "com um terço, chama mais duas")
	_slay(giant)
	await _frames(10)
	_check(event.state == MapEvent.State.RESTING and event.chest != null, "derrubar o gigante vence, mesmo com ajudantes vivos")
	var before := _drops()
	event.chest.interact(_world.player)
	await _frames(5)
	_check(_drops() - before >= 6, "o gigante rende mais prêmios (%d)" % (_drops() - before))


func _test_hold() -> void:
	await _go("frostspire_citadel", 40)
	var event := _world.events[0]
	_stand_by(event, Vector3(0, 0, 2.6))
	await _frames(20)
	_check(_world.player.interaction_target == event.trigger, "a caldeira responde ao E")
	event.trigger.interact(_world.player)
	await _until(func() -> bool: return not event.monsters.is_empty(), 8.0)
	_check(event.monsters.size() == 2 and event.monsters[0].data["level"] == 35, "os lanceiros vêm no limite do mapa, nível 35")
	await _frames(60)
	var warm := event.progress
	_check(warm > 0.0, "a caldeira esquenta com o herói por perto (%.2f)" % warm)
	_stand_by(event, Vector3(0, 0, 12.0))
	await _frames(90)
	_check(event.progress < warm, "e esfria sem ele (%.2f)" % event.progress)
	_stand_by(event, Vector3(0, 0, 2.6))
	var most := [0]
	await _until(func() -> bool:
		most[0] = maxi(most[0], event.monsters.size())
		# Visitar um lugar recalcula a vida; aqui o herói só aguenta.
		_world.player.health.heal(99999.0)
		return event.state == MapEvent.State.RESTING, 60.0)
	_check(event.state == MapEvent.State.RESTING, "segurar a posição vence (%d%%, estado %d)" % [event.progress * 100.0, event.state])
	_check(most[0] > 2 and most[0] <= MapEvent.MOST_ATTACKERS + 1, "os ataques não passam do limite (%d)" % most[0])


# --- Ecos da Cripta --------------------------------------------------------------------------


func _test_ecos() -> void:
	var rules := GameDatabase.echoes
	_check(rules["good"].size() == 7 and rules["bad"].size() == 6, "7 efeitos bons e 6 ruins")
	for effect: Dictionary in rules["good"] + rules["bad"]:
		_check(effect["stats"].size() == 1 and effect["text"] != "", "%s: %s" % [effect["name"], effect["text"]])
	await _go("crypt_of_embers", 24)
	var player := _world.player
	var orb: CryptObject = _world.echo_orbs[0]
	player.global_position = orb.global_position + Vector3(1.6, 0.1, 0.0)
	await _frames(20)
	_check(player.interaction_target == orb, "o orbe responde ao E")
	orb.interact(player)
	await _frames(5)
	_check(_world.echo_panel.visible and _world.echo_panel.buttons.is_empty() and "Kael" in _world.echo_panel._note.text, "antes de terminar a missão da Cripta, o orbe explica o que falta")
	_world.echo_panel.close()
	QuestLog.completed.append("q_main_03_ember_seal")
	player.combat.level = 19
	_check("20" in Echoes.problem(19, CRYPT) and Echoes.problem(20, CRYPT) == "", "e pede o nível 20")
	player.combat.level = 24
	PlayerSession.level = 24
	_world.echo_panel.open()
	await _frames(5)
	var panel: EchoPanel = _world.echo_panel
	_check(panel.buttons.size() == 3, "três ecos para escolher")
	_check(Rect2(Vector2.ZERO, panel._frame.get_viewport_rect().size).encloses(panel._frame.get_global_rect()), "o painel cabe na tela de 1152 x 648 (%s)" % panel._frame.get_global_rect())
	var seen := {}
	for offer in Echoes.offers(CRYPT):
		seen[offer["good"]["id"]] = true
		seen[offer["bad"]["id"]] = true
	_check(seen.size() == 6, "os seis efeitos oferecidos são diferentes")
	panel.close()
	panel.open()
	_check(Echoes.offers(CRYPT).all(func(offer: Dictionary) -> bool: return seen.has(offer["good"]["id"])), "fechar e abrir não troca as ofertas")
	# Escolhe um par conhecido, para conferir os números.
	PlayerSession.echo_offers[CRYPT] = [{"good": _echo("good", "fist"), "bad": _echo("bad", "hide")}, {"good": _echo("good", "spring"), "bad": _echo("bad", "drought")}, {"good": _echo("good", "vault"), "bad": _echo("bad", "ceiling")}]
	var damage := HeroProgress.bonus_of("damage")
	panel.buttons[0].pressed.emit()
	await get_tree().scene_changed
	await _wait_map("crypt_of_embers")
	player = _world.player
	_check(Echoes.is_running() and PlayerSession.echo["level"] == 24, "entra no eco, no nível do herói")
	_check(is_equal_approx(HeroProgress.bonus_of("damage"), damage + 0.2), "Punho de Brasa dá 20% de dano")
	await _frames(20)
	var skeleton: Monster = _world.spawners["ember_skeleton"].alive()[0]
	var plain := MonsterSpawner.create("ember_skeleton", Vector3.ZERO, 5.0, 24)
	_check(skeleton.data["level"] == 24 and absf(skeleton.data["hp"] - plain.data["hp"] * 1.3) < 2.0, "Casca Grossa: esqueleto de nível 24 com %d de vida, em vez de %d" % [skeleton.data["hp"], plain.data["hp"]])
	plain.free()
	_check(_world.is_door_closed() and _world.hud._boss_note.visible, "o selo começa fechado, mesmo com a missão feita")
	_check(_world.boss.data["level"] == 24 and _world.boss.data["hp"] > 15000, "Ignis no nível 24, com %d de vida" % _world.boss.data["hp"])
	player.health.maximum = 999999.0
	player.health.current = 999999.0
	for spawner: MonsterSpawner in _world.spawners.values():
		if spawner.is_boss():
			continue
		for monster in spawner.alive():
			if _world.echo_kills < 14:
				_slay(monster)
	await _frames(5)
	_check(_world.echo_kills == 14 and not _world.is_door_closed(), "14 derrotas quebram o selo")
	player.global_position = Vector3(0, 0.2, -88)
	await _until(func() -> bool: return _world.boss.is_engaged, 5.0)
	_check(_world.boss.is_engaged, "Ignis acorda")
	await _until(func() -> bool: return not _world.boss._helpers.is_empty(), 8.0)
	_check(_world.boss._helpers.all(func(helper: Monster) -> bool: return helper.data["level"] == 24), "os esqueletos dele vêm no mesmo nível")
	_slay(_world.boss)
	await _frames(20)
	_check(HeroProgress.counters["echo"] == 1 and _world.echo_orbs.size() == 2, "a vitória conta, e outro orbe aparece na arena")
	var chest: CryptObject = _world.get_node("echo_chest")
	var before := _drops()
	_check(chest.has_node("Aura"), "o baú do eco tem aura")
	chest.interact(player)
	await _frames(5)
	_check(_drops() - before >= 8, "o baú do eco solta %d prêmios" % (_drops() - before))
	await get_tree().create_timer(2.0).timeout
	# Emenda outra visita, agora com brasas no teto e o cofre a mais.
	PlayerSession.echo_offers[CRYPT] = [{"good": _echo("good", "spring"), "bad": _echo("bad", "ceiling")}]
	Echoes.enter(0, 24, CRYPT)
	await get_tree().scene_changed
	await _wait_map("crypt_of_embers")
	player = _world.player
	_check(Inventory.kills_per_potion() == 3 and _world.echo_orbs.size() == 1, "outra visita: frascos a cada 3 monstros")
	player.global_position = Vector3(0, 0.2, 60)
	var health := player.health.current
	await _until(func() -> bool: return player.health.current < health, 40.0)
	_check(player.health.current < health and player.health.current > health * 0.6, "Teto em Brasa: ficar parado queima (%d de %d)" % [player.health.current, health])
	# Sair encerra tudo.
	PlayerSession.travel("crypt_of_embers", "valen_bastion")
	await get_tree().scene_changed
	await _wait_map("valen_bastion")
	_check(not Echoes.is_running() and Inventory.kills_per_potion() == Inventory.KILLS_PER_POTION, "sair da Cripta encerra o eco")


# --- Torre Perdida ---------------------------------------------------------------------------


func _test_torre() -> void:
	# A porta, na Cidadela.
	await _go("frostspire_citadel", 28)
	var portal: MapPortal = _world.portals["lost_tower"]
	_check(not portal.is_open() and PlayerSession.next_map("frostspire_citadel", "lost_tower") == "" and "examinar" in portal.prompt_text(), "a porta da Torre começa fechada")
	_world._on_portal_entered(portal)
	_check(_world.player.input_enabled and not portal.get_node("Swirl").visible, "tentar entrar só explica o motivo")
	_check(PlayerSession.next_map("valen_bastion", "crypt_of_embers") == "crypt_of_embers" and _world.portals["crypt_of_embers"].is_open(), "os outros portais seguem abertos")
	QuestLog.completed.append_array(["q_main_01_valen_awakening", "q_main_03_ember_seal", "q_main_04_frozen_wings"])
	QuestLog.changed.emit()
	_check(portal.is_open() and portal.get_node("Swirl").visible and PlayerSession.next_map("sylvara_canopy", "lost_tower") == "frostspire_citadel", "com as asas, ela abre")
	var quest := GameDatabase.get_quest_by_id("q_main_05_lost_tower")
	_check(QuestLog.quest_for_npc("npc_keeper_nea") == quest, "a Guardiã Nea oferece O Relógio do Inverno")
	QuestLog.accept(quest)
	_check(_world.hud.tracker.goal_of(quest).get("id") == "lost_tower", "o caminho da missão leva à Torre")

	_world._on_portal_entered(portal)
	await get_tree().scene_changed
	await _wait_map("lost_tower")
	var tower: LostTower = _world
	var player := tower.player
	player.health.maximum = 999999.0
	player.health.current = 999999.0
	_check(_flat(player.global_position, Vector3(0, 0, 112)) < 3.0 and not tower.is_town(), "chega ao vestíbulo")
	_check(tower.npcs.size() == 2 and tower.levers.size() == 3 and tower.braziers.size() == 4 and tower.is_door_closed(), "dois personagens, três alavancas, quatro braseiros e o salão fechado")

	# O pêndulo fere no meio do corredor e não alcança as paredes.
	var pendulum: ClockPendulum = tower.find_children("*", "ClockPendulum", true, false)[0]
	player.input_enabled = false
	var lost := []
	for x: float in [0.0, 7.0]:
		player.global_position = pendulum.global_position + Vector3(x, 0.1, 0.0)
		player.health.current = player.health.maximum
		await _seconds(ClockPendulum.PERIOD)
		lost.append(1.0 - player.health.current / player.health.maximum)
	_check(lost[0] > 0.15 and lost[0] < 0.7 and lost[1] == 0.0, "o pêndulo tira %d%% da vida no meio e nada junto à parede" % roundi(lost[0] * 100.0))
	player.input_enabled = true

	# Contrapesos.
	for id: String in LostTower.LEVERS:
		var lever := tower.levers[id]
		_check(tower.builder.is_floor(lever.position, 1.0), "%s fica sobre o piso" % id)
		player.global_position = lever.position + lever.basis.z * 1.7 + Vector3.UP * 0.1
		await _frames(16)
		_check(player.interaction_target == lever, "%s responde ao E" % id)
		lever.interact(player)
		lever.interact(player)
		await _frames(6)
		_check(tower.ambushers.size() == LostTower.AMBUSH, "e acorda três sentinelas")
		for monster in tower.ambushers.duplicate():
			_check(tower.builder.is_floor(monster.global_position, 0.5), "que nascem sobre o piso")
			_slay(monster)
		await _frames(3)
	_check(tower.released.size() == 3 and not tower.is_door_closed() and tower.ambushers.is_empty(), "com os três soltos, o salão se abre")
	_check(QuestLog.progress[quest["id"]][0] == 8, "as sentinelas contam na missão")
	await _test_hiberna(tower, quest)


func _test_hiberna(tower: LostTower, quest: Dictionary) -> void:
	var player := tower.player
	var boss := tower.boss
	_check(boss.data["phases"].size() == 3 and not boss.is_engaged, "Hiberna espera no salão, com três fases")
	player.global_position = LostTower.ARENA + Vector3(0, 0.1, 15)
	await _until(func() -> bool: return boss.is_engaged, 4.0)
	_check(boss.is_engaged and tower.hud._boss_box.visible and GameAudio.current == "hiberna", "a luta começa com música própria")
	await _until(func() -> bool: return boss._helpers.size() == 2 and boss._pending.size() == 3, 6.0)
	_check(boss._helpers.size() == 2 and boss._pending.size() == 3, "fase 1: chama dois lanceiros e marca três lanças no chão")
	# Uma lança fere na linha e poupa ao lado.
	var hold := func() -> void:
		boss._busy_left = 9.0
		boss._special_left = 9.0
		boss._telegraph = null
		boss._enter(Monster.State.CHASE)
		for helper in boss._helpers:
			if is_instance_valid(helper):
				helper.queue_free()
	hold.call()
	boss._pending.clear()
	player.input_enabled = false
	var hits: Array[float] = []
	for side: float in [2.6, 0.0]:
		player.global_position = LostTower.ARENA + Vector3(side, 0.1, 12)
		player.health.current = player.health.maximum
		boss._ice_lance(LostTower.ARENA, PI, 0.0)
		boss._run_pending(HibernaBoss.LANCE_DELAY + 0.1)
		hits.append(player.health.maximum - player.health.current)
	_check(hits[0] == 0.0 and hits[1] > 0.0, "a lança fere na linha (%d) e poupa ao lado" % hits[1])

	# Ponteiros.
	boss.health.current = boss.health.maximum * 0.6
	await _frames(3)
	_check(boss.phase == 1, "fase 2 aos 65%")
	await _until(func() -> bool: return boss._hands_age > 0.0, 6.0)
	_check(boss._dial.visible, "os ponteiros aparecem antes de ferir")
	hold.call()
	boss._hands_age = HibernaBoss.HANDS_WARNING + 0.1
	var minute: MeshInstance3D = boss._hands.keys()[0]
	var ahead := -minute.global_basis.z
	hits.clear()
	for turn: float in [PI / 2.0, 0.0]:
		boss._tick_left = 5.0
		boss._hands[minute][0] = minute.rotation.y
		player.global_position = LostTower.ARENA + ahead.rotated(Vector3.UP, turn) * 24.0 + Vector3.UP * 0.1
		player.health.current = player.health.maximum
		await _frames(6)
		hits.append(player.health.maximum - player.health.current)
	_check(hits[0] == 0.0 and hits[1] > 0.0, "o ponteiro fere em cima dele (%d) e poupa ao lado" % hits[1])
	var angle: float = boss._hands[minute][0]
	boss._tick_left = 0.0
	await _frames(4)
	_check(absf(boss._hands[minute][0] - angle - HibernaBoss.MINUTE_STEP) < 0.01, "e anda um passo por tique")

	# Nevasca e abrigo.
	boss.health.current = boss.health.maximum * 0.28
	await _frames(3)
	_check(boss.phase == 2 and boss._is_storm and not boss._dial.visible, "fase 3 aos 30%: começa a nevasca")
	_check(tower.braziers.filter(func(brazier: WinterBrazier) -> bool: return brazier.is_lit).size() == 1, "só um braseiro continua aceso")
	hold.call()
	boss._pending.clear()
	hits.clear()
	for offset: float in [2.0, 9.0]:
		hold.call()
		player.global_position = boss.shelter().global_position + Vector3(0, 0.1, offset if boss.shelter().global_position.z < LostTower.ARENA.z else -offset)
		player.health.current = player.health.maximum
		boss._cold_left = 0.0
		boss._fire_left = 8.0
		await _seconds(0.5)
		hits.append(player.health.maximum - player.health.current)
	_check(hits[0] == 0.0 and hits[1] > 0.0, "longe do braseiro o frio fere (%d); perto dele, não" % hits[1])
	var before := boss.shelter()
	boss._fire_left = HibernaBoss.FIRE_OVERLAP
	await _frames(3)
	_check(boss.shelter() != before and before.is_lit and boss.shelter().is_lit, "o próximo braseiro acende antes de o outro apagar")
	boss._fire_left = 0.0
	await _frames(3)
	_check(not before.is_lit, "depois só o novo aquece")

	# Cair recomeça a luta.
	player.health.take_damage(99999999.0)
	await _frames(4)
	_check(not boss.is_engaged and boss.health.current == boss.health.maximum and not boss._storm_floor.visible and tower.braziers.all(func(brazier: WinterBrazier) -> bool: return brazier.is_lit), "se o herói cai, Hiberna volta com a vida cheia e os braseiros se acendem")
	await _seconds(PlayerCombat.RESPAWN_DELAY + 0.3)
	_check(not tower.is_door_closed(), "e o salão continua aberto")

	player.input_enabled = true
	player.global_position = LostTower.ARENA + Vector3(0, 0.1, 14)
	await _until(func() -> bool: return boss.is_engaged, 4.0)
	_slay(boss)
	await _frames(4)
	_check("mnt_winter_courser" in Inventory.mounts and tower.has_node("Atalho") and not tower.hud._boss_box.visible, "vencida, ela deixa o Corcel do Inverno e abre o atalho")
	_check("ttl_winter" in HeroProgress.titles, "e o título Fim do Inverno")
	_check(_drops() >= 8, "solta %d itens" % _drops())
	QuestLog.notify("visit_poi", "poi_great_dial")
	_check(QuestLog.state(quest) == QuestLog.State.READY, "a missão fica pronta para entregar")


## Correções do teste de 26/12: Alt+número, poções, calças, asas e retorno à cidade.
func _test_ajustes() -> void:
	await _enter("aether_arcanist")
	var player := _world.player
	# Alt+1 com a conversa ou um menu aberto, longe do pomar dos slimes.
	player.global_position = _world.spawn_point + Vector3.UP * 0.1
	await _frames(20)
	_world._on_talk_requested(_world.npcs["npc_guild_captain_kael"])
	_check(_world.dialogue_panel.visible and not player.input_enabled, "conversa aberta com o Kael")
	QuestLog.accept(GameDatabase.get_quest_by_id("q_main_01_valen_awakening"))
	_alt(KEY_1)
	await _frames(2)
	_check(not _world.dialogue_panel.visible and _world.auto_travel.active, "Alt+1 com a conversa aberta parte para a missão")
	_world.auto_travel.stop()
	_world._open_menu("inventory")
	_alt(KEY_1)
	await _frames(2)
	_check(not _world.inventory_panel.visible and not get_tree().paused and _world.auto_travel.active, "e com a mochila aberta também")
	_world.auto_travel.stop()
	# No meio de um golpe.
	player.combat.busy_left = 0.0
	_check(player.combat.attack(), "golpe em curso")
	_alt(KEY_1)
	await _frames(20)
	_check(_world.auto_travel.active, "Alt+1 no meio de um golpe não se perde")
	_world.auto_travel.stop()
	# Entrega: chega e já abre a conversa.
	for i in 5:
		QuestLog.notify("kill", "slime_aether")
	QuestLog.notify("talk", "npc_blacksmith_garin")
	_alt(KEY_1)
	await _until(func() -> bool: return _world.dialogue_panel.visible, 30.0)
	_check(_world.dialogue_panel.visible and _world._talking_to.npc_id == "npc_guild_captain_kael", "para entregar, vai até o Kael e abre a conversa")
	_check(_world.dialogue_panel._quest_choice.begins_with("Concluir"), "com a entrega à mão")
	_world.dialogue_panel.close()
	# Contrato de caça na lista.
	HeroProgress.contract = {"monster_id": "goblin_scavenger", "count": 8, "done": 0, "gold": 100}
	HeroProgress.changed.emit()
	_check(_world.hud.tracker.listed_quest(1).get("id") == QuestTracker.CONTRACT and _world.hud.tracker.goal_of(_world.hud.tracker.listed_quest(1))["id"] == "goblin_scavenger", "Alt+2 leva ao contrato de caça")
	# Poções e avisos.
	var notices: Array[String] = []
	player.combat.action_denied.connect(func(text: String) -> void: notices.append(text))
	player.health.current = player.health.maximum
	_check(not player.combat.drink_potion() and notices == ["A vida já está cheia"], "com a vida cheia, o jogo explica por que não bebe")
	# Calças.
	var sentry := GameDatabase.get_monster_by_id("clockwork_sentry")
	_check(sentry["typical_slot"] == "pants", "a Sentinela de Corda deixa calças")
	var weights: Dictionary = GameDatabase.economy["drop_tables"]["normal_monster"]["rarity_weights"]
	var lancer := GameDatabase.get_monster_by_id("frost_lancer")
	var counts: Array[int] = []
	for wearing: bool in [false, true]:
		for slot: String in LootTable.SLOT_WEIGHTS:
			if slot != "pants" or wearing:
				Inventory.equipped[slot] = Inventory.make_item(GameDatabase.equipment.filter(func(base: Dictionary) -> bool: return base["slot"] == slot)[0], "normal")
		var found := 0
		for i in 3000:
			found += int(LootTable._roll_equipment(lancer, weights, _rng)["slot"] == "pants")
		counts.append(found)
	_check(counts[0] > counts[1] * 2, "sem calças, elas caem mais (%.0f%% contra %.0f%%)" % [counts[0] / 30.0, counts[1] / 30.0])
	# Asas.
	var wings := Inventory.make_item(GameDatabase.get_item_by_id("wing_astral_seraph"), "ancient")
	Inventory.equipped["wings"] = wings
	Inventory.equipment_changed.emit()
	await _frames(3)
	_check(absf(player.combat._wings.global_basis.get_scale().x - WingVisual.WORN_SIZE) < 0.02, "asas menores nas costas")
	# Retorno: interrompe ao andar e, parado, leva à praça.
	player.global_position = _world.ground_point([92, 0, -108]) + Vector3.UP * 0.1
	await _frames(30)
	player.combat.busy_left = 0.0
	await _press("recall")
	_check(_world.recall.is_active(), "T começa o retorno")
	Input.action_press("move_left")
	await _frames(4)
	Input.action_release("move_left")
	_check(not _world.recall.is_active(), "andar interrompe")
	await _frames(20)
	await _press("recall")
	player.health.take_damage(5.0)
	_check(not _world.recall.is_active(), "um golpe interrompe")
	await _frames(20)
	await _press("recall")
	await _seconds(TownRecall.TIME + 0.4)
	_check(_flat(player.global_position, _world.spawn_point) < 3.0, "parado, volta à praça da vila")
	# Da Cripta, volta para Valen e aparece na praça.
	PlayerSession.travel("valen_bastion", "crypt_of_embers")
	_world = await _arrived("crypt_of_embers")
	_check(_world.recall.destination() == "valen_bastion", "na entrada da Cripta, a cidade mais próxima é Valen")
	await _press("recall")
	_world = await _arrived("valen_bastion")
	_check(_flat(_world.player.global_position, _world.spawn_point) < 3.0, "e o herói chega à praça, não ao portal")


## O Ossomante da Fundição e os objetos novos das masmorras.
func _test_ossomante() -> void:
	await _enter("blade_vanguard")
	PlayerSession.travel("valen_bastion", "crypt_of_embers")
	_world = await _arrived("crypt_of_embers")
	var player := _world.player
	player.combat.level = 12
	player.health.maximum = 99999.0
	player.health.current = 99999.0
	var spawner := _world.spawners["forge_bonecaller"]
	_check(spawner.alive().size() == 4 and spawner.alive().all(func(monster: Monster) -> bool: return (_world as CryptOfEmbers).builder.is_floor(monster.global_position, 1.0)), "quatro Ossomantes na Câmara do Arsenal")
	for other: MonsterSpawner in _world.spawners.values():
		other.set_process(false)
		for monster in other.alive():
			monster.queue_free()
	var caller := MonsterSpawner.create("forge_bonecaller", Vector3(-55, 0, -55), 20.0)
	caller.position = Vector3(-50, 0.1, -50)
	_world.add_child(caller)
	player.global_position = Vector3(-43, 0.1, -50)
	await _until(func() -> bool: return not caller._raised.is_empty(), 6.0)
	_check(caller._raised.size() == 1 and caller._raised[0].monster_id == "ember_skeleton" and caller._raised[0].data["level"] == 10, "ele levanta um esqueleto do seu nível")
	await _until(func() -> bool: return player.health.current < player.health.maximum, 8.0)
	_check(player.health.current < player.health.maximum, "e ataca o herói")
	await _until(func() -> bool: return caller._raised.size() == 2, 12.0)
	await _seconds(Monster.RAISE_INTERVAL + 5.0)
	_check(caller._raised.size() == Monster.MOST_RAISED, "nunca mais de dois de uma vez")
	var before := player.combat.experience
	var helpers := caller._raised.duplicate()
	helpers[0].health.take_damage(99999.0)
	_check(player.combat.experience == before, "o esqueleto levantado não rende experiência")
	caller.health.take_damage(99999.0)
	_check(not helpers[1].is_alive(), "sem o Ossomante, os esqueletos desmoronam")
	# Atordoar no meio do ritual o interrompe.
	var second := MonsterSpawner.create("forge_bonecaller", Vector3(-55, 0, -55), 20.0)
	second.position = Vector3(-50, 0.1, -50)
	_world.add_child(second)
	await _until(func() -> bool: return second._is_raising, 5.0)
	second.stun(1.0)
	await _seconds(0.5)
	_check(second._raised.is_empty() and not second._is_raising, "atordoado no ritual, não levanta ninguém")
	second.queue_free()
	# Objetos.
	var supplies := get_tree().get_nodes_in_group("breakables").filter(func(prop: Breakable) -> bool: return prop.kind == Breakable.SUPPLIES)
	_check(supplies.size() >= 4, "%d pilhas de caixas com frascos" % supplies.size())
	supplies[0].shatter()
	await _frames(3)
	_check(not is_instance_valid(supplies[0]), "e elas quebram")
	for chest: CryptObject in _world.chests:
		if chest.id == "chest_armory":
			_check(chest.find_child("chest_gold_lid", true, false) != null, "o baú do arsenal é o de latão")
			chest.interact(player)
			await _frames(40)
			_check((chest.find_child("chest_gold_lid", true, false) as Node3D).rotation.x < -1.0, "e a tampa abre")
	await _press("character")
	_world.hero_panel.show_page("masteries")
	await _frames(5)
	_check(get_viewport().get_visible_rect().encloses(_world.hero_panel._frame.get_global_rect()), "o bestiário com mais uma espécie cabe na tela")


func _arrived(map_id: String) -> GameMap:
	var limit := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < limit:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene is GameMap and scene.map_id == map_id and scene.is_node_ready() and LoadingScreen._current == null:
			await _frames(30)
			return scene
	_check(false, "chegou a %s" % map_id)
	return null


func _alt(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.alt_pressed = true
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func _seconds(seconds: float) -> void:
	await _frames(ceili(seconds * 60.0))


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _echo(side: String, id: String) -> Dictionary:
	return GameDatabase.echoes[side].filter(func(effect: Dictionary) -> bool: return effect["id"] == id)[0]


func _drops() -> int:
	return _world.get_children().filter(func(node: Node) -> bool: return node is LootDrop).size()


## Espera uma condição, com limite em segundos de jogo.
func _until(condition: Callable, seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not condition.call():
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()
