extends "res://tests/test_caminho.gd"
## Teste dos itens únicos, bônus de conjunto, monstros de elite, frascos de poção, limpeza da mochila e filtro do chão.
##   godot --headless --path godot_project res://tests/test_unicos.tscn

const SCENE := "res://scenes/monsters/monster_base.tscn"

var _rng := RandomNumberGenerator.new()
var _place := Vector3.ZERO


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	OS.add_logger(_errors)
	Engine.physics_ticks_per_second = 60 * SPEED
	Engine.max_physics_steps_per_frame = 8 * SPEED
	Engine.time_scale = SPEED
	GraphicsQuality.settings_path = "user://teste_unicos.cfg"
	SaveGame.path = "user://teste_unicos_%d.save" % OS.get_process_id()
	_rng.seed = 11
	get_window().size = Vector2i(1152, 648)
	await get_tree().process_frame
	get_tree().current_scene = null
	_test_data()
	_test_drops()
	await _enter("blade_vanguard")
	await _test_vanguard()
	await _test_sets()
	await _test_potions()
	await _test_elites()
	await _test_cleaning()
	await _test_filter()
	await _enter("aether_arcanist")
	await _test_arcanist()
	await _enter("sylvan_ranger")
	await _test_ranger()
	await _enter("rune_gunblade")
	await _test_artificer()
	await _test_save()
	DirAccess.remove_absolute(SaveGame.path)
	DirAccess.remove_absolute(GraphicsQuality.settings_path)
	_check(_errors.count == 0, "nenhum erro durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(mini(_failures, 1))


func _enter(class_id: String) -> void:
	print("--- ", GameDatabase.get_class_by_id(class_id)["name"])
	SaveGame.new_game(class_id)
	SaveGame.active = false
	await get_tree().scene_changed
	await _wait_map("valen_bastion")
	# Um lugar plano e vazio, longe da vila.
	_place = _world.ground_point([92, 0, -108])
	for spawner: MonsterSpawner in _world.spawners.values():
		spawner.set_process(false)
		spawner.set_physics_process(false)
		for monster in spawner.alive():
			monster.queue_free()
	var player := _world.player
	player.combat.level = 30
	player.combat._update_stats()
	player.health.maximum = 99999.0
	player.health.current = 99999.0
	_stand(Vector3.ZERO)
	await _frames(30)


func _stand(offset: Vector3) -> void:
	_world.player.global_position = _world.ground_point([_place.x + offset.x, 0, _place.z + offset.z]) + Vector3.UP * 0.1
	_world.player.velocity = Vector3.ZERO


func _dummy(offset: Vector3, power := "", id := "goblin_scavenger", frozen := true) -> Monster:
	var monster: Monster = load(SCENE).instantiate()
	var at := _world.ground_point([_place.x + offset.x, 0, _place.z + offset.z])
	monster.setup(id, at, 30.0)
	if power != "":
		monster.make_elite(power)
	else:
		monster.data = monster.data.duplicate()
		monster.data["hp"] = 999999.0
	monster.position = at + Vector3.UP * 0.05
	_world.add_child(monster)
	monster.set_physics_process(not frozen)
	return monster


func _wear(id: String, level := 30) -> void:
	var item := Inventory.make_item(GameDatabase.get_item_by_id(id), "ancient", [])
	Inventory.items.append(item)
	_check(Inventory.equip(item, level), "veste %s" % item["name"])


func _cast(kind: String, aim: Vector3) -> int:
	var combat := _world.player.combat
	var index := combat.skills.find_custom(func(skill: Dictionary) -> bool: return skill["kind"] == kind)
	combat.fury = 100.0
	combat.busy_left = 0.0
	combat.cooldowns[index] = 0.0
	combat.aim_override = aim
	_check(combat.use_skill(index), "usa %s" % combat.skills[index]["name"])
	return index


func _lost(monster: Monster) -> float:
	return monster.health.maximum - monster.health.current


func _clear(monsters: Array) -> void:
	for monster: Variant in monsters:
		if is_instance_valid(monster):
			monster.queue_free()
	await _frames(5)


# --- Dados -----------------------------------------------------------------------------------


func _test_data() -> void:
	print("--- Dados")
	var uniques := GameDatabase.equipment.filter(func(item: Dictionary) -> bool: return item.has("unique"))
	var by_class := {}
	var effects := {}
	for item: Dictionary in uniques:
		by_class[item["class_id"]] = by_class.get(item["class_id"], 0) + 1
		effects[item["unique"]["effect"]] = true
	_check(uniques.size() == 16 and by_class.values() == [4, 4, 4, 4] and effects.size() == 16, "dezesseis itens únicos, quatro por classe, cada um com o seu efeito")
	_check(GameDatabase.sets.all(func(entry: Dictionary) -> bool: return ItemStats.parse_bonus(entry["two"]).size() == 1 and entry["four"]["power"] > 0.0), "todo conjunto tem bônus de duas e de quatro peças")
	Inventory.reset()
	PlayerSession.class_id = "blade_vanguard"
	var worn: Array[Dictionary] = []
	for id: String in ["unq_whirlwind_gauntlets", "unq_lodestone_greaves", "unq_vengeance_plate"]:
		worn.append(Inventory.make_item(GameDatabase.get_item_by_id(id), "ancient", []))
		Inventory.items.append(worn[-1])
	_check(ItemStats.color(worn[0]) == ItemStats.UNIQUE_COLOR and ItemStats.rarity_label(worn[0]) == "Único", "cor e nome de raridade próprios")
	_check(Inventory.equip(worn[0], 30) and Inventory.equip(worn[1], 30) and not Inventory.equip(worn[2], 30), "só dois únicos em uso")
	_check(ItemStats.equip_problem(worn[2], 30).contains("2 itens únicos"), "e a ficha explica: %s" % ItemStats.equip_problem(worn[2], 30))
	Inventory.unequip("gloves")
	_check(Inventory.equip(worn[2], 30), "tirando um, o outro entra")
	var second := Inventory.make_item(GameDatabase.get_item_by_id("unq_vengeance_plate"), "ancient", [])
	Inventory.items.append(second)
	_check(Inventory.equip(second, 30), "trocar um único por outro no mesmo lugar vale")
	Inventory.reset()


func _test_drops() -> void:
	print("--- Quedas")
	for class_id: String in ["blade_vanguard", "sylvan_ranger"]:
		PlayerSession.class_id = class_id
		var boss := GameDatabase.get_monster_by_id("boss_ignis_cinder_king").duplicate()
		boss["level"] = 24
		var found := {}
		var count := 0
		for i in 4000:
			for drop in LootTable.roll(boss, _rng):
				if drop.get("is_unique", false):
					count += 1
					found[drop["item_id"]] = true
		_check(absf(count / 4000.0 - 0.35) < 0.03 and found.size() == 3, "chefe: único em %.0f%% das vezes, os três da classe" % (count / 40.0))
	for id: String in ["goblin_scavenger", "ember_skeleton", "corrupted_treant"]:
		var monster := GameDatabase.get_monster_by_id(id)
		var weights: Dictionary = GameDatabase.economy["drop_tables"]["normal_monster"]["rarity_weights"]
		var typical := 0
		for i in 4000:
			typical += int(LootTable._roll_equipment(monster, weights, _rng)["slot"] == monster["typical_slot"])
		_check(typical > 4000 * 0.38, "%s: %.0f%% das peças são %s" % [monster["name"], typical / 40.0, ItemStats.SLOT_NAMES[monster["typical_slot"]].to_lower()])
	PlayerSession.reset()


# --- Vanguarda -------------------------------------------------------------------------------


func _test_vanguard() -> void:
	var player := _world.player
	var combat := player.combat
	var near: Array[Monster] = []
	for i in 3:
		near.append(_dummy(Vector3(1.4, 0, 0).rotated(Vector3.UP, i * 2.0)))
	await _frames(5)
	var leap := combat.skills.find_custom(func(skill: Dictionary) -> bool: return skill["kind"] == "gap_closer")
	combat.cooldowns[leap] = 9.0
	var clock := combat.clock
	_cast("aoe_melee", _place + Vector3(2, 0, 0))
	await _frames(80)
	var plain := 9.0 - combat.cooldowns[leap] - (combat.clock - clock)
	_check(absf(plain) < 0.05, "sem as manoplas, o giro não mexe no Salto")
	_wear("unq_whirlwind_gauntlets")
	combat.cooldowns[leap] = 9.0
	clock = combat.clock
	_cast("aoe_melee", _place + Vector3(2, 0, 0))
	await _frames(80)
	var gained := 9.0 - combat.cooldowns[leap] - (combat.clock - clock)
	_check(absf(gained - 0.9) < 0.05, "Manoplas do Redemoinho: três inimigos tiram %.2f s do Salto" % gained)
	await _clear(near)

	_wear("unq_lodestone_greaves")
	var far := [_dummy(Vector3(4.4, 0, -6), "", "goblin_scavenger", false), _dummy(Vector3(-4.2, 0, -5), "", "goblin_scavenger", false)]
	_stand(Vector3.ZERO)
	await _frames(3)
	_cast("gap_closer", _place + Vector3(0, 0, -5.5))
	await _frames(75)
	var gaps := far.map(func(monster: Monster) -> float: return combat.flat_distance(monster.global_position, player.global_position))
	_check(gaps.max() < 2.6, "Grevas do Ímã Abissal: quem estava a mais de 4 m veio para %.1f e %.1f m" % gaps)
	await _clear(far)

	Inventory.unequip("gloves")
	_wear("unq_vengeance_plate")
	_stand(Vector3.ZERO)
	var foe := _dummy(Vector3(1.8, 0, 0))
	await _frames(3)
	_cast("buff", foe.global_position)
	await _frames(20)
	player.health.take_damage(10.0, false, foe)
	await _frames(4)
	var once := _lost(foe)
	player.health.take_damage(10.0, false, foe)
	await _frames(4)
	_check(once > 0.0 and _lost(foe) == once, "Couraça da Vingança: devolve %d e espera um segundo" % once)
	await _frames(60)
	player.health.take_damage(10.0, false, foe)
	await _frames(4)
	_check(_lost(foe) > once, "e devolve de novo depois")
	combat.shield_left = 0.02
	await _clear([foe])
	for place: String in ["armor", "boots"]:
		Inventory.unequip(place)


func _test_sets() -> void:
	print("--- Conjuntos")
	var combat := _world.player.combat
	var base := combat.health.maximum
	combat._update_stats()
	base = combat.compute_stats(HeroProgress.bonus())["health"]
	var power: float = combat.skills[0]["power_ratio"]
	for id: String in ["hlm_valen", "glv_valen"]:
		_wear(id)
	var expected: float = 1.05
	_check(is_equal_approx(ItemStats.worn()["health_ratio"], 0.05), "duas peças da Guarda de Valen dão +5% de vida")
	_check(is_equal_approx(combat.compute_stats(HeroProgress.bonus())["health"], base * expected), "e a vida sobe de verdade")
	_check(is_equal_approx(combat.skills[0]["power_ratio"], power), "com duas, o Corte Giratório ainda é o mesmo")
	for id: String in ["pnt_valen", "bts_valen"]:
		_wear(id)
	_check(is_equal_approx(combat.skills[0]["power_ratio"], power * 1.08), "com quatro, o Corte Giratório causa 8% mais")
	var tooltip := ItemTooltip.create(Inventory.equipped["helmet"], 30)
	var words := " ".join(tooltip.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text))
	_check(words.contains("4 de 5") and words.contains("Corte Giratório causa 8% mais dano"), "a ficha mostra o conjunto")
	tooltip.free()
	for place: String in ["helmet", "gloves", "pants", "boots"]:
		Inventory.unequip(place)


