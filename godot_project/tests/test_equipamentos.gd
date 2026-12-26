extends Node
## Teste da queda de itens e dos doze lugares do herói. Execute na raiz do projeto:
##   godot --headless --path godot_project res://tests/test_equipamentos.tscn

const ROLLS := 20000

class ErrorCounter extends Logger:
	var count := 0

	func _log_error(_function: String, file: String, _line: int, _code: String, _rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING and not file.contains("rendering/dummy"):
			count += 1


var _failures := 0
var _errors := ErrorCounter.new()
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	process_mode = Node.PROCESS_MODE_ALWAYS
	OS.add_logger(_errors)
	GraphicsQuality.settings_path = "user://teste_equipamentos.cfg"
	SaveGame.path = "user://teste_equipamentos.save"
	get_window().size = Vector2i(1152, 648)
	_rng.seed = 5
	_test_data()
	_test_drops()
	_test_affixes()
	_test_forge()
	_test_icons()
	await _test_hero()
	await _test_old_save()
	DirAccess.remove_absolute(GraphicsQuality.settings_path)
	for index in SaveGame.SLOTS:
		if FileAccess.file_exists(SaveGame.slot_path(index)):
			DirAccess.remove_absolute(SaveGame.slot_path(index))
	_check(_errors.count == 0, "nenhum erro de script durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _test_data() -> void:
	for player_class: Dictionary in GameDatabase.classes:
		for level: int in [10, 20]:
			var worn := GameDatabase.equipment.filter(func(item: Dictionary) -> bool:
				return item["class_id"] == player_class["id"] and item["req_level"] == level and item["slot"] in ArmorVisual.PLACES)
			var sets := {}
			for item: Dictionary in worn:
				sets[item["set_id"]] = true
			_check(worn.size() == 5 and sets.size() == 1, "%s tem as cinco peças do nível %d" % [player_class["name"], level])
	for slot: String in LootTable.SLOT_WEIGHTS:
		var count := GameDatabase.equipment.filter(func(item: Dictionary) -> bool: return item["slot"] == slot).size()
		_check(count >= 3, "%s: %d itens" % [ItemStats.SLOT_NAMES[slot], count])


## O defeito antigo: quase todo drop era a arma do nível 1.
func _test_drops() -> void:
	PlayerSession.reset("sylvan_ranger")
	for id: String in ["slime_aether", "ash_cultist", "sylvan_stalker", "corrupted_treant"]:
		var monster := GameDatabase.get_monster_by_id(id)
		var weights: Dictionary = GameDatabase.economy["drop_tables"]["elite_monster" if monster["tier"] == "elite" else "normal_monster"]["rarity_weights"]
		var slots := {}
		var items := {}
		var starters := 0
		var useful := 0
		var levels := 0.0
		var wrong := 0
		for i in ROLLS:
			var drop := LootTable._roll_equipment(monster, weights, _rng)
			var base := GameDatabase.get_item_by_id(drop["item_id"])
			slots[drop["slot"]] = slots.get(drop["slot"], 0) + 1
			items[drop["item_id"]] = true
			starters += int(drop["slot"] == "weapon" and base["req_level"] == 1)
			useful += int(base["class_id"] in ["any", "sylvan_ranger"])
			levels += base["req_level"]
			wrong += int(base["req_level"] > monster["level"] + LootTable.LEVEL_MARGIN)
		print("  %s (nível %d): %d itens diferentes, nível médio %.1f, lugares %s" % [monster["name"], monster["level"], items.size(), levels / ROLLS, slots])
		_check(starters < ROLLS * 0.2 and wrong == 0, "%s: armas iniciais são %.0f%% dos drops" % [monster["name"], 100.0 * starters / ROLLS])
		_check(useful > ROLLS * 0.65, "%s: %.0f%% servem para a classe do herói" % [monster["name"], 100.0 * useful / ROLLS])
		if monster["level"] >= 8:
			_check(slots.size() == LootTable.SLOT_WEIGHTS.size() and slots.values().min() > ROLLS * 0.03, "%s: todo tipo de peça cai" % monster["name"])


func _test_affixes() -> void:
	var wrong: Array[String] = []
	for slot: String in ItemStats.SLOT_AFFIXES:
		for rank in GameDatabase.rarities.size():
			var rarity: String = GameDatabase.rarities[rank]["id"]
			var limits: Array = GameDatabase.rarities[rank]["affix_count"]
			if slot in ItemStats.SMALL_SLOTS:
				limits = [ItemStats.SMALL_COUNTS[rank].x, ItemStats.SMALL_COUNTS[rank].y]
			for i in 60:
				var affixes := ItemStats.roll_affixes(rarity, 20, _rng, slot)
				var stats := {}
				for affix in affixes:
					stats[affix["stat"]] = true
					if not affix["stat"] in ItemStats.SLOT_AFFIXES[slot] or affix["value"] <= 0.0:
						wrong.append("%s %s" % [slot, affix["stat"]])
				if stats.size() != affixes.size() or affixes.size() > limits[1] or affixes.size() < mini(limits[0], ItemStats.SLOT_AFFIXES[slot].size()):
					wrong.append("%s %s %d" % [slot, rarity, affixes.size()])
	_check(wrong.is_empty(), "cada peça só sorteia os bônus dela, na quantidade da raridade %s" % [wrong.slice(0, 4)])


func _test_forge() -> void:
	var plate := Inventory.make_item(GameDatabase.get_item_by_id("arm_valen_plate"), "rare")
	var boots := Inventory.make_item(GameDatabase.get_item_by_id("bts_valen"), "rare")
	plate["level"] = 8
	boots["level"] = 8
	_check(Forge.next_step(boots)["gold_cost"] == roundi(Forge.next_step(plate)["gold_cost"] * 0.3), "refinar as botas custa 30%% do ouro do peito (%d e %d)" % [Forge.next_step(boots)["gold_cost"], Forge.next_step(plate)["gold_cost"]])


func _test_icons() -> void:
	print("--- Ícones")
	var missing := GameDatabase.equipment.filter(func(item: Dictionary) -> bool: return ItemIcon.texture(ItemIcon.PICTURES % item["id"]) == null)
	_check(missing.is_empty(), "todos os %d itens têm foto (faltam: %s)" % [GameDatabase.equipment.size(), missing.map(func(item: Dictionary) -> String: return item["id"])])
	var others: Array = GameDatabase.economy["materials"].map(func(material: Dictionary) -> String: return material["id"])
	others.append_array(["gold", "potion"])
	_check(others.all(func(id: String) -> bool: return ItemIcon.texture(ItemIcon.PICTURES % id) != null), "materiais, ouro e poção também")
	var shapes := ["sword", "orb", "arrow", "dash", "flask"]
	shapes.append_array(ItemIcon.STAT_COLORS.keys())
	for skill: Dictionary in GameDatabase.skills:
		shapes.append(skill["kind"])
	_check(shapes.all(func(id: String) -> bool: return ItemIcon.texture(ItemIcon.SILHOUETTES % id) != null), "%d silhuetas de skills, golpes e números" % shapes.size())
	# Nenhuma arma repete o desenho de outra.
	var pictures := {}
	for item: Dictionary in GameDatabase.equipment:
		pictures[FileAccess.get_md5((ItemIcon.PICTURES % item["id"]).replace("res://", ProjectSettings.globalize_path("res://")))] = true
	_check(pictures.size() == GameDatabase.equipment.size(), "e cada item tem o seu desenho")
	for item: Dictionary in GameDatabase.equipment:
		if item["slot"] in ["ring", "pendant", "earrings"]:
			var shape := ItemShape.build(item["id"])
			_check(shape != null and shape.get_child_count() > 0, "modelo de %s" % item["name"])
			shape.free()


func _test_hero() -> void:
	PlayerSession.reset("blade_vanguard")
	Inventory.reset()
	var world: GameMap = load(PlayerSession.MAPS["valen_bastion"]).instantiate()
	add_child(world)
	await get_tree().create_timer(0.5).timeout
	SaveGame.active = false
	var combat := world.player.combat
	combat.level = 30
	combat._update_stats()
	var before := {"defense": combat._base_defense, "health": combat.health.maximum, "speed": world.player.move_speed, "basic": combat.basic_ratio(), "potion": combat.potion_ratio(), "cooldown": combat.skills[0]["cooldown"]}
	for id: String in ["hlm_valen", "arm_valen_plate", "glv_valen", "pnt_valen", "bts_valen", "acc_brass_earrings"]:
		var item := Inventory.make_item(GameDatabase.get_item_by_id(id), "normal")
		Inventory.items.append(item)
		_check(Inventory.equip(item, 30), "%s vai para o lugar certo" % item["name"])
	_check(is_equal_approx(combat._base_defense, before["defense"] + 32.0), "o conjunto inteiro soma a defesa que o peito somava sozinho")
	_check(is_equal_approx(combat.health.maximum, before["health"] * 1.08), "as calças aumentam a vida em 3%, e duas peças do conjunto, em mais 5%")
	_check(is_equal_approx(world.player.move_speed, before["speed"] * 1.04), "as botas aumentam a velocidade em 4%")
	_check(is_equal_approx(combat.basic_ratio(), before["basic"] + 0.04), "as luvas aumentam o golpe comum em 4%")
	_check(is_equal_approx(combat.skills[0]["cooldown"], before["cooldown"] * 0.97), "o elmo reduz a recarga em 3%")
	_check(is_equal_approx(combat.potion_ratio(), before["potion"] + 0.03), "os brincos aumentam a cura da poção em 3 pontos")
	var pieces := world.player.get_node("Model").find_children("Armor*", "MeshInstance3D", true, false).size()
	_check(ArmorVisual.PLACES.size() == combat._armor._worn.size() and pieces == combat._armor.nodes().size() and pieces > 12, "as cinco peças aparecem no corpo (%d partes)" % pieces)
	Inventory.unequip("helmet")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not combat._armor.is_shown("helmet") and combat._armor.is_shown("armor"), "tirar o elmo só tira o elmo")

	# Dois anéis.
	var rings: Array[Dictionary] = []
	for id: String in ["acc_copper_ring", "acc_ember_ring", "acc_rune_ring"]:
		rings.append(Inventory.make_item(GameDatabase.get_item_by_id(id), "normal"))
		Inventory.items.append(rings[-1])
	Inventory.equip(rings[0], 30)
	Inventory.equip(rings[1], 30)
	_check(is_same(Inventory.equipped["ring"], rings[0]) and is_same(Inventory.equipped["ring2"], rings[1]), "o segundo anel vai para o espaço vazio")
	var panel := world.inventory_panel
	panel.open()
	panel.drop_on_hero(rings[2], "ring2")
	_check(is_same(Inventory.equipped["ring2"], rings[2]) and is_same(Inventory.equipped["ring"], rings[0]), "soltar no segundo espaço troca só ele")
	panel.select(rings[2])
	panel.act_on_selected()
	_check(not Inventory.equipped.has("ring2") and Inventory.equipped.has("ring"), "tirar o segundo anel não mexe no primeiro")
	await get_tree().process_frame
	_check(get_viewport().get_visible_rect().encloses(panel._frame.get_global_rect()), "o inventário cabe na tela %s" % panel._frame.size)
	panel.close()
	panel.open(false, true)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(get_viewport().get_visible_rect().encloses(panel._frame.get_global_rect()), "com o baú também cabe %s" % panel._frame.size)
	panel.close()
	get_tree().paused = false
	world.queue_free()
	await get_tree().process_frame


## Partida gravada antes dos lugares novos.
func _test_old_save() -> void:
	PlayerSession.reset("aether_arcanist")
	Inventory.reset()
	var robe := Inventory.make_item(GameDatabase.get_item_by_id("arm_moon_robe"), "excellent")
	robe["level"] = 7
	Inventory.equipped["armor"] = robe
	Inventory.complete_old_armor()
	var pieces: Array = ["helmet", "gloves", "pants", "boots"].map(func(place: String) -> Dictionary: return Inventory.equipped.get(place, {}))
	_check(pieces.all(func(item: Dictionary) -> bool: return not item.is_empty() and item["level"] == 7 and item["rarity"] == "excellent"), "quem tinha a armadura ganha as outras peças com o mesmo refino")
	var total := 0.0
	for place in ArmorVisual.PLACES:
		total += GameDatabase.get_item_by_id(Inventory.equipped[place]["item_id"])["defense"]
	_check(total == 40.0, "a defesa total continua a mesma")
	await get_tree().process_frame


func _check(passed: bool, what: String) -> void:
	print("[%s] %s" % ["OK" if passed else "FALHA", what])
	if not passed:
		_failures += 1
