extends "res://tests/test_unicos.gd"
## Teste da quarta skill, das passivas das classes e dos vários títulos em uso.
##   godot --headless --path godot_project res://tests/test_passivas.tscn -- titulos


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	OS.add_logger(_errors)
	Engine.physics_ticks_per_second = 60 * SPEED
	Engine.max_physics_steps_per_frame = 8 * SPEED
	Engine.time_scale = SPEED
	get_window().size = Vector2i(1152, 648)
	seed(3)
	await get_tree().process_frame
	get_tree().current_scene = null
	var parts := OS.get_cmdline_user_args()
	for part in parts if not parts.is_empty() else PackedStringArray(["barra", "titulos", "vanguarda", "arcanista", "guardia", "artifice"]):
		await call("_test_" + part)
	_check(_errors.count == 0, "nenhum erro durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(mini(_failures, 1))


func _test_barra() -> void:
	await _begin("sylvan_ranger", 24)
	PlayerSession.hotbar.assign(["sk_sylvara_hymn", "sk_triple_shot", "sk_vine_snare", "potion", "", ""])
	PlayerSession.check_hotbar(_world.player.combat.skills)
	_check(PlayerSession.hotbar == (["sk_sylvara_hymn", "sk_triple_shot", "sk_vine_snare", "sk_arrow_rain", "potion", "", ""] as Array[String]), "a barra de uma partida antiga ganha a skill nova na tecla 4 e guarda o resto")
	PlayerSession.hotbar_changed.emit()
	var bar := _world.hud.action_bar
	_check(bar.slots.size() == 8 and bar.slots.all(func(slot: HotbarSlot) -> bool: return slot.action != "attack"), "o clique saiu da barra")
	for entry: Dictionary in GameDatabase.classes:
		PlayerSession.class_id = entry["id"]
		var kind: String = ClassPassive.of_class(entry["id"])["kind"]
		_check(ResourceLoader.exists(ItemIcon.SILHOUETTES % kind), "ícone da passiva de %s" % entry["name"])
	PlayerSession.class_id = "sylvan_ranger"
	for size: Vector2i in [Vector2i(1152, 648), Vector2i(949, 1149)]:
		get_window().size = size
		await _frames(3)
		_world.skill_panel.open()
		await _frames(5)
		var area := _world.skill_panel._frame.get_global_rect()
		_check(get_viewport().get_visible_rect().encloses(area), "o livro de habilidades cabe em %s (%s)" % [size, area])
		_world.skill_panel.close()
		var choice := ClassPanel.new()
		_world.hud.add_child(choice)
		for entry: Dictionary in GameDatabase.classes:
			choice.select(entry["id"])
			await _frames(4)
			_check(choice.get_combined_minimum_size().y <= size.y, "a escolha de classe cabe em %s: %s" % [size, choice.get_combined_minimum_size()])
		choice.queue_free()
	get_window().size = Vector2i(1152, 648)
	_check(_world.player.combat.passive.value() == 0.0 and "Abre no nível 25" in PassiveBadge.describe(_world.player.combat.passive.data, 24), "no 24, a passiva ainda está fechada")
	_world.player.combat.gain_experience(_world.player.combat.needed_experience())
	_check(_world.player.combat.level == 25 and is_equal_approx(_world.player.combat.passive.value(), 0.02), "no 25, abre sozinha")
	_check(ClassPassive.grade_at(_world.player.combat.passive.data, 49) == 1 and ClassPassive.grade_at(_world.player.combat.passive.data, 50) == 2 and ClassPassive.grade_at(_world.player.combat.passive.data, 100) == 4, "cresce no 50, e no 75 e 100 quando eles existirem")


func _test_titulos() -> void:
	await _begin("blade_vanguard", 45)
	_check([9, 10, 29, 30, 50].map(func(level: int) -> int: return HeroProgress.title_slots(level)) == [0, 1, 2, 3, 5], "um espaço a cada 10 níveis, cinco no 50")
	_check(HeroProgress.title_slots(100) == 10 and HeroProgress.rank_cap(59) == 10 and HeroProgress.rank_cap(60) == 11 and HeroProgress.rank_cap(100) == 14, "dez títulos no nível 100; as skills passam do 10 a partir do 60")
	HeroProgress.from_data({"titles": ["ttl_cinder", "ttl_guard", "ttl_orchard", "ttl_thaw", "ttl_webs", "ttl_anvil"], "active_title": "ttl_cinder"})
	_check(HeroProgress.worn_titles == (["ttl_cinder"] as Array[String]), "o título de uma partida antiga continua em uso")
	for id: String in ["ttl_guard", "ttl_orchard", "ttl_thaw"]:
		_check(HeroProgress.toggle_title(id, 45), "põe %s" % id)
	_check(not HeroProgress.toggle_title("ttl_webs", 45) and HeroProgress.toggle_title("ttl_thaw", 45) and HeroProgress.toggle_title("ttl_webs", 45), "no 45 cabem quatro; tirar um abre lugar")
	_check(is_equal_approx(HeroProgress.bonus()["damage"], 0.04) and HeroProgress.bonus()["gold"] > 0.0, "os efeitos se somam")
	_check(HeroProgress.title_name() == "Fim do Rei Cinza", "o primeiro aparece sobre o herói")
	var copy: Dictionary = HeroProgress.to_data().duplicate(true)
	HeroProgress.from_data(copy)
	_check(HeroProgress.worn_titles.size() == 4, "e todos voltam do arquivo salvo")
	var panel := _world.hero_panel
	panel.open()
	for page: String in ["titles", "oath"]:
		panel.show_page(page)
		await _frames(5)
		var area := panel._frame.get_global_rect()
		_check(get_viewport().get_visible_rect().encloses(area), "a página %s cabe na tela (%s)" % [page, area])
	var texts := panel.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
	_check(not texts.has("Contrato de caça") and texts.any(func(text: String) -> bool: return text.begins_with("Títulos em uso: 4 de 4")), "o Juramento mostra os títulos no lugar do contrato")
	panel.close()


## Mapa novo, com um boneco de treino à frente do herói.
func _begin(class_id: String, level: int) -> void:
	PlayerSession.reset(class_id)
	Inventory.reset()
	HeroProgress.reset()
	PlayerSession.level = level
	get_tree().change_scene_to_file(PlayerSession.MAPS["valen_bastion"])
	await _wait_map("valen_bastion")
	for monster: Monster in get_tree().get_nodes_in_group("monsters"):
		monster.remove_from_group("monsters")
	var player := _world.player
	player.global_position = _world.ground_point([60, 0, -70]) + Vector3.UP * 0.2
	player.model.rotation.y = 0.0
	await _frames(20)


func _post(offset: Vector2) -> Monster:
	var monster: Monster = MonsterSpawner.MONSTER_SCENE.instantiate()
	var here := _world.player.global_position
	monster.setup("goblin_scavenger", here, 30.0)
	monster.position = _world.ground_point([here.x + offset.x, 0.0, here.z + offset.y])
	_world.add_child(monster)
	monster.set_physics_process(false)
	monster.health.maximum = 9999999.0
	monster.health.current = 9999999.0
	return monster


func _lost(monster: Monster) -> float:
	return monster.health.maximum - monster.health.current


## Usa a quarta skill e espera ela acabar.
func _fourth(aim: Vector3, milestone := false, frames := 230) -> void:
	var combat := _world.player.combat
	combat.critical_chance = -1.0
	if milestone:
		HeroProgress.ranks[combat.skills[3]["id"]] = 5
		combat._update_stats()
		combat.critical_chance = -1.0
	combat.fury = 100.0
	combat.busy_left = 0.0
	combat.cooldowns.fill(0.0)
	combat.aim_override = aim
	_check(combat.use_skill(3), "usa %s%s" % [combat.skills[3]["name"], " com o marco" if milestone else ""])
	await _frames(frames)


## Livro com todos os textos na menor janela, na classe desta parte.
func _check_book() -> void:
	_world.skill_panel.open()
	await _frames(5)
	var area := _world.skill_panel._frame.get_global_rect()
	_check(get_viewport().get_visible_rect().encloses(area), "o livro de habilidades cabe na tela (%s)" % area)
	_world.skill_panel.close()


func _test_vanguarda() -> void:
	await _begin("blade_vanguard", 25)
	await _check_book()
	var player := _world.player
	var line: Array[Monster] = [_post(Vector2(0, -2.5)), _post(Vector2(0, -8.0)), _post(Vector2(5.0, -5.0))]
	await _fourth(line[1].global_position)
	_check(_lost(line[0]) > 0.0 and _lost(line[1]) > 0.0 and _lost(line[2]) == 0.0, "a fenda fere quem está na linha e poupa ao lado")
	_check(line[0].state == Monster.State.STUNNED, "e atordoa")
	var once := _lost(line[0])
	await _fourth(line[1].global_position, true)
	_check(_lost(line[0]) - once > once * 1.2, "com o marco, estoura outra vez")
	player.health.current = player.health.maximum
	var passive := player.combat.passive
	_check(passive.bonus_against(line[0]) == 0.0, "Fúria Temperada: com a vida cheia, nada muda")
	player.health.current = player.health.maximum * 0.25
	_check(is_equal_approx(passive.bonus_against(line[0]), 0.09) and passive.count_text() == "+9%", "com um quarto da vida, +9% de dano")


func _test_arcanista() -> void:
	await _begin("aether_arcanist", 50)
	await _check_book()
	var combat := _world.player.combat
	var group: Array[Monster] = []
	for i in 9:
		group.append(_post(Vector2(sin(i * 0.7) * 3.0, -4.0 - i * 1.2)))
	await _fourth(group[0].global_position)
	_check(group.filter(func(monster: Monster) -> bool: return _lost(monster) > 0.0).size() == 5, "o raio salta entre cinco")
	_check(_lost(group[0]) > group.map(_lost).filter(func(lost: float) -> bool: return lost > 0.0).min(), "e enfraquece no caminho")
	for monster in group:
		monster.health.current = monster.health.maximum
	await _fourth(group[0].global_position, true)
	_check(group.filter(func(monster: Monster) -> bool: return _lost(monster) > 0.0).size() == 8, "com o marco, entre oito")
	combat.passive.charges = 0
	combat.critical_chance = -1.0
	var usual := _lost(group[0])
	for i in 3:
		_check(not combat.passive.has_echo() and combat.skill_cost(3) > 0.0, "skill %d ainda custa" % (i + 1))
		combat.busy_left = 0.0
		combat.cooldowns.fill(0.0)
		combat.fury = 100.0
		combat.use_skill(3)
		await _frames(60)
	_check(combat.passive.has_echo() and combat.skill_cost(3) == 0.0, "Eco Etéreo: depois de três, a próxima sai de graça")
	combat.busy_left = 0.0
	combat.cooldowns.fill(0.0)
	combat.fury = 0.0
	group[0].health.current = group[0].health.maximum
	_check(combat.use_skill(3) and not combat.passive.has_echo(), "mesmo sem mana, e gasta o eco")
	await _frames(60)
	_check(_lost(group[0]) > usual * 1.15, "e fere mais (%d contra %d)" % [_lost(group[0]), usual])


func _test_guardia() -> void:
	await _begin("sylvan_ranger", 25)
	var combat := _world.player.combat
	var near := _post(Vector2(0, -7.0))
	var far := _post(Vector2(6.0, -7.0))
	await _fourth(near.global_position)
	_check(_lost(near) > 0.0 and _lost(far) == 0.0, "a chuva fere só dentro do círculo")
	_check(combat.passive.marks_on(near) == 5 and is_equal_approx(combat.passive.bonus_against(near), 0.10) and combat.passive.bonus_against(far) == 0.0, "Olho da Caçada: cinco marcas, +10% só naquele alvo")
	await _frames(320)
	_check(combat.passive.marks_on(near) == 0, "as marcas somem com o tempo")
	await _fourth(near.global_position, true)
	near.queue_free()
	await _frames(5)
	combat.strike([far], 1.0)
	_check(combat.passive.count_text() == "1", "um alvo que sumiu não atrapalha a contagem")


func _test_artifice() -> void:
	await _begin("rune_gunblade", 25)
	await _check_book()
	var combat := _world.player.combat
	var spot := _world.player.global_position + Vector3(0, 0, -7.0)
	var aside: Monster = _post(Vector2(3.5, -7.0))
	aside.set_physics_process(true)
	await _fourth(spot, false, 66)
	_check(_lost(aside) > 0.0 and combat.flat_distance(aside.global_position, spot) < 2.5, "a bomba puxa para perto e estoura (%.1f m)" % combat.flat_distance(aside.global_position, spot))
	aside.queue_free()
	var target := _post(Vector2(0, -1.8))
	await _fourth(spot, true)
	combat.aim_override = target.global_position
	target.health.current = target.health.maximum
	_check(combat.passive.charges == 3, "Sobrepressão: a skill carrega três golpes")
	# O dano de cada golpe varia um pouco: a conta é pela soma de três, sempre o primeiro do combo.
	combat.critical_chance = -1.0
	var sums: Array[float] = [0.0, 0.0]
	for round in 2:
		for i in 3:
			target.health.current = target.health.maximum
			combat._combo_until = 0.0
			combat.busy_left = 0.0
			combat.attack()
			await _frames(60)
			sums[round] += _lost(target)
			if round == 0 and i == 0:
				_check(combat.passive.charges == 2 and sums[0] > 0.0, "cada golpe gasta uma carga")
		_check(combat.passive.charges == 0, "as cargas acabaram")
	_check(sums[0] > sums[1] * 1.05, "e fere mais (%d contra %d)" % sums)
