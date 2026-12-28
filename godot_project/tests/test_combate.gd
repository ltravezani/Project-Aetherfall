extends "res://tests/test_aventuras.gd"
## Teste das correções da Cripta, da resposta do combate, da leitura dos chefes e do contorno.
##   godot --headless --path godot_project res://tests/test_combate.tscn


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	OS.add_logger(_errors)
	GraphicsQuality.settings_path = "user://teste_combate.cfg"
	SaveGame.path = "user://teste_combate_%d.save" % OS.get_process_id()
	get_window().size = Vector2i(1152, 648)
	await get_tree().process_frame
	get_tree().current_scene = null
	await _test_response()
	await _test_outline()
	await _test_crypt()
	DirAccess.remove_absolute(GraphicsQuality.settings_path)
	_check(_errors.count == 0, "nenhum erro durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(mini(_failures, 1))


func _slot_event(slot: int) -> void:
	var event := InputEventAction.new()
	event.action = PlayerSession.SLOT_ACTIONS[slot]
	event.pressed = true
	_world.player.combat._unhandled_input(event)


func _test_response() -> void:
	print("--- Resposta do combate")
	await _enter("blade_vanguard")
	var player := _world.player
	var combat := player.combat
	combat.critical_chance = 0.0
	var times := 0.0
	var powers := 0.0
	for blow: Dictionary in PlayerCombat.COMBO:
		times += blow["time"]
		powers += blow["power"]
	_check(is_equal_approx(times, 3.0) and is_equal_approx(powers, 3.0), "a sequência mantém o tempo e a força médios")
	var steps: Array[int] = []
	for i in 4:
		await _until(func() -> bool: return combat._can_act(), 3.0)
		steps.append(combat._combo_step)
		combat.attack()
	_check(steps == [0, 1, 2, 0], "corte, volta, golpe pesado e recomeça %s" % [steps])
	await _until(func() -> bool: return combat._can_act(), 3.0)
	combat.clock += 5.0
	combat.attack()
	_check(combat._combo_step == 1, "depois de uma pausa, volta ao primeiro golpe")

	# Esquiva no meio do golpe.
	player.dash_cooldown_left = 0.0
	player.try_dash(Vector3.FORWARD)
	_check(combat.busy_left == 0.0 and combat._pending.is_empty(), "a esquiva desiste do golpe comum")
	await _until(func() -> bool: return combat._can_act(), 3.0)

	# Tecla antes da hora.
	combat.fury = 100.0
	combat.cooldowns.fill(0.0)
	combat.attack()
	_slot_event(0)
	_check(combat.cooldowns[0] == 0.0 and combat._early_slot == 0, "a skill apertada durante o golpe espera")
	await _until(func() -> bool: return combat.cooldowns[0] > 0.0, 1.5)
	_check(combat.cooldowns[0] > 0.0, "e sai quando ele termina")
	combat.cooldowns.fill(0.0)
	combat.fury = 100.0
	_check(combat.busy_left > PlayerCombat.EARLY_PRESS, "giro em curso")
	_slot_event(0)
	await _seconds(0.75)
	_check(combat.cooldowns[0] == 0.0 and combat._early_slot < 0, "cedo demais durante uma skill, o pedido vence")

	# Dano forte, poção e queda.
	player.health.take_damage(player.health.maximum * 0.3)
	_check(_world.hud._hurt.visible, "golpe forte avisa nas bordas da tela")
	await _seconds(0.6)
	_check(not _world.hud._hurt.visible, "e o aviso some")
	_check(combat.drink_potion(), "bebe a poção")
	player.health.take_damage(9999999.0)
	combat.gain_experience(combat.needed_experience())
	_check(player.health.is_dead(), "subir de nível não levanta quem caiu")
	await _seconds(PlayerCombat.RESPAWN_DELAY + 0.3)
	_check(not player.health.is_dead() and player.input_enabled, "e ele renasce com o controle de volta")
	_world._on_talk_requested(_world.npcs["npc_guild_captain_kael"])
	player.health.take_damage(9999999.0)
	await _seconds(PlayerCombat.RESPAWN_DELAY + 0.3)
	_check(not player.input_enabled and _world.dialogue_panel.visible, "renascer com a conversa aberta não solta o controle")
	_world.dialogue_panel.close()
	await _frames(2)
	_check(player.input_enabled, "fechar a conversa solta")

	Inventory.items.clear()
	var item := Inventory.make_item(GameDatabase.get_item_by_id("wpn_iron_greatsword"), "common")
	Inventory.items.append(item)
	item["locked"] = true
	_check(Inventory.sell(item) == 0 and Inventory.items.size() == 1, "item protegido não se vende")


func _outlined() -> int:
	return _world.find_children("*", "MeshInstance3D", true, false).filter(func(mesh: MeshInstance3D) -> bool: return mesh.material_overlay == Outline.LOOK).size()


func _test_outline() -> void:
	print("--- Contorno")
	_check(not GraphicsQuality.options["outline"] and _outlined() == 0 and Outline.HERO_LOOK.get_next_pass() == null, "começa desligado")
	var profile := GraphicsQuality.profile
	GraphicsQuality.set_option("outline", true)
	_check(_outlined() > 50 and Outline.HERO_LOOK.get_next_pass() == Outline.LOOK, "ligado, vai para o herói, moradores e monstros (%d malhas)" % _outlined())
	_check(GraphicsQuality.profile == profile, "e não muda o perfil de qualidade")
	var monster := _dummy(Vector3(3, 0, -3))
	await _frames(2)
	var meshes := monster._visual.find_children("*", "MeshInstance3D", true, false)
	_check(meshes.any(func(mesh: MeshInstance3D) -> bool: return mesh.material_overlay == Outline.LOOK), "quem nasce depois também recebe")
	monster.free()
	GraphicsQuality.set_option("outline", false)
	_check(_outlined() == 0 and Outline.HERO_LOOK.get_next_pass() == null, "desligado, some de todos")


func _test_crypt() -> void:
	print("--- Cripta")
	_world.free()
	PlayerSession.reset("blade_vanguard")
	_world = load(PlayerSession.MAPS["crypt_of_embers"]).instantiate()
	get_tree().root.add_child(_world)
	get_tree().current_scene = _world
	await _frames(10)
	var player := _world.player
	player.combat.critical_chance = 0.0
	for poi: Dictionary in _world.map["pois"]:
		player.health.revive()
		player.global_position = Vector3(poi["pos"][0], 0.1, poi["pos"][2])
		await _until(func() -> bool: return poi["id"] in HeroProgress.visited, 3.0)
	_check(HeroProgress.is_explored("crypt_of_embers"), "os lugares da Cripta contam para a exploração (%d)" % HeroProgress.visited_in("crypt_of_embers"))

	var boss: IgnisBoss = _world.boss
	_check(boss._cross.has_node("Sentido"), "a cruz de Ignis mostra para onde vai girar")
	var mark: MeshInstance3D = boss._cross.get_node("Sentido")
	var reach := mark.mesh.get_aabb()
	_check(reach.size.x > 10.0, "com setas nos quatro braços")
	var before := boss.get_parent().get_children()
	boss.phase = 2
	boss._meteor_left = 0.0
	boss._update_meteors(0.01)
	var rocks := boss.get_parent().get_children().filter(func(node: Node) -> bool: return node is MeshInstance3D and not node in before)
	_check(rocks.any(func(rock: MeshInstance3D) -> bool: return rock.global_position.distance_to(player.global_position) < 26.0), "a pedra do meteoro cai na arena")
	boss.phase = 0

	# Uma parede no meio tapa a mira; a mesma linha pela máscara do mundo passaria.
	for spawner: MonsterSpawner in _world.spawners.values():
		for monster in spawner.alive():
			monster.free()
	var space := player.get_world_3d().direct_space_state
	var wall: Vector3 = Vector3.INF
	for z in range(60, 100, 4):
		var ray := PhysicsRayQueryParameters3D.create(Vector3(0, 1.3, z), Vector3(30, 1.3, z), DungeonBuilder.WALL_LAYER)
		var found := space.intersect_ray(ray)
		if not found.is_empty():
			wall = found["position"]
			break
	_check(wall != Vector3.INF, "há parede ao lado do corredor")
	player.global_position = Vector3(wall.x - 1.5, 0.1, wall.z)
	var target := MonsterSpawner.create("ember_skeleton", wall, 5.0, 6)
	target.position = Vector3(wall.x + 4.0, 0.1, wall.z)
	_world.add_child(target)
	target.set_physics_process(false)
	await _frames(3)
	_check(player.combat.nearest_visible() == null, "a mira não escolhe quem está atrás da parede")
	target.global_position = Vector3(wall.x - 4.0, 0.1, wall.z)
	await _frames(3)
	_check(player.combat.nearest_visible() == target, "e escolhe quem está à vista")
	target.free()

	for i in SkillFx.MAX_MARKS + 3:
		SkillFx.mark(player, player.global_position, "burn", 1.0, Color.WHITE, 3.0)
	_check(SkillFx._marks.size() == SkillFx.MAX_MARKS, "as marcas no chão continuam com limite")
	await _seconds(0.3)
