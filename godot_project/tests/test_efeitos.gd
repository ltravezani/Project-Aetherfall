extends "res://tests/test_caminho.gd"
## Teste automático dos efeitos das skills: cada uma deixa a sua marca, respeita os limites e não sobra nada depois.
##   godot --headless --path godot_project res://tests/test_efeitos.tscn


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	OS.add_logger(_errors)
	Engine.physics_ticks_per_second = 60 * SPEED
	Engine.max_physics_steps_per_frame = 8 * SPEED
	Engine.time_scale = SPEED
	SaveGame.path = "user://teste_efeitos_%d.save" % OS.get_process_id()
	await get_tree().process_frame
	get_tree().current_scene = null
	for entry: Dictionary in GameDatabase.classes:
		await _test_class(entry)
	await _test_effekseer()
	DirAccess.remove_absolute(SaveGame.path)
	_check(_errors.count == 0, "nenhum erro durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(mini(_failures, 1))


func _test_class(entry: Dictionary) -> void:
	print("--- ", entry["name"])
	SaveGame.new_game(entry["id"])
	SaveGame.active = false
	await get_tree().scene_changed
	await _wait_map("valen_bastion")
	var player := _world.player
	var combat := player.combat
	player.health.maximum = 99999.0
	player.health.current = 99999.0
	var target: Monster = _world._nearest_monster("goblin_scavenger")
	target.health.maximum = 999999.0
	target.health.current = 999999.0
	target.set_physics_process(false)
	_check(combat.edge_color().a == 0.0, "sem refino, o efeito usa só a cor da classe")
	combat._weapon.show_item({"item_id": Inventory.equipped["weapon"]["item_id"], "level": 13})
	_check(combat.edge_color().a > 0.0 and combat.effect_color() == combat.style["color"], "com +13, a aura tinge só a borda")
	for skill: Dictionary in combat.skills:
		HeroProgress.ranks[skill["id"]] = 5
	combat._update_stats()
	for index in 4:
		var skill := combat.skills[index]
		player.global_position = target.global_position + Vector3(0, 0.2, 4.0 if skill["kind"] != "aoe_melee" else 2.0)
		player.velocity = Vector3.ZERO
		await _frames(20)
		combat.aim_override = target.global_position
		combat.fury = 100.0
		combat.busy_left = 0.0
		combat.cooldowns[index] = 0.0
		var most := {"marks": 0, "ribbons": 0, "bolts": 0, "bursts": 0}
		_check(combat.use_skill(index), skill["name"])
		if skill["kind"] == "buff":
			await _frames(40)
			_check(combat._aegis.visible and combat._aegis._plates.all(func(plate: Node3D) -> bool: return plate.position.length() < AegisVisual.REACH + 0.1), "  as placas se fecham em volta")
			player.health.take_damage(10.0, false, target)
			_check(combat._aegis._hit_age == 0.0, "  o golpe recebido solta a onda")
			combat.shield_left = 0.02
		if skill["kind"] == "cc_aoe":
			await _frames(195)
			_check(target._state_left > 0.0 and _world.find_children("Roots*", "Node3D", true, false).size() == 1, "  com o marco, as raízes ficam os 3,5 s da prisão")
		for i in 100:
			await _frames(2)
			_count(most)
		match skill["kind"]:
			"aoe_melee", "buff", "mid_range":
				_check(most["bursts"] > 0, "  solta partículas %s" % most)
			"mobility", "gap_closer", "aoe_ranged", "aoe_ground":
				_check(most["marks"] > 0 and most["ribbons"] > 0, "  deixa marca e rastro %s" % most)
			"arrow_rain":
				_check(most["ribbons"] >= 5 and most["bursts"] > 0, "  as flechas caem com a sua fita %s" % most)
			"line_quake", "pressure_bomb":
				_check(most["marks"] > 0 and most["bursts"] > 0, "  deixa marca e partículas %s" % most)
			"chain":
				_check(most["bolts"] > 0, "  o raio aparece %s" % most)
			"aoe_dash":
				_check(most["marks"] > 0 and most["bolts"] > 0, "  deixa raio e chão queimado %s" % most)
			"cone_ranged":
				_check(most["ribbons"] >= 5, "  cada flecha tem a sua fita %s" % most)
			"summon":
				_check(most["marks"] > 0, "  a torreta marca o chão %s" % most)
		_check(most["marks"] <= SkillFx.MAX_MARKS, "  respeita o limite de marcas")
		for turret in get_tree().get_nodes_in_group("player_turrets"):
			turret._left = 0.0
		await _frames(330)
		var left := {"marks": 0, "ribbons": 0, "bolts": 0, "bursts": 0}
		_count(left)
		_check(left["marks"] + left["ribbons"] + left["bolts"] == 0 and Engine.time_scale == SPEED, "  tudo some e o tempo volta ao normal %s" % left)
	GraphicsQuality.options["hit_pause"] = false
	SkillFx.hold(player, 0.05)
	_check(Engine.time_scale == SPEED, "a pausa nos golpes pode ser desligada")
	GraphicsQuality.options["hit_pause"] = true
	SkillFx.hold(player, 0.05)
	_check(Engine.time_scale < SPEED, "ligada, o jogo quase para")
	await get_tree().create_timer(0.1, true, false, true).timeout
	_check(Engine.time_scale == SPEED, "e volta sozinho")


func _test_effekseer() -> void:
	print("--- Effekseer")
	_check(EffectFx.is_ready(), "o plugin está carregado")
	for kind: String in EffectFx.KINDS:
		for color: String in EffectFx.KINDS[kind]["colors"]:
			_check(ResourceLoader.exists(EffectFx.FILE % [kind, color]), "%s de %s existe" % [kind, color])
	var player := _world.player
	var here := player.global_position
	_check(not EffectFx.play(player, here, "golpe", "sem_cor", 2.0), "cor que não existe fica com o efeito antigo")
	_check(EffectFx.play(player, here, "golpe", "fogo", 2.0), "o golpe sai")
	var ahead := -get_viewport().get_camera_3d().global_basis.z * Vector3(1, 0, 1)
	_check(not EffectFx.play(player, here - ahead.normalized() * 3.0, "coluna", "fogo", 2.0), "efeito alto não sai entre a câmera e o herói")
	var tall := range(4).filter(func(_i: int) -> bool: return EffectFx.play(player, here + ahead.normalized() * 5.0, "coluna", "fogo", 2.0))
	_check(tall.size() == EffectFx.MAX_TALL, "no máximo %d efeitos altos por vez" % EffectFx.MAX_TALL)
	for i in 12:
		EffectFx.play(player, here, "golpe", "gelo", 1.0)
	_check(EffectFx._playing.size() == EffectFx.MAX, "no máximo %d no ar" % EffectFx.MAX)
	await get_tree().create_timer(4.5).timeout
	_check(_world.find_children("*", "EffekseerEmitter3D", true, false).is_empty(), "todos somem sozinhos")
	for id in ["boss_ignis_cinder_king", "boss_hiberna_winter_regent", "boss_alaric_thaw_prince", "boss_bell_ringer", "boss_hand_hours",
			"boss_hand_minutes", "boss_hand_seconds", "boss_meridian", "boss_othrael", "boss_castellan", "boss_naevra"]:
		var boss := MonsterSpawner.create(id, here, 30.0, 0) as BossMonster
		_world.add_child(boss)
		_check(EffectFx.has("golpe", boss.element) and EffectFx.has("pilar", boss.element) and EffectFx.has(boss.blast_effect, boss.element), "%s tem os seus efeitos" % id)
		boss.queue_free()
		await get_tree().process_frame


func _count(most: Dictionary) -> void:
	most["marks"] = maxi(most["marks"], SkillFx._marks.filter(func(mark: Variant) -> bool: return is_instance_valid(mark) and not mark.is_queued_for_deletion()).size())
	most["ribbons"] = maxi(most["ribbons"], _world.get_children().filter(func(node: Node) -> bool: return node is FxRibbon).size())
	most["bolts"] = maxi(most["bolts"], _world.get_children().filter(func(node: Node) -> bool: return node is FxLightning).size())
	most["bursts"] = maxi(most["bursts"], _world.get_children().filter(func(node: Node) -> bool: return node is CPUParticles3D and node.emitting).size())
