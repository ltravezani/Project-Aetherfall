extends Node
## Teste automático do Sprint 5: viagem pelo portal, Cripta das Brasas, monstros e Ignis. Execute na raiz do projeto:
##   godot --headless --path godot_project res://tests/test_sprint5.tscn
## Para rodar só uma parte: acrescente "-- portal", "-- cripta", "-- perigos", "-- monstros" ou "-- ignis".

## Conta erros de script: um deles interrompe a função no meio e, sem isto, o teste passaria.
class ErrorCounter extends Logger:
	var count := 0

	func _log_error(_function: String, file: String, _line: int, _code: String, _rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		# O desenho simulado do modo headless reclama de materiais já liberados; com janela isso não acontece.
		if error_type != ERROR_TYPE_WARNING and not file.contains("rendering/dummy"):
			count += 1


const QUEST := "q_main_03_ember_seal"
const PREVIOUS: Array[String] = ["q_main_01_valen_awakening", "q_side_01_first_upgrade"]
const PARTS: PackedStringArray = ["portal", "cripta", "perigos", "monstros", "ignis"]

var _failures := 0
var _errors := ErrorCounter.new()
var _world: GameMap
var _player: Player


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(50)
	OS.add_logger(_errors)
	var wanted := OS.get_cmdline_user_args()
	await _frames(2)
	for part in PARTS:
		if not wanted.is_empty() and part not in wanted:
			continue
		_reset()
		if part != "portal":
			await _open_crypt()
		match part:
			"portal": await _test_portal()
			"cripta": await _test_crypt()
			"perigos": await _test_hazards()
			"monstros": await _test_monsters()
			"ignis": await _test_ignis()
		get_tree().paused = false
		_world.queue_free()
		await _frames(3)
	_check(_errors.count == 0, "nenhum erro de script durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


## Ida e volta de verdade, trocando a cena, com a tecla E.
func _test_portal() -> void:
	var tree := get_tree()
	tree.current_scene = null
	tree.change_scene_to_file(PlayerSession.MAPS["valen_bastion"])
	await _adopt_scene()
	var gate := _portal("crypt_of_embers")
	await _go_to(gate.global_position + gate.global_basis.z * 2.4)
	_check(_player.interaction_target == gate and _world.hud.prompt.text.contains("viajar para Cripta das Brasas"), "portal da Cripta oferece a viagem: %s" % _world.hud.prompt.text)
	_check(_portal("sylvara_canopy") != null and PlayerSession.can_travel_to("sylvara_canopy"), "portal de Sylvara aberto")

	_player.combat.gain_experience(700)
	Inventory.gold = 77
	_player.health.current = _player.health.maximum * 0.5
	var level := _player.combat.level
	var experience := _player.combat.experience
	_key(KEY_E)
	await _adopt_scene()
	_check(_world is CryptOfEmbers, "a tecla E leva à Cripta")
	var back := _portal("valen_bastion")
	_check(_distance(_player.global_position, back.global_position) < 7.0, "chega diante do portal de volta (%.1f m)" % _distance(_player.global_position, back.global_position))
	_check(_player.combat.level == level and level > 1 and _player.combat.experience == experience and Inventory.gold == 77, "nível %d, experiência e ouro seguem com o jogador" % level)
	_check(absf(_player.health.current / _player.health.maximum - 0.5) < 0.06, "a vida também (%.2f)" % (_player.health.current / _player.health.maximum))
	_check(is_zero_approx(_player.global_position.y) or _player.is_on_floor(), "de pé no chão da Cripta")
	await _frames(60)
	await _go_to(back.global_position + back.global_basis.z * 2.4)
	_key(KEY_E)
	await _adopt_scene()
	gate = _portal("crypt_of_embers")
	_check(_world.map_id == "valen_bastion" and _distance(_player.global_position, gate.global_position) < 7.0, "e volta ao Bastião, diante do mesmo portal")
	tree.current_scene = self


func _test_crypt() -> void:
	var crypt := _world as CryptOfEmbers
	_check(crypt.npcs.size() == 2 and crypt.spawners.size() == 4, "2 NPCs e 4 zonas de monstros")
	var reached := _flood_fill()
	var targets := {}
	for npc: Npc in crypt.npcs.values():
		targets[npc.display_name] = npc.global_position
	for poi: Dictionary in crypt.map["pois"]:
		targets[poi["name"]] = Vector3(poi["pos"][0], 0, poi["pos"][2])
	for portal: Dictionary in crypt.map["portals"]:
		targets[portal["label"]] = Vector3(portal["pos"][0], 0, portal["pos"][2])
	for object: Node in crypt.get_children():
		if object is CryptObject:
			targets[object.name] = object.global_position
	for label: String in targets:
		_check(_is_near(reached, targets[label], 4.0), "dá para chegar a pé: %s" % label)
	var escaped := reached.keys().filter(func(cell: Vector2i) -> bool: return not crypt.builder.is_floor(Vector3(cell.x, 0, cell.y)))
	_check(escaped.is_empty() and reached.size() > 9000, "ninguém sai das plataformas (%d m² alcançáveis)" % reached.size())
	for spawner: MonsterSpawner in crypt.spawners.values():
		var inside := spawner.alive().all(func(monster: Monster) -> bool: return crypt.builder.is_floor(monster.global_position, 0.5) and absf(monster.global_position.y) < 0.6)
		_check(spawner.alive().size() == spawner.max_alive and inside, "%s: %d no lugar" % [spawner.monster_id, spawner.alive().size()])

	# Curar e comprar poção.
	_player.health.current = 20.0
	var panel := crypt.dialogue_panel
	await _talk(crypt.npcs["npc_lost_scholar_vey"])
	panel.choose("Curar e salvar checkpoint")
	_check(is_equal_approx(_player.health.current, _player.health.maximum) and Inventory.potions == Inventory.BELT and panel.visible, "Vey cura, enche os frascos e a conversa continua")
	panel.close()
	await _frames(3)
	Inventory.gold = DialoguePanel.POTION_PRICE
	Inventory.potions = 1
	var potions := Inventory.potions
	await _talk(crypt.npcs["npc_ghost_peddler_ren"])
	panel.choose("Comprar poções")
	panel.choose(DialoguePanel.BUY_TEXT)
	panel.choose(DialoguePanel.BUY_TEXT)
	_check(Inventory.potions == potions + 1 and Inventory.gold == 0, "Ren enche um frasco e recusa o segundo sem ouro")
	panel.close()
	await _frames(3)

	# Selo da arena.
	var quest := GameDatabase.get_quest_by_id(QUEST)
	_check(crypt.is_door_closed() and crypt._door_hint().contains("Bastião"), "arena selada, com a dica do que falta")
	QuestLog.completed.append_array(PREVIOUS)
	_check(QuestLog.accept(quest), "missão da Cripta aceita depois das missões do Bastião")
	for i in 10:
		QuestLog.notify("kill", "ember_skeleton")
	_check(crypt.is_door_closed(), "só os esqueletos não bastam")
	for i in 6:
		QuestLog.notify("kill", "ash_cultist")
	_check(not crypt.is_door_closed() and crypt._door.collision_layer == 0, "o selo cai com os dois objetivos cumpridos")
	QuestLog.notify("kill", "boss_ignis_cinder_king")
	_check(QuestLog.state(quest) == QuestLog.State.READY, "com Ignis derrotado, a missão fica pronta")
	_check(crypt.hud.tracker.list.get_child_count() > 0, "rastreador mostra para onde voltar")


func _test_hazards() -> void:
	var crypt := _world as CryptOfEmbers
	_clear_monsters()
	var traps := crypt.get_children().filter(func(node: Node) -> bool: return node is SpikeTrap)
	var trap: SpikeTrap = traps[0]
	_check(traps.size() == 30, "30 placas de espinhos")
	_player.input_enabled = false
	_player.health.revive()
	trap._time = 0.0
	trap._has_hit = false
	_player.global_position = trap.global_position + Vector3.UP * 0.2
	await _seconds(SpikeTrap.REST_TIME + SpikeTrap.WARNING_TIME * 0.6)
	_check(is_equal_approx(_player.health.current, _player.health.maximum) and trap._glow.visible, "a placa avisa antes de ferir")
	await _seconds(SpikeTrap.WARNING_TIME * 0.4 + 0.3)
	var lost := 1.0 - _player.health.current / _player.health.maximum
	_check(lost > 0.12 and lost < 0.2, "os espinhos tiram perto de 16%% da vida (%.2f)" % lost)
	_player.health.revive()
	trap._time = SpikeTrap.REST_TIME + SpikeTrap.WARNING_TIME + 0.01
	trap._has_hit = false
	_player.dash_cooldown_left = 0.0
	_player.global_position = trap.global_position + Vector3.UP * 0.05
	_player.try_dash(Vector3(1, 0, 0))
	await _seconds(0.3)
	_check(is_equal_approx(_player.health.current, _player.health.maximum), "o dash atravessa os espinhos")
	await _seconds(0.3)
	_player.input_enabled = true

	var props := get_tree().get_nodes_in_group("breakables")
	_check(props.size() > 55, "%d barris, caixas e vasos" % props.size())
	var prop: Breakable = props.filter(func(node: Node3D) -> bool: return node.global_position.distance_to(Vector3(-17, 0, 80)) < 1.0)[0]
	await _go_to(prop.global_position + Vector3(0, 0, -1.6))
	_player.combat.aim_override = prop.global_position
	_player.combat.attack()
	await _seconds(0.5)
	_check(not is_instance_valid(prop), "um golpe quebra o barril")
	_player.combat.aim_override = null

	var chest: CryptObject = crypt.get_node("chest_armory")
	await _go_to(chest.global_position + Vector3(0, 0, 1.9))
	_check(_player.interaction_target == chest and crypt.hud.prompt.text == "E: abrir o baú", "baú mostra a dica")
	var on_ground := _drops().size()
	_key(KEY_E)
	await _frames(3)
	_check("chest_armory" in PlayerSession.opened and _drops().size() == on_ground + 3 and _player.interaction_target != chest, "abre uma vez só, com ouro, joia e couraça")
	await _seconds(1.0)
	for drop: LootDrop in _drops():
		drop.collect()
	await _frames(3)

	# Desafio do altar: cair cancela, vencer rende a relíquia.
	crypt.altar.interact(_player)
	await _frames(3)
	_check(crypt.wave.size() == CryptOfEmbers.WAVE_SIZE, "o altar chama %d inimigos" % crypt.wave.size())
	_player.health.take_damage(99999.0)
	await _frames(3)
	_check(crypt.wave.is_empty() and crypt.altar.get_node("InteractionArea").collision_layer == 4, "cair em combate encerra o desafio")
	await _seconds(PlayerCombat.RESPAWN_DELAY + 0.3)
	_check(_distance(_player.global_position, CryptOfEmbers.SPAWN_POINT) < 1.0 and not _player.health.is_dead(), "renasce na antecâmara")
	crypt.altar.interact(_player)
	await _frames(3)
	for monster: Monster in crypt.wave.duplicate():
		monster.health.take_damage(99999.0)
	await _frames(3)
	_check(_drops().any(func(drop: LootDrop) -> bool: return drop.data.get("item_id", "") == "acc_aether_pendant"), "vencer rende o amuleto")


func _test_monsters() -> void:
	var crypt := _world as CryptOfEmbers
	var spot := Vector3(-40, 0.1, 35)
	_clear_monsters()
	_player.health.maximum = 5000.0
	_player.health.revive()
	await _go_to(spot)
	var skeleton := _spawn("ember_skeleton", spot + Vector3(6, 0, 0))
	_check(skeleton._visual._player.has_animation("ossos/Attack") and skeleton._visual._materials.size() > 0, "esqueleto com animações próprias")
	await _until(func() -> bool: return _player.health.current < 5000.0, 6.0)
	_check(_player.health.current < 5000.0, "o esqueleto persegue e acerta")
	skeleton.health.take_damage(99999.0)
	await _seconds(2.5)
	_check(not is_instance_valid(skeleton), "e some depois de cair")

	_player.health.revive()
	var cultist := _spawn("ash_cultist", spot + Vector3(8, 0, 0))
	await _until(func() -> bool: return _player.health.current < 5000.0, 6.0)
	_check(_player.health.current < 5000.0 and _distance(cultist.global_position, _player.global_position) > 5.0, "o cultista acerta de longe com fogo (%.1f m)" % _distance(cultist.global_position, _player.global_position))
	cultist.queue_free()
	await _seconds(1.0)

	# A bola de fogo para na parede e o dash a atravessa.
	_player.health.revive()
	var caster := Node3D.new()
	add_child(caster)
	caster.global_position = Vector3(-40, 0, 5)
	await _go_to(Vector3(-40, 0.1, 15))
	FireBolt.launch(caster, _player, 100.0)
	await _seconds(1.4)
	_check(is_equal_approx(_player.health.current, _player.health.maximum), "a parede segura a bola de fogo")
	caster.global_position = _player.global_position + Vector3(6, 0, 0)
	FireBolt.launch(caster, _player, 100.0)
	await _seconds(0.33)
	_player.dash_cooldown_left = 0.0
	_player.try_dash(Vector3(1, 0, 0))
	await _seconds(0.8)
	_check(is_equal_approx(_player.health.current, _player.health.maximum), "o dash atravessa a bola de fogo")

	# Resistência a fogo: vem do anel, corta o fogo e não mexe nos outros golpes.
	var equipped := Inventory.equipped.duplicate()
	Inventory.equipped["ring"] = {"item_id": "acc_ember_ring", "level": 0, "affixes": []}
	_player.combat._update_stats()
	_check(is_equal_approx(_player.health.fire_resist, 0.06), "o Anel do Rei Cinza dá 6%% de resistência a fogo (%.2f)" % _player.health.fire_resist)
	Inventory.equipped = equipped
	_player.combat._update_stats()
	_check(_player.health.fire_resist == 0.0, "sem o anel, a resistência some")
	_player.health.maximum = 100000.0
	_player.health.revive()
	var plain := _player.health.take_damage(1000.0, false, null, true)
	_player.health.fire_resist = 0.5
	var resisted := _player.health.take_damage(1000.0, false, null, true)
	_check(absi(resisted * 2 - plain) <= 2, "metade de resistência, metade do fogo (%d e %d)" % [plain, resisted])
	_check(_player.health.take_damage(1000.0) == plain, "golpe comum ignora a resistência")
	_player.health.fire_resist = 5.0
	_check(_player.health.take_damage(1000.0, false, null, true) > 0, "a resistência tem limite")
	_player.health.revive()
	caster.global_position = _player.global_position + Vector3(4, 0, 0)
	FireBolt.launch(caster, _player, 1000.0)
	await _seconds(0.8)
	var burned := _player.health.maximum - _player.health.current
	_check(burned > 0.0 and burned < plain * 0.4, "a bola de fogo respeita a resistência (%d)" % burned)
	_player.health.fire_resist = 0.0
	caster.queue_free()

	var before := _player.combat.experience + _player.combat.level * 100000
	var real: Monster = crypt.spawners["ash_cultist"].spawn()
	real.health.take_damage(99999.0)
	_check(_player.combat.experience + _player.combat.level * 100000 > before, "matar rende experiência")


func _test_ignis() -> void:
	var crypt := _world as CryptOfEmbers
	var boss := crypt.boss
	_check(boss != null and _distance(boss.global_position, Vector3(0, 0, -110)) < 1.0 and not boss.is_engaged, "Ignis espera no centro da arena")
	for monster: Monster in get_tree().get_nodes_in_group("monsters"):
		if monster != boss:
			monster.queue_free()
	_player.health.maximum = 100000.0
	_player.health.revive()
	_player.health.fire_resist = 0.75
	boss._hurt(1.0)
	var burned := _player.health.maximum - _player.health.current
	_player.health.revive()
	boss._hurt(1.0, false)
	_check(burned > 0.0 and burned < (_player.health.maximum - _player.health.current) * 0.5, "a resistência corta o fogo de Ignis, não o golpe da arma")
	_player.health.fire_resist = 0.0
	_player.health.revive()
	await _go_to(boss.global_position + Vector3(0, 0, 15))
	await _until(func() -> bool: return boss.is_engaged, 2.0)
	_check(boss.is_engaged and crypt.hud._boss_box.visible and crypt.hud._boss_bar.get_child_count() == 2, "a luta começa, com a barra do chefe e as marcas de fase")

	await _until(func() -> bool: return boss._helpers.size() == 2, 6.0)
	_check(boss.phase == 0 and boss._helpers.size() == 2 and boss._pending.size() > 0, "fase 1: invoca 2 esqueletos e marca círculos no chão")
	boss.stun(5.0)
	_check(boss.state != Monster.State.STUNNED, "o chefe não fica atordoado")

	# Um círculo só fere quem fica dentro dele.
	boss._pending.clear()
	_player.health.revive()
	boss._blast(_player.global_position + Vector3(3.4, 0, 0), IgnisBoss.CIRCLE_RADIUS, 0.05, 1.0)
	boss._run_pending(0.1)
	var outside := _player.health.current
	boss._blast(_player.global_position, IgnisBoss.CIRCLE_RADIUS, 0.05, 1.0)
	boss._run_pending(0.1)
	_check(outside == _player.health.maximum and _player.health.current < outside, "o círculo fere dentro e poupa fora")

	boss.health.current = boss.health.maximum * 0.59
	await _frames(3)
	_check(boss.phase == 1, "fase 2 aos 60%")
	await _until(func() -> bool: return boss._cross_age > 0.0, 6.0)
	_check(boss._cross.visible, "a cruz de fogo aparece antes de ferir")
	boss._cross_age = IgnisBoss.CROSS_WARNING + 0.1
	boss._busy_left = 9.0
	boss._pending.clear()
	boss._telegraph = null
	boss._enter(Monster.State.CHASE)
	_clear_monsters(boss)
	_player.input_enabled = false
	var arm := boss._cross.global_basis.x.normalized()
	_player.global_position = boss.global_position + arm.rotated(Vector3.UP, PI / 4.0) * 9.0
	_player.health.revive()
	await _frames(4)
	var safe := _player.health.current
	_player.global_position = boss.global_position + boss._cross.global_basis.x.normalized() * 9.0
	await _frames(6)
	_check(safe == _player.health.maximum and _player.health.current < safe, "a cruz fere no braço e poupa entre os braços")
	var angle := boss._cross.rotation.y
	await _frames(20)
	_check(absf(angle_difference(angle, boss._cross.rotation.y)) > 0.1, "e gira")

	boss.health.current = boss.health.maximum * 0.24
	await _frames(3)
	_check(boss.phase == 2 and boss._edge.visible and not boss._cross.visible, "fase 3 aos 25%, com as bordas em chamas")
	boss._busy_left = 9.0
	await _until(func() -> bool: return boss._pending.size() > 0, 4.0)
	_check(boss._pending.size() > 0, "chovem meteoros")
	_player.global_position = Vector3(0, 0.1, -110) + Vector3(27, 0, 0)
	_player.health.revive()
	await _seconds(0.4)
	_check(_player.health.current < _player.health.maximum, "a borda em chamas fere")
	_player.input_enabled = true

	# Cair recomeça a luta.
	_player.health.take_damage(9999999.0)
	await _frames(4)
	_check(not boss.is_engaged and boss.health.current == boss.health.maximum and not boss._edge.visible and not crypt.hud._boss_box.visible, "se o jogador cai, Ignis volta com a vida cheia")
	await _seconds(PlayerCombat.RESPAWN_DELAY + 0.3)

	QuestLog.completed.append_array(PREVIOUS)
	QuestLog.accept(GameDatabase.get_quest_by_id(QUEST))
	await _go_to(boss.global_position + Vector3(0, 0, 14))
	await _until(func() -> bool: return boss.is_engaged, 2.0)
	boss.health.take_damage(9999999.0)
	await _frames(3)
	var ids := _drops().map(func(drop: LootDrop) -> String: return drop.data.get("item_id", ""))
	var featured: Array = GameDatabase.economy["drop_tables"]["boss_ignis_cinder_king"]["featured_drops"]
	_check(ids.any(func(id: String) -> bool: return id in featured) and ids.size() >= 7, "derrotado, solta %d itens, um deles especial" % ids.size())
	_check(QuestLog.progress[QUEST][2] == 1 and crypt.has_node("Atalho") and not crypt.hud._boss_box.visible, "conta na missão e abre o atalho para o Bastião")


# --- Apoio -----------------------------------------------------------------------------------


func _open_crypt() -> void:
	_world = (load(PlayerSession.MAPS["crypt_of_embers"]) as PackedScene).instantiate()
	_world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_world)
	get_tree().current_scene = self
	_player = _world.player
	await _frames(20)


## Espera a troca de cena terminar.
func _adopt_scene() -> void:
	var old := _world
	var limit := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < limit:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene is GameMap and scene != old and scene.is_node_ready():
			break
	_world = get_tree().current_scene
	_player = _world.player
	await _frames(20)


func _reset() -> void:
	PlayerSession.level = 1
	PlayerSession.experience = 0
	PlayerSession.health_ratio = 1.0
	PlayerSession.came_from = ""
	PlayerSession.opened.clear()
	QuestLog.progress.clear()
	QuestLog.completed.clear()
	Inventory.gold = 0


func _portal(to_map: String) -> MapPortal:
	for node in _world.get_children():
		if node is MapPortal and node.to_map == to_map:
			return node
	return null


func _spawn(id: String, at: Vector3) -> Monster:
	var monster: Monster = MonsterSpawner.MONSTER_SCENE.instantiate()
	monster.setup(id, at, 20.0)
	monster.position = at
	_world.add_child(monster)
	return monster


func _clear_monsters(except: Monster = null) -> void:
	for monster: Monster in get_tree().get_nodes_in_group("monsters"):
		if monster != except:
			monster.free()


func _drops() -> Array:
	return find_children("*", "LootDrop", true, false).filter(func(drop: LootDrop) -> bool: return not drop._taken)


func _talk(npc: Npc) -> void:
	await _go_to(npc.global_position + npc.global_basis.z * 1.6)
	npc.interact(_player)
	await _frames(3)


func _go_to(point: Vector3) -> void:
	_player.global_position = point + Vector3.UP * 0.1
	_player.velocity = Vector3.ZERO
	await _frames(12)


## Anda em passos de 1 m a partir da entrada, sem atravessar nada sólido.
func _flood_fill() -> Dictionary:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.75
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 16
	var space := _player.get_world_3d().direct_space_state
	# O selo da arena se abre com a missão; aqui ele não conta.
	query.exclude = [(_world as CryptOfEmbers)._door.get_rid()]
	var start := Vector2i(roundi(_player.global_position.x), roundi(_player.global_position.z))
	var reached := {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty() and reached.size() < 40000:
		var cell: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			if reached.has(next):
				continue
			query.transform.origin = Vector3(next.x, 0.95, next.y)
			if space.intersect_shape(query, 1).is_empty():
				reached[next] = true
				queue.append(next)
	return reached


func _is_near(reached: Dictionary, point: Vector3, limit: float) -> bool:
	for x in range(-ceili(limit), ceili(limit) + 1):
		for z in range(-ceili(limit), ceili(limit) + 1):
			if Vector2(x, z).length() <= limit and reached.has(Vector2i(roundi(point.x) + x, roundi(point.z) + z)):
				return true
	return false


func _distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _key(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
	Input.flush_buffered_events()


func _until(condition: Callable, limit: float) -> void:
	for i in roundi(limit * Engine.physics_ticks_per_second):
		if condition.call():
			return
		await get_tree().physics_frame


func _seconds(time: float) -> void:
	await _frames(roundi(time * Engine.physics_ticks_per_second))


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	print("[%s] %s" % ["OK" if condition else "FALHA", description])
	if not condition:
		_failures += 1