# --- Poção -----------------------------------------------------------------------------------


func _test_potions() -> void:
	print("--- Frascos")
	var player := _world.player
	Inventory.potions = 2
	Inventory.kills_for_potion = 0
	player.health.current = 100.0
	_check(player.combat.drink_potion() and not player.combat.drink_potion() and Inventory.potions == 1, "beber tem uma espera")
	await _frames(int(PlayerCombat.POTION_WAIT * 60) + 60)
	player.health.current = 100.0
	_check(player.combat.drink_potion() and Inventory.potions == 0, "e depois dela dá para beber de novo")
	for i in Inventory.KILLS_PER_POTION - 1:
		Inventory.count_kill_for_potion()
	_check(Inventory.potions == 0 and Inventory.count_kill_for_potion() and Inventory.potions == 1, "um frasco volta a cada %d monstros" % Inventory.KILLS_PER_POTION)
	await _frames(30)
	_check(Inventory.potions == 1, "longe da vila, nada se enche sozinho")
	player.global_position = _world.spawn_point + Vector3.UP * 0.1
	await _frames(40)
	_check(Inventory.potions == Inventory.BELT, "na vila, o cinto se enche")
	Inventory.potions = 1
	_world._on_talk_requested(_world.npcs["npc_alchemist_mirelle"])
	_world.dialogue_panel.choose("Comprar poções")
	_check(Inventory.potions == Inventory.BELT and _world.dialogue_panel._text_label.text.contains("por nossa conta"), "a Mirelle enche o cinto de graça")
	Inventory.gold = 40 * 20
	_world.dialogue_panel.choose(DialoguePanel.BUY_MANY_TEXT)
	_check(Inventory.potions == Inventory.BELT + 5 and Inventory.gold == 40 * 15, "e vende mais, além do cinto")
	_world.dialogue_panel.close()
	_check(not Inventory.refill_potions() and not Inventory.count_kill_for_potion() and Inventory.potions == 9, "encher o cinto não mexe nas compradas")
	Inventory.potions = Inventory.BELT
	var flask := LootDrop.scatter(_world, _world.terrain, player.global_position, [{"kind": "potion", "name": "Poção de vida", "color": LootTable.POTION_COLOR}] as Array[Dictionary])
	await _frames(70)
	_check(Inventory.potions == Inventory.BELT + 1 and (not is_instance_valid(flask[0]) or flask[0]._taken), "com o cinto cheio, a poção do chão ainda é recolhida")
	Inventory.potions = Inventory.MAX_POTIONS
	_check(not Inventory.buy_potion(0) and not Inventory.refill_potions(), "não passa do limite")
	Inventory.gold = 0
	Inventory.potions = Inventory.MAX_POTIONS + 7
	Inventory.trade_old_potions()
	_check(Inventory.potions == Inventory.MAX_POTIONS and Inventory.gold == 7 * Inventory.OLD_POTION_VALUE, "poções de partidas antigas viram ouro")
	_stand(Vector3.ZERO)
	player.health.current = player.health.maximum
	await _frames(5)


