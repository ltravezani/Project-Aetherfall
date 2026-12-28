extends Node
## Teste automático da interface: barra, habilidades, inventário, baú e opções. Execute na raiz do projeto:
##   godot --headless --path godot_project res://tests/test_interface.tscn

class ErrorCounter extends Logger:
	var count := 0

	func _log_error(_function: String, file: String, _line: int, _code: String, _rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING and not file.contains("rendering/dummy"):
			count += 1


const TEST_SETTINGS := "user://teste_ajustes.cfg"

var _failures := 0
var _errors := ErrorCounter.new()
var _world: GameMap


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	process_mode = Node.PROCESS_MODE_ALWAYS
	OS.add_logger(_errors)
	GraphicsQuality.settings_path = TEST_SETTINGS
	# Sem tela, a janela começa minúscula; este é o menor tamanho que os menus prometem atender.
	get_window().size = Vector2i(1152, 648)
	_world = load(PlayerSession.MAPS["valen_bastion"]).instantiate()
	add_child(_world)
	await _frames(20)
	await _test_bar()
	await _test_skills()
	await _test_inventory()
	await _test_stash()
	await _test_options()
	await _test_big_window()
	DirAccess.remove_absolute(TEST_SETTINGS)
	_check(_errors.count == 0, "nenhum erro de script durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _test_bar() -> void:
	var bar: ActionBar = _world.hud.action_bar
	_check(bar.slots.map(func(slot: HotbarSlot) -> String: return slot.action) == ["sk_twisting_slash", "sk_valen_leap", "sk_aether_bastion", "sk_valen_rift", "potion", "", "", "dash"], "barra padrão da Vanguarda")
	_check(bar.health_text.text == "%d\nVida" % ceili(_world.player.health.current), "globo mostra a vida")
	_world.player.health.current *= 0.5
	await _seconds(0.8)
	_check(absf(float(bar._globe.get_shader_parameter("health")) - 0.5) < 0.05, "o líquido desce com a vida")
	_world.player.health.revive()
	var portrait := _world.hud.portrait.get_global_rect()
	var minimap := _world.hud.minimap.get_global_rect()
	var screen := get_viewport().get_visible_rect()
	_check(screen.encloses(portrait) and portrait.position.x < 40.0 and portrait.position.y < 40.0, "retrato no canto superior esquerdo")
	_check(not portrait.intersects(minimap), "retrato e minimapa não se sobrepõem")
	_check(screen.encloses(bar.get_global_rect()), "a barra cabe na tela")
	_check(not bar.get_global_rect().intersects(_world.hud.prompt.get_global_rect()), "o aviso do E fica acima da barra")
	for pair: Array in [["inventory", _world.inventory_panel], ["skills", _world.skill_panel], ["journal", _world.journal], ["map", _world._map_panel], ["menu", _world.pause_menu]]:
		bar.menu_requested.emit(pair[0])
		_check(pair[1].is_open() and get_tree().paused, "botão redondo abre %s" % pair[0])
		await _frames(3)
		_check(screen.encloses(pair[1]._frame.get_global_rect()), "%s cabe em %s: %s" % [pair[0], screen.size, pair[1]._frame.size])
		pair[1].close()


func _test_skills() -> void:
	var panel: SkillPanel = _world.skill_panel
	await _press(KEY_K)
	_check(panel.is_open(), "K abre as habilidades")
	_check(panel.slots[5]._can_drop_data(Vector2.ZERO, {"action": "sk_valen_leap"}) and not panel.slots[5]._can_drop_data(Vector2.ZERO, {"item": {}}), "espaço da barra aceita habilidade, não item")
	panel.slots[5]._drop_data(Vector2.ZERO, {"action": "sk_valen_leap"})
	await _frames(2)
	_check(PlayerSession.hotbar == (["sk_twisting_slash", "", "sk_aether_bastion", "sk_valen_rift", "potion", "sk_valen_leap", ""] as Array[String]), "arrastar muda a habilidade de lugar")
	await _drag(panel.slots[5], panel.slots[0])
	_check(PlayerSession.hotbar[0] == "sk_valen_leap" and PlayerSession.hotbar[5] == "sk_twisting_slash", "soltar em um espaço ocupado troca os dois")
	await _press(KEY_K)
	_check(not panel.is_open(), "K também fecha")
	var combat := _world.player.combat
	combat.add_fury(100.0)
	await _press(KEY_6)
	_check(combat.cooldowns[0] > 0.0 and combat.cooldowns[1] == 0.0, "a tecla 6 usa a habilidade que foi posta nela")
	_check(_world.hud.action_bar.slots[5].action == "sk_twisting_slash", "a barra acompanha")
	PlayerSession.hotbar.clear()
	PlayerSession.check_hotbar(combat.skills)
	PlayerSession.hotbar_changed.emit()


func _test_inventory() -> void:
	Inventory.reset()
	var ring := Inventory.make_item(GameDatabase.get_item_by_id("acc_ember_ring"), "rare")
	var plate := Inventory.make_item(GameDatabase.get_item_by_id("arm_valen_plate"), "magic")
	Inventory.items.append_array([ring, plate])
	_world.player.combat.level = 30
	var panel: InventoryPanel = _world.inventory_panel
	panel.open()
	_check(ring["cell"] == 0 and plate["cell"] == 1, "itens sem lugar vão para os primeiros quadros")
	_bag_cell(panel, 17)._drop_data(Vector2.ZERO, {"item": ring})
	await _frames(2)
	_check(ring["cell"] == 17 and _bag_cell(panel, 17).item == ring and _bag_cell(panel, 0).item.is_empty(), "arrastar leva o item para outro quadro")
	# Este é arrastado com o mouse de verdade.
	await _drag(_bag_cell(panel, 17), _bag_cell(panel, 1))
	_check(ring["cell"] == 1 and plate["cell"] == 17 and Inventory.items.size() == 2, "soltar sobre outro item troca os dois")
	var doll := {}
	for slot: ItemSlot in panel._doll_slots.get_children():
		doll[slot.slot] = slot
	_check(doll.size() == Inventory.PLACES.size() and doll["armor"]._can_drop_data(Vector2.ZERO, {"item": plate}) and not doll["armor"]._can_drop_data(Vector2.ZERO, {"item": ring}), "o espaço da armadura só aceita armadura")
	await _drag(_bag_cell(panel, 17), doll["armor"])
	_check(is_same(Inventory.equipped.get("armor"), plate) and Inventory.items.size() == 1, "soltar no herói equipa")
	_bag_cell(panel, 25)._drop_data(Vector2.ZERO, {"item": plate})
	await _frames(2)
	_check(not Inventory.equipped.has("armor") and plate["cell"] == 25, "arrastar para fora do herói guarda no quadro escolhido")
	panel._sort(Inventory.items)
	_check(plate["cell"] == 0 and ring["cell"] == 1, "organizar junta por tipo")
	var tip: Control = _bag_cell(panel, 0)._make_custom_tooltip("")
	_check(tip is SteamFrame, "o item tem uma ficha ao passar o mouse")
	tip.free()
	panel.close()


func _test_stash() -> void:
	var chest: CryptObject = _world.get_node("Stash")
	_world.player.global_position = chest.global_position + chest.global_basis.z * 1.5 + Vector3.UP * 0.2
	await _seconds(0.5)
	_check(_world.player.interaction_target == chest, "chega ao baú na praça de Valen")
	await _press(KEY_E)
	var panel: InventoryPanel = _world.inventory_panel
	_check(panel.is_open() and panel._stash_box.visible, "E abre o baú ao lado da mochila")
	await _frames(3)
	_check(get_viewport().get_visible_rect().encloses(panel._frame.get_global_rect()), "baú e mochila cabem juntos: %s" % panel._frame.size)
	var item := Inventory.items[0]
	(panel._stash_grid.get_child(9) as ItemSlot)._drop_data(Vector2.ZERO, {"item": item})
	await _frames(2)
	_check(Inventory.stash.size() == 1 and Inventory.items.size() == 1 and item["cell"] == 9, "arrastar guarda no baú")
	panel._quick_move(item)
	_check(Inventory.stash.is_empty() and Inventory.items.size() == 2, "botão direito traz de volta")
	panel.close()


func _test_options() -> void:
	var menu: PauseMenu = _world.pause_menu
	menu.open()
	for page: String in PauseMenu.PAGES:
		menu.show_page(page)
		await _frames(2)
		_check(get_viewport().get_visible_rect().encloses(menu._frame.get_global_rect()), "página %s cabe: %s" % [page, menu._frame.size])
	GraphicsQuality.set_profile(GraphicsQuality.Profile.HIGH)
	GraphicsQuality.set_option("shadows", 0)
	var sun: DirectionalLight3D = _world.get_node("Sun")
	_check(GraphicsQuality.profile == GraphicsQuality.Profile.CUSTOM and not sun.shadow_enabled, "mudar uma opção vira qualidade personalizada")
	GraphicsQuality.set_option("shadows", 2)
	_check(GraphicsQuality.profile == GraphicsQuality.Profile.HIGH and sun.shadow_enabled, "e voltar ao valor volta ao perfil")
	GraphicsQuality.set_option("numbers", false)
	var config := ConfigFile.new()
	config.load(TEST_SETTINGS)
	_check(config.get_value("video", "numbers") == false, "opções valem na hora e ficam guardadas")
	menu.close()


func _bag_cell(panel: InventoryPanel, cell: int) -> ItemSlot:
	return panel._bag_grid.get_child(cell)


func _drag(from: Control, to: Control) -> void:
	var start := from.get_global_rect().get_center()
	var end := to.get_global_rect().get_center()
	_mouse_button(start, true)
	for i in 6:
		var motion := InputEventMouseMotion.new()
		motion.position = start.lerp(end, (i + 1) / 6.0)
		motion.global_position = motion.position
		motion.relative = (end - start) / 6.0
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(motion, true)
		await _frames(1)
	_mouse_button(end, false)
	await _frames(3)


func _mouse_button(at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = at
	event.global_position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	get_viewport().push_input(event, true)


func _press(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _seconds(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _check(ok: bool, text: String) -> void:
	print("[%s] %s" % ["OK" if ok else "FALHA", text])
	if not ok:
		_failures += 1


## Em uma tela grande a interface cresce junto, e nada passa da borda em nenhum tamanho.
func _test_big_window() -> void:
	get_window().size = Vector2i(1920, 1164)
	for size: int in [0, 1, 2]:
		GraphicsQuality.set_option("ui_size", size)
		await _frames(4)
		var factor := get_window().content_scale_factor
		var screen := get_viewport().get_visible_rect()
		var fits := screen.encloses(_world.hud.action_bar.get_global_rect()) and screen.encloses(_world.hud.chat.get_global_rect()) and screen.encloses(_world.hud.tracker.get_global_rect())
		for panel: MenuPanel in [_world.inventory_panel, _world.skill_panel, _world.hero_panel, _world.pause_menu]:
			panel.open()
			await _frames(3)
			fits = fits and screen.encloses(panel._frame.get_global_rect())
			panel.close()
		_check(fits and factor > 1.15, "interface de tamanho %d (%.2fx) cabe em 1920 x 1164" % [size, factor])
	GraphicsQuality.set_option("ui_size", 1)
	get_window().size = Vector2i(1152, 648)
