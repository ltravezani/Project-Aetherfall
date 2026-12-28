extends Node
## Teste automático do Sprint 4: missões, mochila, forja e aura do refino. Execute na raiz do projeto:
##   godot --headless --path godot_project res://tests/test_sprint4.tscn
## Para rodar só uma parte: acrescente "-- missoes", "-- mochila", "-- forja" ou "-- aura".

## Conta erros de script: um deles interrompe a função no meio e, sem isto, o teste passaria.
class ErrorCounter extends Logger:
	var count := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING:
			count += 1


const WORLD := preload("res://scenes/world/valen_bastion.tscn")
const MAIN_QUEST := "q_main_01_valen_awakening"
const FORGE_QUEST := "q_side_01_first_upgrade"

var _failures := 0
var _errors := ErrorCounter.new()
var _world: Node
var _player: Player
var _combat: PlayerCombat


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	# O teste precisa continuar enquanto os menus pausam o jogo.
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(40)
	OS.add_logger(_errors)
	_world = WORLD.instantiate()
	_world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_world)
	get_tree().current_scene = self
	_player = _world.player
	_combat = _player.combat
	await _frames(20)
	var parts := OS.get_cmdline_user_args()
	if parts.is_empty() or "missoes" in parts:
		await _test_quests()
	_reset()
	if parts.is_empty() or "mochila" in parts:
		await _test_inventory()
	_reset()
	if parts.is_empty() or "forja" in parts:
		await _test_forge()
	_reset()
	if parts.is_empty() or "aura" in parts:
		await _test_aura()
	_check(_errors.count == 0, "nenhum erro de script durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


## A cadeia inteira, com as teclas que o jogador usa.
func _test_quests() -> void:
	var main := GameDatabase.get_quest_by_id(MAIN_QUEST)
	var forge := GameDatabase.get_quest_by_id(FORGE_QUEST)
	var panel: DialoguePanel = _world.dialogue_panel
	var kael := _npc("npc_guild_captain_kael")
	var garin := _npc("npc_blacksmith_garin")
	_check(_world.luma == null and QuestLog.state(main) == QuestLog.State.AVAILABLE and QuestLog.state(forge) == QuestLog.State.LOCKED, "começa sem Luma, com a missão do Kael e a do Garin bloqueada")
	_check(_tracker_text().contains("Capitão Kael (nor"), "rastreador indica o Kael e a direção: %s" % _tracker_text())
	QuestLog.notify("kill", "slime_aether")
	_check(QuestLog.progress.is_empty(), "abates antes de aceitar não contam")

	await _talk(kael)
	await _press(KEY_1)
	_check(panel._text_label.text.contains(main["briefing"]) and panel._text_label.text.contains("Luma"), "Kael explica a missão e a recompensa")
	await _press(KEY_1)
	_check(QuestLog.state(main) == QuestLog.State.ACTIVE, "aceitar a missão pelo diálogo")
	_check(garin.get_node("Icon").text == "!" and garin.get_node("Icon").modulate == QuestLog.MAIN_COLOR, "o Garin ganha um ! vermelho, porque a missão da história pede a conversa")
	_check(QuestLog.signs_for_npc(kael.npc_id) == [["!", QuestLog.SIDE_COLOR]] and kael.get_node("Icon").modulate == QuestLog.SIDE_COLOR, "o Kael fica com o ! amarelo do contrato")
	await _press(KEY_ESCAPE)

	for i in 5:
		_world.spawners["slime_aether"].alive()[0].health.take_damage(99999.0)
	await _frames(3)
	_check(QuestLog.progress[MAIN_QUEST] == [5, 0], "5 slimes derrotados no pomar contam %s" % [QuestLog.progress[MAIN_QUEST]])
	_check(_tracker_text().contains("5/5") and _tracker_text().contains("Garin"), "rastreador mostra a contagem")
	await _talk(garin)
	_check(QuestLog.state(main) == QuestLog.State.READY, "falar com Garin completa os objetivos")
	await _press(KEY_ESCAPE)
	_check(_icon(kael) == "?" and kael._second_icon.visible and kael._second_icon.modulate == QuestLog.SIDE_COLOR, "Kael mostra ? vermelho para a entrega e ! amarelo do contrato")

	var gold := Inventory.gold
	var total := _total_experience()
	await _talk(kael)
	await _press(KEY_1)
	await _press(KEY_1)
	_check(QuestLog.state(main) == QuestLog.State.DONE and Inventory.gold == gold + 180 and _total_experience() == total + 220, "entrega dá 180 de ouro e 220 de experiência")
	await _press(KEY_ESCAPE)
	_check(is_instance_valid(_world.luma) and Inventory.equipped["pet"]["item_id"] == "pet_luma_fox", "Luma chega como recompensa")
	_check(not QuestLog.turn_in(main) and Inventory.gold == gold + 180, "a recompensa só sai uma vez")
	_check(_icon(garin) == "!" and garin.get_node("Icon").modulate == QuestLog.SIDE_COLOR, "a missão secundária do Garin é liberada, em amarelo")

	await _talk(garin)
	await _press(KEY_1)
	await _press(KEY_1)
	_check(QuestLog.state(forge) == QuestLog.State.ACTIVE, "aceitar a missão do Garin")
	await _press(KEY_ESCAPE)
	for i in 4:
		_world.spawners["goblin_scavenger"].alive()[0].health.take_damage(99999.0)
	await _frames(3)
	_check(QuestLog.progress[FORGE_QUEST] == [4, 0], "4 goblins derrotados na torre contam")

	Inventory.materials["mat_aether_dust"] = 1
	Inventory.gold = 180
	await _talk(garin)
	await _press(KEY_2)
	var forge_panel: ForgePanel = _world.forge_panel
	_check(forge_panel.is_open() and get_tree().paused and not panel.is_open(), "a opção da forja abre o menu e pausa o jogo")
	forge_panel._forge_button.pressed.emit()
	await _seconds(0.8)
	_check(Inventory.equipped["weapon"]["level"] == 1 and Inventory.gold == 30 and Inventory.material_count("mat_aether_dust") == 0, "refino até +1 cobra 150 de ouro e 1 pó etéreo")
	_check(QuestLog.state(forge) == QuestLog.State.READY, "e completa a missão")
	await _press(KEY_ESCAPE)
	_check(not get_tree().paused and _player.input_enabled, "Esc fecha a forja e solta o jogador")
	await _talk(garin)
	await _press(KEY_1)
	await _press(KEY_1)
	await _press(KEY_ESCAPE)
	_check(QuestLog.completed == [MAIN_QUEST, FORGE_QUEST] and Inventory.items.any(func(item: Dictionary) -> bool: return item["item_id"] == "acc_aether_pendant"), "cadeia completa, com o Amuleto de Cristal Etéreo na mochila")

	await _press(KEY_Q)
	_check(_world.journal.is_open() and _world.journal._list.get_child_count() == 2 * (QuestLog.completed.size() + GameDatabase.quests.filter(func(quest: Dictionary) -> bool: return QuestLog.state(quest) == QuestLog.State.AVAILABLE).size() + _world.hud.tracker.activities().size()), "Q abre o diário com as missões disponíveis e as duas concluídas")
	await _press(KEY_Q)
	_check(not _world.journal.is_open() and not get_tree().paused, "Q também fecha")


func _test_inventory() -> void:
	var panel: InventoryPanel = _world.inventory_panel
	var sword := GameDatabase.get_item_by_id("wpn_iron_greatsword")
	await _press(KEY_I)
	_check(panel.is_open() and get_tree().paused, "I abre a mochila e pausa o jogo")
	await _press(KEY_I)
	_check(not panel.is_open() and not get_tree().paused, "I também fecha")

	var canvas := Control.new()
	var without_icon: Array[String] = []
	canvas.draw.connect(func() -> void:
		for id: String in GameDatabase.equipment.map(func(entry: Dictionary) -> String: return entry["id"]) \
				+ GameDatabase.economy["materials"].map(func(entry: Dictionary) -> String: return entry["id"]) + ItemStats.STATS.keys():
			if not ItemIcon.draw_icon(canvas, id, Vector2.ZERO):
				without_icon.append(id))
	add_child(canvas)
	await canvas.draw
	canvas.queue_free()
	_check(without_icon.is_empty(), "todo equipamento, material e atributo tem ícone %s" % [without_icon])

	var wrong: Array[String] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for rarity: Dictionary in GameDatabase.rarities:
		for i in 200:
			var affixes: Array = LootTable.equipment_drop(sword, rarity["id"], 5, rng)["affixes"]
			var stats := {}
			for affix: Dictionary in affixes:
				stats[affix["stat"]] = true
				if affix["value"] <= 0.0:
					wrong.append("%s zero" % affix["stat"])
			if affixes.size() < rarity["affix_count"][0] or affixes.size() > rarity["affix_count"][1] or stats.size() != affixes.size():
				wrong.append("%s %d" % [rarity["id"], affixes.size()])
	_check(wrong.is_empty(), "quantidade de bônus segue a raridade, sem repetir %s" % [wrong])
	_check(ItemStats.parse_bonus("+8% Dano Crítico, +6% Resistência a Fogo") == {"crit_damage": 0.08, "fire_resist": 0.06}, "bônus fixo lido do texto do JSON")
	var unread := GameDatabase.equipment.filter(func(item: Dictionary) -> bool: return item.has("bonus") and item["slot"] != "pet" and ItemStats.parse_bonus(item["bonus"]).size() != item["bonus"].split(",").size())
	_check(unread.is_empty(), "todos os bônus do JSON são entendidos")

	var better := Inventory.make_item(sword, "rare", [{"stat": "attack", "value": 10.0}, {"stat": "health", "value": 50.0}, {"stat": "speed", "value": 0.1}] as Array[Dictionary])
	Inventory.items.append(better)
	var attack := _combat.attack_power
	var health := _player.health.maximum
	var speed := _player.move_speed
	panel.open()
	panel.select(better)
	panel.act_on_selected()
	_check(is_same(Inventory.equipped["weapon"], better) and Inventory.items.size() == 1, "equipar troca a espada antiga de lugar")
	_check(is_equal_approx(_combat.attack_power, attack + 10.0) and is_equal_approx(_player.health.maximum, health + 50.0) and is_equal_approx(_player.move_speed, speed * 1.1), "ataque, vida e velocidade mudam na hora")
	panel.select(better)
	panel.act_on_selected()
	_check(not Inventory.equipped.has("weapon") and not _combat._weapon.visible and _combat.attack_power < attack, "sem arma, a espada some da mão e o ataque cai")
	panel.select(better)
	panel.act_on_selected()

	var plate := Inventory.make_item(GameDatabase.get_item_by_id("arm_valen_plate"), "rare")
	var bow := Inventory.make_item(GameDatabase.get_item_by_id("wpn_windsong_bow"), "normal")
	Inventory.items.append_array([plate, bow])
	_combat.level = 1
	Inventory.equipment_changed.emit()
	_check(not Inventory.equip(plate, 1) and ItemStats.equip_problem(plate, 1) == "Requer nível 10", "armadura de nível 10 é recusada no nível 1")
	_check(not Inventory.equip(bow, 50) and ItemStats.equip_problem(bow, 50).begins_with("Só para Guardiã"), "arco é só para a Guardiã Silvestre")
	var defense := _player.health.defense
	_check(Inventory.equip(plate, 10) and is_equal_approx(_player.health.defense, defense + 15.0), "com nível suficiente, a armadura soma defesa")
	panel.close()

	# Venda com a Lyra, por diálogo.
	var gold := Inventory.gold
	var count := Inventory.items.size()
	await _talk(_npc("npc_merchant_lyra"))
	await _press(KEY_2)
	panel.select(bow)
	panel.act_on_selected()
	_check(panel.is_open() and Inventory.gold == gold + ItemStats.sell_price(bow) and Inventory.items.size() == count - 1, "Lyra compra um item da mochila por %d de ouro" % ItemStats.sell_price(bow))
	panel.close()
	_check(_player.input_enabled and not get_tree().paused, "fechar a venda encerra a conversa")

	# Sem a Luma, basta andar por cima.
	if is_instance_valid(_world.luma):
		_world.luma.set_physics_process(false)
	var spot: Vector3 = _world.ground_point([0, 0, -40])
	_player.global_position = spot + Vector3.UP * 0.1
	await _frames(5)
	var fallen := LootDrop.scatter(_world, _world.terrain, spot + Vector3(0, 0, -5), [LootTable.material_drop("gem_soul")] as Array[Dictionary])
	await _seconds(1.2)
	var before := Inventory.material_count("gem_soul")
	_player.global_position = fallen[0].global_position
	await _seconds(0.3)
	_check(before == 0 and Inventory.material_count("gem_soul") == 1, "andar por cima recolhe o item")

	var total := 20000
	var seen := {}
	for i in total:
		for drop in LootTable.roll(GameDatabase.get_monster_by_id("slime_aether"), rng):
			if drop["kind"] == "material":
				seen[drop["material_id"]] = seen.get(drop["material_id"], 0) + 1
	var chances: Dictionary = GameDatabase.economy["drop_tables"]["normal_monster"]["material_chances"]
	var off := chances.keys().filter(func(id: String) -> bool: return absf(float(seen.get(id, 0)) / total - chances[id]) > 0.012)
	_check(off.is_empty(), "20 mil sorteios de materiais seguem as chances do JSON %s" % [off])


func _test_forge() -> void:
	var table: Array = GameDatabase.economy["upgrade_table"]
	var weapon := Inventory.equipped["weapon"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	_check(Forge.upgrade(weapon).is_empty() and weapon["level"] == 0, "sem material nada acontece")
	_stock(1000)
	Inventory.gold = 100
	_check(Forge.problem(weapon) == "Faltam 50 de ouro" and Forge.upgrade(weapon).is_empty() and Inventory.gold == 100, "sem ouro nada é cobrado")

	var wrong: Array[String] = []
	for level in 15:
		_stock(100000)
		var wins := 0
		var tries := 3000
		for i in tries:
			weapon["level"] = level
			Inventory.gold = 100000
			var result := Forge.upgrade(weapon, false, rng)
			var risk := 0 if level < 9 else 1 if level < 12 else 2
			var expected: int = level + 1 if result["success"] else level - risk
			if weapon["level"] != expected or Inventory.gold != 100000 - int(table[level]["gold_cost"]):
				wrong.append("+%d: nível %d, ouro %d" % [level + 1, weapon["level"], Inventory.gold])
				break
			wins += int(result["success"])
		if absf(float(wins) / tries - table[level]["success_rate"]) > 0.04:
			wrong.append("+%d: %.2f" % [level + 1, float(wins) / tries])
	_check(wrong.is_empty(), "de +1 a +15, chance, custo e perda seguem a tabela %s" % [wrong])
	weapon["level"] = 15
	_check(Forge.upgrade(weapon).is_empty() and weapon["level"] == 15, "+15 é o limite")

	_stock(1000)
	Inventory.gold = 10000000
	var kept := true
	var used := 0
	for i in 200:
		weapon["level"] = 13
		var result := Forge.upgrade(weapon, true, rng)
		kept = kept and weapon["level"] >= 13
		used += int(result["protected"])
	_check(kept and used > 0 and Inventory.material_count(Forge.PROTECTION) == 1000 - used, "o amuleto evita a perda e só é gasto nas falhas (%d de 200)" % used)

	weapon["level"] = 0
	Inventory.notify_item_changed(weapon)
	var base := _combat.attack_power
	weapon["level"] = 10
	Inventory.notify_item_changed(weapon)
	_check(is_equal_approx(_combat.attack_power - base, 24.0 * 0.9), "+10 dá 90%% a mais no poder da arma (%.1f)" % (_combat.attack_power - base))

	var panel: ForgePanel = _world.forge_panel
	weapon["level"] = 9
	_stock(5)
	Inventory.gold = 50000
	panel.open()
	_check(panel._protect.visible and panel._risk_label.text.contains("60%") and panel._risk_label.text.contains("perde 1 nível"), "o menu mostra a chance e o risco")
	panel.preview(13)
	_check(panel._weapon.level == 13 and weapon["level"] == 9 and _combat._weapon.level == 10, "a prévia da aura não muda a arma")
	panel.forge()
	await _frames(3)
	await _press(KEY_ESCAPE)
	await _seconds(0.7)
	_check(Inventory.gold == 50000 and weapon["level"] == 9 and not get_tree().paused, "fechar durante a martelada cancela sem custo")


func _test_aura() -> void:
	var weapon := Inventory.equipped["weapon"]
	var visual := _combat._weapon
	var seen: Array[String] = []
	var glow: Array[float] = []
	for level in 16:
		weapon["level"] = level
		Inventory.notify_item_changed(weapon)
		await _frames(1)
		var has_aura := visual.find_children("*", "MeshInstance3D", true, false).any(func(mesh: MeshInstance3D) -> bool: return mesh.material_overlay == visual._aura)
		glow.append(visual._toons[0].get_shader_parameter("upgrade_glow_intensity"))
		seen.append("%s%s%s%s" % ["A" if has_aura else "-", "F" if visual._sparks.emitting else "-", "H" if _combat._halo.visible else "-", "P" if visual._toons[0].get_shader_parameter("upgrade_prismatic") > 0.0 else "-"])
	var expected: Array[String] = []
	for level in 16:
		expected.append("%s%s%s%s" % ["A" if level >= 7 else "-", "F" if level >= 9 else "-", "H" if level >= 11 else "-", "P" if level >= 13 else "-"])
	_check(seen == expected, "aura em +7, faíscas em +9, halo em +11 e arco-íris em +13 %s" % [seen])
	_check(glow[6] == 0.0 and glow[7] > 0.0 and glow[8] > glow[7] and glow[14] > glow[13] and glow[15] > glow[14], "o brilho cresce a cada nível")
	_check(visual.trail_color(Color.RED) != Color.RED and visual.trail_time(0.2) > 0.2, "rastro do golpe toma a cor da aura")
	_check(visual.global_position.distance_to(_player.global_position) < 2.5, "a arma está na mão do jogador")


# --- Apoio -----------------------------------------------------------------------------------


func _reset() -> void:
	get_tree().paused = false
	Inventory.gold = 0
	Inventory.materials.clear()
	Inventory.items.clear()
	Inventory.equipped.erase("armor")
	Inventory.equipped["weapon"] = Inventory.make_item(GameDatabase.get_item_by_id("wpn_iron_greatsword"), "normal")
	Inventory.equipment_changed.emit()
	_player.input_enabled = true


func _stock(count: int) -> void:
	for material: Dictionary in GameDatabase.economy["materials"]:
		Inventory.materials[material["id"]] = count


func _npc(id: String) -> Npc:
	return _world.npcs[id]


func _icon(npc: Npc) -> String:
	return (npc.get_node("Icon") as Label3D).text


func _tracker_text() -> String:
	return " | ".join(_world.hud.tracker.list.get_children().map(func(label: Label) -> String: return label.text))


## Experiência somada desde o nível 1.
func _total_experience() -> int:
	var total := _combat.experience
	for i in _combat.level - 1:
		total += int(GameDatabase.economy["xp_curve"][i]["xp_to_next"])
	return total


## Anda até o NPC e aperta E.
func _talk(npc: Npc) -> void:
	var direction := (Vector3(0, 0, 10) - npc.global_position) * Vector3(1, 0, 1)
	_player.global_position = npc.global_position + direction.normalized() * 1.5 + Vector3.UP * 0.1
	_player.velocity = Vector3.ZERO
	await _frames(10)
	await _press(KEY_E)


func _press(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await _frames(2)


func _seconds(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	print("[%s] %s" % ["OK" if condition else "FALHA", description])
	if not condition:
		_failures += 1