# --- Elites ----------------------------------------------------------------------------------


func _test_elites() -> void:
	print("--- Elites")
	var player := _world.player
	var plain := GameDatabase.get_monster_by_id("goblin_scavenger")
	for power: String in ElitePower.POWERS:
		var monster := _dummy(Vector3(3, 0, -3), power)
		await _frames(3)
		_check(monster.health.maximum == plain["hp"] * 2.0 and monster.data["tier"] == "elite" and monster._name_label.visible and monster._name_label.text.contains(ElitePower.POWERS[power][0]), "%s: o dobro da vida e nome à vista" % monster.display_name())
		_check(monster.get_node_or_null("ElitePower") != null and monster._visual.scale.x > 1.2, "  maior e com aro no chão")
		await _clear([monster])
	_check(plain["tier"] == "normal" and not plain.has("elite"), "os dados da espécie não mudam")

	var swift := _dummy(Vector3(0, 0, -9), "swift")
	var common := _dummy(Vector3(3, 0, -9))
	_check(swift._behavior["chase_speed"] > common._behavior["chase_speed"] * 1.4, "o Veloz corre mais")
	await _clear([swift])
	var armored := _dummy(Vector3(0, 0, -9), "armored")
	await _frames(2)
	_check(armored.health.defense > common.health.defense + 30.0, "o Blindado aguenta mais")
	await _clear([armored, common])

	var bomb := _dummy(Vector3(1.5, 0, 0), "explosive")
	await _frames(3)
	player.health.current = player.health.maximum
	bomb.health.take_damage(99999.0)
	await _frames(20)
	_check(player.health.current == player.health.maximum, "a explosão avisa antes")
	await _frames(70)
	_check(player.health.current < player.health.maximum, "e fere quem ficou perto")
	bomb = _dummy(Vector3(6, 0, 0), "explosive")
	await _frames(3)
	player.health.current = player.health.maximum
	bomb.health.take_damage(99999.0)
	await _frames(100)
	_check(player.health.current == player.health.maximum, "longe não fere")

	var fiery := _dummy(Vector3(0, 0, -8), "fiery", "goblin_scavenger", false)
	await _frames(110)
	var power_node: ElitePower = fiery.get_node("ElitePower")
	_check(power_node._fires.size() >= 2, "o Ardente deixa fogo por onde corre (%d)" % power_node._fires.size())
	fiery.set_physics_process(false)
	player.health.current = player.health.maximum
	var lit := power_node._fires.filter(func(fire: Variant) -> bool: return is_instance_valid(fire))
	player.global_position = (lit[-1] as Node3D).global_position + Vector3.UP * 0.1
	await _frames(10)
	_check(player.health.current < player.health.maximum, "e pisar nele queima")
	await _clear([fiery])
	_stand(Vector3.ZERO)

	MonsterSpawner.elite_chance = 1.0
	var spawner: MonsterSpawner = _world.spawners.values().filter(func(entry: MonsterSpawner) -> bool: return entry.monster_id == "goblin_scavenger")[0]
	var born := spawner.spawn()
	MonsterSpawner.elite_chance = 0.0
	_check(born != null and born.elite != "", "o ponto de nascimento sorteia elites")
	await _clear([born])


