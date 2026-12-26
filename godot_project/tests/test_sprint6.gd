extends Node
## Teste automático do Sprint 6: título, salvamento, pausa e trilha. Execute na raiz do projeto:
##   godot --headless --path godot_project res://tests/test_sprint6.tscn
## Usa um arquivo próprio e nunca toca na partida do jogador.

class ErrorCounter extends Logger:
	var count := 0

	func _log_error(_function: String, file: String, _line: int, _code: String, _rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING and not file.contains("rendering/dummy"):
			count += 1


const TEST_SAVE := "user://teste_sprint6.save"

var _failures := 0
var _errors := ErrorCounter.new()


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	process_mode = Node.PROCESS_MODE_ALWAYS
	OS.add_logger(_errors)
	SaveGame.path = TEST_SAVE
	_delete_save()
	await get_tree().process_frame
	var tree := get_tree()
	tree.current_scene = null

	tree.change_scene_to_file(PlayerSession.MAPS["valen_bastion"])
	var world := await _wait_map("valen_bastion")
	_check(not SaveGame.save() and not SaveGame.has_save(), "mapa aberto direto não grava partida")

	tree.change_scene_to_file(PauseMenu.TITLE_SCENE)
	var title := await _wait_title()
	_check(title.continue_button == null and title.new_button != null, "sem partida, o título só oferece Novo personagem")
	title.new_button.pressed.emit()
	for entry: Dictionary in GameDatabase.classes:
		title.class_panel.select(entry["id"])
	title.class_panel.select("blade_vanguard")
	title.class_panel.start_button.pressed.emit()
	world = await _wait_map("valen_bastion")
	_check(SaveGame.active and SaveGame.has_save(), "novo jogo começa em Valen e já fica salvo")
	_check(GameAudio.current == "valen" and GameAudio._player.playing, "toca a trilha de Valen")

	# Uma partida com um pouco de tudo.
	world.player.combat.gain_experience(1200)
	Inventory.gold = 345
	Inventory.potions = 3
	Inventory.add_drop(LootTable.material_drop("gem_soul"))
	Inventory.add_drop(LootTable.equipment_drop(GameDatabase.get_item_by_id("wpn_crimson_fang"), "excellent", 10))
	Inventory.equipped["weapon"]["level"] = 6
	Inventory.add_pet(GameDatabase.get_item_by_id("pet_luma_fox"))
	QuestLog.completed.append("q_main_01_valen_awakening")
	QuestLog.accept(GameDatabase.get_quest_by_id("q_side_01_first_upgrade"))
	PlayerSession.travel("valen_bastion", "crypt_of_embers")
	world = await _wait_map("crypt_of_embers")
	PlayerSession.opened.append("chest_armory")
	_check(GameAudio.current == "crypt", "a Cripta troca a trilha")
	var before := _snapshot(world)

	_key(KEY_ESCAPE)
	await _frames(3)
	_check(world.pause_menu.is_open() and tree.paused, "Esc abre a pausa")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(not world.pause_menu.is_open() and not tree.paused, "e Esc de novo volta ao jogo")
	world.pause_menu.open()
	world.pause_menu._leave.pressed.emit()
	title = await _wait_title()
	_check(not tree.paused and not SaveGame.active and title.continue_button != null and title.continue_button.text.contains("Cripta das Brasas"), "volta ao título, que oferece continuar: %s" % (title.continue_button.text if title.continue_button else "nada"))

	PlayerSession.reset()
	Inventory.reset()
	QuestLog.reset()
	title.continue_button.pressed.emit()
	world = await _wait_map("crypt_of_embers")
	var after := _snapshot(world)
	_check(var_to_str(before) == var_to_str(after), "continuar devolve nível, itens, materiais, missões e baús")
	_check(is_instance_valid(world.luma), "a Luma volta junto")
	_check(world.player.global_position.distance_to(world.spawn_point) < 2.0, "recomeça no ponto seguro do mapa")
	_check(Inventory.equip(Inventory.items[0], 10) and Inventory.equipped["weapon"]["item_id"] == "wpn_crimson_fang", "itens carregados continuam utilizáveis")

	(world as CryptOfEmbers).boss.engaged.emit()
	_check(GameAudio.current == "ignis", "a luta com Ignis tem trilha própria")
	(world as CryptOfEmbers).boss.disengaged.emit()
	_check(GameAudio.current == "crypt", "e a da Cripta volta depois")

	# Arquivo cortado no meio.
	SaveGame.active = false
	var bytes := FileAccess.get_file_as_bytes(TEST_SAVE)
	var file := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	file.store_buffer(bytes.slice(0, bytes.size() / 2))
	file.close()
	_check(not SaveGame.has_save() and not SaveGame.continue_game() and SaveGame.free_slot() == 1, "partida estragada é recusada sem travar e o lugar dela não é reaproveitado")
	file = FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()

	# Segundo personagem: o primeiro continua intacto.
	tree.change_scene_to_file(PauseMenu.TITLE_SCENE)
	title = await _wait_title()
	title.new_button.pressed.emit()
	title.class_panel.select("sylvan_ranger")
	title.class_panel.name_edit.text = "Íris"
	title.class_panel.start_button.pressed.emit()
	world = await _wait_map("valen_bastion")
	_check(PlayerSession.display_name() == "Íris" and SaveGame.slot == 1 and FileAccess.get_file_as_bytes(TEST_SAVE) == bytes, "personagem novo ocupa outro lugar e não toca no primeiro")
	Inventory.potions = 1
	world.pause_menu.open()
	world.pause_menu._save_now()
	_check(world.pause_menu._status.text == "Jogo salvo." and SaveGame.read_slot(1)["potions"] == 1, "o menu salva na hora")
	Inventory.potions = 2
	world.pause_menu._leave.pressed.emit()
	title = await _wait_title()
	_check(title.characters != null and title.characters.selected in [0, 1] and SaveGame.read_slot(1)["potions"] == 2, "trocar personagem salva e abre a seleção")
	title.characters.select(1)
	title.characters.delete_button.pressed.emit()
	_check(title.characters.delete_button.text.contains("Apagar mesmo") and not SaveGame.read_slot(1).is_empty(), "apagar pede confirmação")
	title.characters.delete_button.pressed.emit()
	_check(SaveGame.read_slot(1).is_empty() and FileAccess.get_file_as_bytes(TEST_SAVE) == bytes, "e apaga só o escolhido")
	title.characters.select(0)
	title.characters.play_button.pressed.emit()
	world = await _wait_map("crypt_of_embers")
	_check(var_to_str(_snapshot(world)) == var_to_str(before), "o primeiro personagem volta como estava")
	SaveGame.active = false

	var volume := GameAudio.volumes[GameAudio.MUSIC_BUS]
	GameAudio.set_volume(GameAudio.MUSIC_BUS, 0.0)
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index(GameAudio.MUSIC_BUS)), "volume zero silencia a música")
	GameAudio.set_volume(GameAudio.MUSIC_BUS, volume)

	_delete_save()
	_check(_errors.count == 0, "nenhum erro de script durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	tree.quit(1 if _failures > 0 else 0)


func _snapshot(world: GameMap) -> Array:
	return [world.player.combat.level, world.player.combat.experience, Inventory.gold, Inventory.potions, Inventory.items, Inventory.equipped,
			Inventory.materials, QuestLog.progress, QuestLog.completed, PlayerSession.opened].duplicate(true)


func _wait_map(id: String) -> GameMap:
	var old := get_tree().current_scene
	var limit := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < limit:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene is GameMap and scene != old and scene.map_id == id:
			break
	await _frames(20)
	return get_tree().current_scene as GameMap


func _wait_title() -> TitleScreen:
	for i in 300:
		await get_tree().process_frame
		if get_tree().current_scene is TitleScreen:
			break
	await _frames(3)
	return get_tree().current_scene as TitleScreen


func _delete_save() -> void:
	for i in SaveGame.SLOTS:
		if FileAccess.file_exists(SaveGame.slot_path(i)):
			SaveGame.delete_slot(i)


func _key(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
	Input.flush_buffered_events()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	print("[%s] %s" % ["OK" if condition else "FALHA", description])
	if not condition:
		_failures += 1
