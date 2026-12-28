extends "res://tests/test_caminho.gd"
## Teste automático das classes: atributos, golpes, skills, equipamentos e salvamento. Uma classe por vez, se pedido:
##   godot --headless --path godot_project res://tests/test_classes.tscn -- aether_arcanist


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	OS.add_logger(_errors)
	Engine.physics_ticks_per_second = 60 * SPEED
	Engine.max_physics_steps_per_frame = 8 * SPEED
	Engine.time_scale = SPEED
	SaveGame.path = "user://teste_classes_%d.save" % OS.get_process_id()
	await get_tree().process_frame
	get_tree().current_scene = null
	var wanted := OS.get_cmdline_user_args()
	for entry: Dictionary in GameDatabase.classes:
		if wanted.is_empty() or entry["id"] in wanted:
			await _test_class(entry)
	DirAccess.remove_absolute(SaveGame.path)
	_check(_errors.count == 0, "nenhum erro durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(mini(_failures, 1))


func _test_class(entry: Dictionary) -> void:
	var id: String = entry["id"]
	print("--- ", entry["name"])
	SaveGame.new_game(id)
	SaveGame.active = false
	await get_tree().scene_changed
	await _wait_map("valen_bastion")
	var player := _world.player
	var combat := player.combat
	_check(Inventory.equipped["weapon"]["item_id"] == entry["starting_weapon"], "começa com %s" % Inventory.equipped["weapon"]["name"])
	_check(combat.skills.size() == 4 and combat.skills.all(func(skill: Dictionary) -> bool: return skill["class_id"] == id), "quatro skills próprias")
	_check(_world.hud.action_bar.resource_text.text.ends_with("\n" + entry["resource"].get_slice(" ", 0)), "globo mostra %s" % entry["resource"].get_slice(" ", 0))
	for item: Dictionary in GameDatabase.equipment:
		if item["class_id"] == id and item["slot"] == "weapon":
			combat._weapon.show_item({"item_id": item["id"], "level": 13})
			_check(combat._weapon.get_child_count() > 1 and not combat._weapon._toons.is_empty(), "modelo de %s" % item["name"])
	combat._weapon.show_item(Inventory.equipped["weapon"])
	for reward: String in ["wpn_crimson_fang", "arm_valen_plate", "wing_valkyrie_ember"]:
		_check(GameDatabase.item_for_class(reward, id)["class_id"] == id, "recompensa adaptada: %s" % GameDatabase.item_for_class(reward, id)["name"])
	player.health.maximum = 99999.0
	player.health.current = 50000.0
	var target: Monster = _world._nearest_monster("goblin_scavenger")
	target.health.maximum = 99999.0
	target.health.current = 99999.0
	target.set_physics_process(false)
	var reach := 1.8 if combat.style["basic"] == "melee" else 6.0
	combat.aim_override = target.global_position
	var free := await _stand_near(target, reach)
	_check(free, "chega perto do alvo")
	var before := target.health.current
	combat.fury = 10.0
	_check(combat.attack(), "ataque básico")
	await _frames(70)
	_check(target.health.current < before and combat.fury > 10.0, "acerta e recupera recurso")
	for index in 4:
		combat.fury = 100.0
		before = target.health.current
		var hurt := player.health.current
		var from := player.global_position
		await _stand_near(target, reach)
		from = player.global_position
		_check(combat.use_skill(index), combat.skills[index]["name"])
		_check(absf(combat.fury - (100.0 - combat.skills[index]["cost"])) < 0.5 and combat.cooldowns[index] > 0.0, "  gasta recurso e entra em recarga")
		await _frames(110)
		match combat.skills[index]["kind"]:
			"mobility":
				_check(player.global_position.distance_to(from) > 1.0 and player.is_on_floor(), "  teleporta para o chão")
			"buff":
				_check(health_shield(player) > 0.0, "  dá escudo")
			"buff_heal":
				_check(player.health.current > hurt and combat.haste > 1.0, "  cura e acelera")
			"summon":
				_check(target.health.current < before, "  torreta acerta")
				await _frames(620)
				_check(get_tree().get_nodes_in_group("player_turrets").is_empty(), "  e some quando a pressão acaba")
			_:
				_check(target.health.current < before, "  fere o alvo")
		if combat.skills[index]["kind"] in ["cc_aoe", "gap_closer", "line_quake"]:
			_check(target.state == Monster.State.STUNNED, "  prende o alvo")
	combat.aim_override = null
	SaveGame.active = true
	_check(SaveGame.save(), "salva a partida")
	PlayerSession.reset()
	_check(SaveGame.continue_game() and PlayerSession.class_id == id, "continuar mantém a classe")
	await get_tree().scene_changed
	await _wait_map("valen_bastion")
	SaveGame.active = false


func health_shield(player: Player) -> float:
	return player.health.shield


## Procura em volta do alvo um lugar com linha livre até ele.
func _stand_near(target: Monster, distance: float) -> bool:
	var player := _world.player
	var space := player.get_world_3d().direct_space_state
	for i in 16:
		var spot := target.global_position + Vector3(cos(TAU * i / 16.0), 0, sin(TAU * i / 16.0)) * distance
		spot = _world.ground_point([spot.x, 0.0, spot.z])
		var ray := PhysicsRayQueryParameters3D.create(spot + Vector3.UP, target.global_position + Vector3.UP, 1 | 16)
		if absf(spot.y - target.global_position.y) < 1.0 and space.intersect_ray(ray).is_empty():
			player.global_position = spot + Vector3.UP * 0.1
			player.velocity = Vector3.ZERO
			await _frames(15)
			return true
	return false