# --- Limpeza da mochila ----------------------------------------------------------------------


func _test_cleaning() -> void:
	print("--- Limpeza")
	Inventory.items.clear()
	Inventory.materials.clear()
	Inventory.gold = 0
	var add := func(id: String, rarity: String, level := 0) -> Dictionary:
		var item := Inventory.make_item(GameDatabase.get_item_by_id(id), rarity, [])
		item["level"] = level
		Inventory.items.append(item)
		return item
	for i in 3:
		add.call("hlm_traveler", "normal")
	var magic: Dictionary = add.call("glv_valen", "magic")
	var refined: Dictionary = add.call("bts_valen", "normal", 3)
	var locked: Dictionary = add.call("pnt_valen", "normal")
	var unique: Dictionary = add.call("unq_vengeance_plate", "ancient")
	Inventory.toggle_lock(locked)
	var panel := _world.inventory_panel
	panel.open()
	panel.toggle_cleaning()
	_check(panel._picked.is_empty() and panel._clean_break.disabled, "a seleção começa vazia")
	panel.pick_leftovers()
	for i in 3:
		await get_tree().process_frame
	_check(Inventory.leftovers(0).size() == 3 and panel._clean_bar.visible and not panel._footer.visible, "sobras comuns: três")
	_check(panel._bag_grid.get_children().filter(func(slot: ItemSlot) -> bool: return slot.marked).size() == 3, "os três quadros ficam marcados")
	_check(get_viewport().get_visible_rect().encloses(panel._frame.get_global_rect()), "e tudo cabe na tela %s" % panel._frame.get_global_rect())
	panel.clean(true)
	_check(Inventory.items.size() == 7 and panel._clean_break.text == "Confirmar?", "o primeiro aperto só pergunta")
	panel.clean(true)
	_check(Inventory.items.size() == 4 and Inventory.material_count("mat_aether_dust") == 3, "o segundo desmonta: +3 de pó")
	panel._clean_rarity.pressed.emit()
	panel._clean_rarity.pressed.emit()
	_check(panel._picked.size() == 1 and is_same(panel._picked[0], magic), "até Mágico, sobra a luva")
	panel.close()
	panel.open(true)
	_check(panel._cleaning, "na loja, a mochila já abre para marcar vários")
	panel.pick(magic)
	panel.pick(locked)
	_check(panel._picked.size() == 1, "o protegido não é marcado")
	panel.pick(refined)
	panel.pick(refined)
	_check(panel._picked.size() == 1, "o segundo clique desmarca")
	var price := ItemStats.sell_price(magic)
	panel.clean(false)
	panel.clean(false)
	_check(Inventory.gold == price and Inventory.items.size() == 3, "com a Lyra, vende: +%d" % price)
	_check([refined, locked, unique].all(func(item: Dictionary) -> bool: return Inventory._find(item) >= 0), "refinado, protegido e único ficam")
	_check(Inventory.dismantle(locked) == 0 and Inventory.clear_out([locked], false) == 0, "o protegido não sai nem sozinho")
	panel.toggle_cleaning()
	panel.close()
	panel.open()
	panel.select(unique)
	panel.dismantle_selected()
	_check(Inventory._find(unique) >= 0, "desmontar um único pede confirmação")
	panel.dismantle_selected()
	_check(Inventory._find(unique) < 0 and Inventory.material_count("mat_aether_dust") == 3 + 14, "e rende 14 de pó")
	panel.close()
	get_tree().paused = false


