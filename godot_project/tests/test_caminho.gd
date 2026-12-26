extends Node
## Teste automático do movimento até a missão (Alt+número). Execute na raiz do projeto:
##   godot --headless --path godot_project res://tests/test_caminho.tscn
## O tempo corre mais rápido, com o mesmo passo de física.

class ErrorCounter extends Logger:
	var count := 0

	func _log_error(_function: String, file: String, _line: int, _code: String, _rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING and not file.contains("rendering/dummy"):
			count += 1


const SPEED := 5
var _failures := 0
var _errors := ErrorCounter.new()
var _world: GameMap


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	OS.add_logger(_errors)
	Engine.physics_ticks_per_second = 60 * SPEED
	Engine.max_physics_steps_per_frame = 8 * SPEED
	Engine.time_scale = SPEED
	await get_tree().process_frame
	get_tree().current_scene = null
	get_tree().change_scene_to_file(PlayerSession.MAPS["valen_bastion"])
	await _wait_map("valen_bastion")

	await _check_map_and_click()
	await _check_cast_walking()
	_alt(KEY_1)
	await _wait_travel()
	_check(_near_npc("npc_guild_captain_kael"), "Alt+1 leva até quem oferece a missão")
	_check(_world.player.interaction_target == _world.npcs["npc_guild_captain_kael"], "e já dá para conversar com E")
	_check(_world.player.combat.cooldowns.max() == 0.0, "Alt+1 não gasta a habilidade 1")

	var quest := GameDatabase.get_quest_by_id("q_main_01_valen_awakening")
	QuestLog.accept(quest)
	_world.player.health.maximum = 99999.0
	_world.player.health.current = 99999.0
	_alt(KEY_1)
	await _wait_travel()
	var slime := _world._nearest_monster("slime_aether")
	_check(slime != null and slime.global_position.distance_to(_world.player.global_position) < 9.0, "missão de caça leva até perto de um slime")

	for i in 5:
		QuestLog.notify("kill", "slime_aether")
	_alt(KEY_1)
	await _wait_travel()
	_check(_near_npc("npc_blacksmith_garin"), "com a caça feita, leva até o Garin")

	_alt(KEY_1)
	await _frames(5)
	QuestLog.notify("talk", "npc_blacksmith_garin")
	_alt(KEY_1)
	await _frames(60)
	_check(_world.auto_travel.active, "missão pronta para entregar volta ao Kael")
	Input.action_press("move_left")
	await _frames(5)
	Input.action_release("move_left")
	_check(not _world.auto_travel.active, "andar com o teclado cancela")
	_alt(KEY_7)
	_check(not _world.auto_travel.active, "número sem missão não faz nada")

	QuestLog.turn_in(quest)
	QuestLog.completed.append("q_side_01_first_upgrade")
	QuestLog.changed.emit()
	await _frames(2)
	_alt(KEY_1)
	await _wait_map("crypt_of_embers")
	_check(true, "missão da Cripta atravessa o portal")
	await _frames(60)
	await _wait_travel()
	_check(_near_npc("npc_lost_scholar_vey"), "e continua até o Erudito Vey")
	QuestLog.accept(GameDatabase.get_quest_by_id("q_main_03_ember_seal"))
	_world.player.health.maximum = 99999.0
	_world.player.health.current = 99999.0
	_alt(KEY_1)
	await _wait_travel()
	var skeleton := _world._nearest_monster("ember_skeleton")
	_check(skeleton != null and skeleton.global_position.distance_to(_world.player.global_position) < 9.0, "chega aos esqueletos sem cair na lava")
	_check(_errors.count == 0, "nenhum erro durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(mini(_failures, 1))


func _check_map_and_click() -> void:
	for i in 1200:
		if _world.hud.minimap.is_ready():
			break
		await get_tree().process_frame
	_check(_world.hud.minimap.is_ready(), "minimapa pronto")
	_press("map")
	_check(_world._map_panel.is_open() and get_tree().paused, "M abre o mapa e pausa o jogo")
	var view := _world._map_panel.view
	await get_tree().process_frame
	await get_tree().process_frame
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = view.to_view(Vector2(-20, 14))
	view._gui_input(click)
	_check(not get_tree().paused, "clicar no mapa fecha o menu")
	await _wait_travel()
	_check(Vector2(_world.player.global_position.x, _world.player.global_position.z).distance_to(Vector2(-20, 14)) < 1.6, "e leva até o ponto clicado")
	_world.player.combat.aim_override = Vector3(-10, 0, 8)
	_press("walk_to")
	await _wait_travel()
	_check(Vector2(_world.player.global_position.x, _world.player.global_position.z).distance_to(Vector2(-10, 8)) < 1.6, "botão direito anda até o ponto")
	_world.player.combat.aim_override = _world.npcs["npc_blacksmith_garin"].global_position
	_press("walk_to")
	await _wait_travel()
	_check(_world.dialogue_panel.visible and _near_npc("npc_blacksmith_garin"), "botão direito em um NPC anda e conversa")
	_world.dialogue_panel.close()
	_world.player.combat.aim_override = null
	var wings := Inventory.make_item(GameDatabase.get_item_by_id("wing_brass_glider"), "rare")
	Inventory.items.append(wings)
	_check(not Inventory.equip(wings, 1) and not _world.player.combat._wings.visible, "asas pedem nível")
	_check(Inventory.equip(wings, 8) and _world.player.combat._wings.visible, "asas equipadas aparecem nas costas")
	Inventory.unequip("wings")
	_check(not _world.player.combat._wings.visible, "e somem ao guardar")
	for item in GameDatabase.equipment:
		if item["slot"] == "wings":
			_check(WingVisual.STYLES.has(item["id"]), "modelo de %s" % item["name"])


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _near_npc(npc_id: String) -> bool:
	return _world.npcs.has(npc_id) and _world.npcs[npc_id].global_position.distance_to(_world.player.global_position) < 3.2


func _wait_travel() -> void:
	await _frames(3)
	var begin := _world.player.global_position
	var steps := 0
	while _world.auto_travel.active and steps < 6000:
		await get_tree().physics_frame
		steps += 1
	print("  %.0f m em %.1f s, novas buscas: %d, células: %d" % [begin.distance_to(_world.player.global_position), steps / 60.0,
			_world.auto_travel._retries, _world.auto_travel._finder._closed.size() if _world.auto_travel._finder else 0])
	await _frames(20)


func _wait_map(map_id: String) -> void:
	var limit := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < limit:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene is GameMap and scene.map_id == map_id and scene.is_node_ready():
			_world = scene
			# Durante a viagem as teclas não chegam ao jogo.
			while LoadingScreen._current != null:
				await get_tree().process_frame
			await _frames(30)
			return
	_check(false, "chegou a %s" % map_id)
	get_tree().quit(1)


func _alt(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.alt_pressed = true
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	print("[%s] %s" % ["OK" if condition else "FALHA", description])
	if not condition:
		_failures += 1


## Andar com o botão direito continua durante uma magia; o golpe comum de quem já soltou o botão faz parar.
func _check_cast_walking() -> void:
	var player := _world.player
	var start := player.global_position
	_world.travel_to_point(Vector2(start.x, start.z + 14.0))
	await _frames(20)
	player.combat.add_fury(100.0)
	var used := player.combat.use_skill(0)
	var from := player.global_position
	await _frames(20)
	_check(used and _world.auto_travel.active and player.global_position.distance_to(from) > 0.4, "a magia não interrompe a caminhada (%.1f m)" % player.global_position.distance_to(from))
	await _wait_travel()
	_world.travel_to_point(Vector2(start.x, start.z))
	await _frames(20)
	player.combat.busy_left = 0.0
	player.combat.attack()
	await _frames(5)
	_check(not _world.auto_travel.active, "o golpe comum faz parar quem já soltou o botão direito")
	while player.combat.busy_left > 0.0:
		await _frames(1)
	player.combat.cooldowns.fill(0.0)