func _test_filter() -> void:
	print("--- Filtro")
	Inventory.add_pet(GameDatabase.get_item_by_id("pet_luma_fox"))
	await _frames(5)
	_world.luma.set_physics_process(false)
	_world.luma.global_position = _place + Vector3(30, 0, 0)
	var helmet := GameDatabase.get_item_by_id("hlm_valen")
	var drops: Array[Dictionary] = [LootTable.equipment_drop(helmet, "normal"), LootTable.equipment_drop(helmet, "rare"),
			LootTable.equipment_drop(GameDatabase.get_item_by_id("unq_vengeance_plate"), "ancient"), {"kind": "gold", "amount": 5, "name": "5 de ouro", "color": LootTable.GOLD_COLOR},
			{"kind": "potion", "name": "Poção de vida", "color": LootTable.POTION_COLOR}]
	Inventory.potions = Inventory.MAX_POTIONS
	var fallen := LootDrop.scatter(_world, _world.terrain, _place + Vector3(12, 0, 0), drops)
	await _frames(70)
	GraphicsQuality.set_option("loot_filter", 2)
	_check(fallen.map(func(drop: LootDrop) -> bool: return drop.visible) == [false, true, true, true, true], "até Raro, só o comum some do chão")
	_check(not fallen[0].can_be_collected() and fallen[1].can_be_collected() and not fallen[4].can_be_collected(), "o escondido e a poção com os frascos cheios não são apanhados")
	GraphicsQuality.set_option("loot_filter", 0)
	_check(fallen[0].visible, "ao tirar o filtro ele reaparece")
	GraphicsQuality.set_option("luma_filter", 3)
	_check(fallen.map(func(drop: LootDrop) -> bool: return drop.passes("luma_filter")) == [false, false, true, true, true], "a Luma tem o próprio filtro")
	GraphicsQuality.set_option("luma_filter", 0)
	for drop in fallen:
		drop.queue_free()
	_world.luma.set_physics_process(true)


# --- Outras classes --------------------------------------------------------------------------


func _test_arcanist() -> void:
	var player := _world.player
	var combat := player.combat
	var foe := _dummy(Vector3(3, 0, 0))
	await _frames(3)
	_cast("aoe_ranged", foe.global_position)
	await _frames(60)
	var two := _lost(foe)
	await _frames(40)
	_check(two > 0.0 and _lost(foe) == two, "sem a coroa, duas ondas")
	_wear("unq_echoing_crown")
	foe.health.current = foe.health.maximum
	_cast("aoe_ranged", foe.global_position)
	await _frames(60)
	two = _lost(foe)
	await _frames(40)
	_check(_lost(foe) > two, "Coroa do Eco Estelar: a terceira onda também fere")
	await _clear([foe])

	_wear("unq_homeward_boots")
	var start := player.global_position
	var index := _cast("mobility", start + Vector3(0, 0, -7))
	await _frames(20)
	_check(player.global_position.distance_to(start) > 3.0 and combat.can_return(index) and combat.cooldowns[index] > 0.0, "o Passo guarda o ponto de partida")
	combat.busy_left = 0.0
	combat.fury = 0.0
	_check(combat.use_skill(index), "usa de novo sem recurso e em recarga")
	await _frames(10)
	_check(player.global_position.distance_to(start) < 0.8 and not combat.can_return(index), "e volta, uma vez só")
	combat.busy_left = 0.0
	_check(not combat.use_skill(index), "a terceira vez espera a recarga")
	_cast("mobility", start + Vector3(0, 0, -7))
	await _frames(200)
	_check(not combat.can_return(index), "depois de 3 s a volta se perde")

	Inventory.unequip("helmet")
	_wear("unq_lonely_comet")
	_stand(Vector3.ZERO)
	foe = _dummy(Vector3(0, 0, -6), "", "goblin_scavenger", false)
	var edge := _dummy(Vector3(3.3, 0, -6))
	await _frames(2)
	foe.stun(20.0)
	_cast("aoe_ground", foe.global_position)
	await _frames(110)
	_check(_lost(foe) > 0.0 and _lost(edge) == 0.0, "Cajado do Cometa Solitário: um meteoro só, em área menor")
	_check(foe.state == Monster.State.STUNNED, "e atordoa")
	await _clear([foe, edge])


func _test_ranger() -> void:
	var combat := _world.player.combat
	var foe := _dummy(Vector3(0, 0, -5))
	await _frames(3)
	_cast("cone_ranged", foe.global_position)
	await _frames(160)
	var once := _lost(foe)
	_wear("unq_boomerang_bracers")
	foe.health.current = foe.health.maximum
	var most := 0.0
	_cast("cone_ranged", foe.global_position)
	await _frames(55)
	var going := _lost(foe)
	await _frames(200)
	most = _lost(foe)
	_check(once > 0.0 and most > going, "Braçadeiras: as flechas ferem de novo na volta (%d, %d)" % [going, most])
	_check(_world.find_children("*", "PlayerBolt", true, false).is_empty(), "e somem ao chegar")
	await _clear([foe])

	_wear("unq_hungry_roots")
	var rooted := _dummy(Vector3(0, 0, -6), "", "goblin_scavenger", false)
	var neighbor := _dummy(Vector3(4.2, 0, -6), "", "goblin_scavenger", false)
	await _frames(2)
	_cast("cc_aoe", rooted.global_position + Vector3(-1.2, 0, 0))
	await _frames(45)
	_check(rooted.state == Monster.State.STUNNED and neighbor.state != Monster.State.STUNNED, "as raízes prendem só quem está dentro")
	rooted.health.take_damage(9999999.0)
	await _frames(3)
	_check(neighbor.state == Monster.State.STUNNED, "Calças das Raízes Famintas: a morte prende o vizinho")
	await _clear([rooted, neighbor])

	Inventory.unequip("gloves")
	_wear("unq_endless_song")
	_cast("buff_heal", _place)
	_check(combat.free_shots == 3, "Amuleto do Canto sem Fim: três tiros de graça")
	for i in 4:
		var index := _cast("cone_ranged", _place + Vector3(0, 0, -5))
		var spent := 100.0 - combat.fury
		_check(is_zero_approx(spent) if i < 3 else is_equal_approx(spent, combat.skills[index]["cost"]), "  tiro %d gasta %d" % [i + 1, spent])
		await _frames(30)


func _test_artificer() -> void:
	var player := _world.player
	var combat := player.combat
	_cast("summon", _place + Vector3(0, 0, -4))
	await _frames(10)
	var single: SteamTurret = get_tree().get_nodes_in_group("player_turrets")[0]
	var strength := single._power
	_wear("unq_twin_goggles")
	_cast("summon", _place + Vector3(0, 0, -4))
	await _frames(10)
	var twins := get_tree().get_nodes_in_group("player_turrets")
	_check(twins.size() == 2 and is_equal_approx(twins[0]._power, strength * 0.6), "Óculos dos Gêmeos: duas torretas com 60% do dano")
	_check(twins[0].global_position.distance_to(twins[1].global_position) > 1.0, "uma de cada lado")

	_wear("unq_rewinding_boots")
	player.global_position = twins[0].global_position + Vector3(0, 0.1, 2.0)
	player.velocity = Vector3.ZERO
	await _frames(5)
	var left: float = twins[0]._left
	var clock := combat.clock
	_cast("aoe_dash", twins[0].global_position + Vector3(0, 0, -5))
	await _frames(45)
	var gained: float = twins[0]._left - left + combat.clock - clock
	_check(absf(gained - 4.0) < 0.1, "Botas da Corda Infinita: +%.1f s para a torreta atravessada" % gained)

	Inventory.unequip("helmet")
	_wear("unq_split_prism")
	_stand(Vector3(0, 0, 4))
	_cast("summon", _place)
	await _frames(20)
	var turret: SteamTurret = get_tree().get_nodes_in_group("player_turrets")[0]
	turret._power = 0.0
	turret.set_physics_process(false)
	var way := (turret.global_position - player.global_position) * Vector3(1, 0, 1)
	_cast("mid_range", turret.global_position + way)
	var most := 0
	for i in 60:
		await _frames(1)
		most = maxi(most, _world.find_children("*", "PlayerBolt", true, false).size())
	print("  disparos no ar: %d" % most)
	_check(most >= 3, "Lâmina do Prisma Partido: o tiro se divide ao passar pela torreta")


func _test_save() -> void:
	print("--- Partida")
	Inventory.potions = 2
	Inventory.kills_for_potion = 4
	var item := Inventory.make_item(GameDatabase.get_item_by_id("unq_twin_goggles"), "ancient")
	Inventory.items.append(item)
	Inventory.toggle_lock(item)
	SaveGame.active = true
	_check(SaveGame.save(), "salva")
	Inventory.reset()
	_check(SaveGame.continue_game(), "e continua")
	_check(Inventory.potions == 2 and Inventory.kills_for_potion == 4, "os frascos voltam como estavam")
	_check(Inventory.items.any(func(other: Dictionary) -> bool: return other["item_id"] == "unq_twin_goggles" and other.get("locked", false)), "e a proteção do item também")
	await get_tree().scene_changed
	await _wait_map("valen_bastion")
	SaveGame.active = false
