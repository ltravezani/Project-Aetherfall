extends Node
## Teste automático do Sprint 3: combate, monstros, drops e Luma. Execute na raiz do projeto:
##   godot --headless --path godot_project res://tests/test_sprint3.tscn
## Para rodar só uma parte: acrescente "-- jogador", "-- zonas", "-- slime", "-- goblin" ou "-- drops".

## Conta erros de script: um deles interrompe a função no meio e, sem isto, o teste passaria.
class ErrorCounter extends Logger:
	var count := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING:
			count += 1


const WORLD := preload("res://scenes/world/valen_bastion.tscn")
const MONSTER := preload("res://scenes/monsters/monster_base.tscn")

var _failures := 0
var _errors := ErrorCounter.new()
var _world: Node
var _player: Player
var _combat: PlayerCombat
## Campo de treino longe das zonas de caça e dos NPCs, definido em _ready.
var _arena := Vector3.ZERO


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	seed(20)
	OS.add_logger(_errors)
	_world = WORLD.instantiate()
	add_child(_world)
	get_tree().current_scene = self
	Inventory.add_pet(GameDatabase.get_item_by_id("pet_luma_fox"))
	_player = _world.player
	_combat = _player.combat
	_arena = _world.ground_point([0, 0, -40])
	await _frames(20)
	var parts := OS.get_cmdline_user_args()
	if parts.is_empty() or "jogador" in parts:
		await _test_player()
	if parts.is_empty() or "zonas" in parts:
		_test_zones()
	if parts.is_empty() or "slime" in parts:
		await _test_species("slime_aether")
	if parts.is_empty() or "goblin" in parts:
		await _test_species("goblin_scavenger")
	if parts.is_empty() or "drops" in parts:
		await _test_loot()
	_check(_errors.count == 0, "nenhum erro de script durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _test_player() -> void:
	_check(_combat.skills.map(func(skill: Dictionary) -> String: return skill["id"]) == ["sk_twisting_slash", "sk_valen_leap", "sk_aether_bastion", "sk_valen_rift"], "4 skills da Vanguarda lidas do JSON")
	_check(_world.hud.action_bar.slots.size() == 8, "barra com 1 a 7 e espaço")

	await _go_to(_arena)
	var front := _dummy(Vector3(0, 0, -2.2))
	var behind := _dummy(Vector3(0, 0, 2.2))
	await _frames(3)
	_combat.aim_override = front.global_position
	_combat.fury = 0.0
	_check(_combat.attack(), "ataque básico inicia")
	_check(not _combat.attack(), "golpe em andamento impede outro")
	await _frames(4)
	_check(_player.character.animation_player.current_animation == "Sword_Attack", "animação de espada")
	await _seconds(0.5)
	_check(front.health.current < front.health.maximum, "ataque básico fere quem está na frente (%d de dano)" % (front.health.maximum - front.health.current))
	_check(behind.health.current == behind.health.maximum, "e não fere quem está atrás")
	_check(_combat.fury == PlayerCombat.FURY_PER_HIT, "acertar gera Fúria")

	await _seconds(0.3)
	_check(not _combat.use_skill(0), "skill sem Fúria é recusada")
	_combat.fury = 100.0
	var before := [front.health.current, behind.health.current]
	_check(_combat.use_skill(0) and _combat.fury == 88.0, "Corte Giratório gasta 12 de Fúria")
	await _seconds(0.6)
	_check(front.health.current < before[0] and behind.health.current < before[1], "Corte Giratório acerta dos dois lados")
	_check(not _combat.use_skill(0), "recarga impede repetir a skill")

	var far := _dummy(Vector3(7.0, 0, 0))
	await _frames(3)
	_combat.aim_override = far.global_position
	_check(_combat.use_skill(1), "Salto do Bastião inicia")
	await _seconds(0.3)
	_check(_player.global_position.y > _arena.y + 0.8, "o salto sai do chão (%.1f m)" % (_player.global_position.y - _arena.y))
	await _seconds(0.45)
	_check(_player.global_position.distance_to(far.global_position) < 3.0, "e cai perto do alvo (%.1f m)" % _player.global_position.distance_to(far.global_position))
	_check(far.health.current < far.health.maximum and far.state == Monster.State.STUNNED, "ferindo e atordoando")

	var defense := _player.health.defense
	_check(_combat.use_skill(2), "Égide de Fúria inicia")
	_check(is_equal_approx(_player.health.defense, defense * 1.35) and _player.health.shield > 0.0, "+35% de defesa e escudo")
	var life := _player.health.current
	_player.health.take_damage(20.0)
	_check(_player.health.current == life, "o escudo absorve o golpe")
	await _seconds(6.1)
	_check(is_equal_approx(_player.health.defense, defense) and _player.health.shield == 0.0, "Égide termina depois de 6 s")

	# Teclas de verdade, e a que fecha uma conversa não pode virar skill.
	_combat.fury = 100.0
	_combat.cooldowns.fill(0.0)
	await _press(KEY_1)
	_check(_combat.cooldowns[0] > 0.0, "tecla 1 usa a primeira skill")
	await _seconds(0.7)
	_combat.cooldowns.fill(0.0)
	var dialogue := {}
	for npc_id: String in _world.npcs:
		if not GameDatabase.get_dialogue(npc_id)["closing_choices"].is_empty():
			dialogue = GameDatabase.get_dialogue(npc_id)
			_world._on_talk_requested(_world.npcs[npc_id])
			break
	var closing: int = dialogue["choices"].find(dialogue["closing_choices"][0]) + 1
	await _press((KEY_0 + closing) as Key)
	_check(not _world.dialogue_panel.is_open() and _combat.cooldowns.max() == 0.0 and Inventory.potions == Inventory.BELT, "fechar a conversa com número não dispara skill")

	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_send(click)
	await _frames(3)
	_check(_combat.busy_left > 0.0, "clique esquerdo ataca")
	click = click.duplicate()
	click.pressed = false
	_send(click)
	await _seconds(0.7)

	_player.health.take_damage(120.0)
	life = _player.health.current
	await _press(KEY_5)
	_check(_player.health.current > life and Inventory.potions == Inventory.BELT - 1, "tecla 5 bebe a poção")

	var level := _combat.level
	_combat.gain_experience(_combat.needed_experience())
	_check(_combat.level == level + 1 and _player.health.current == _player.health.maximum, "subir de nível cura e fortalece")

	for monster in [front, behind, far]:
		monster.free()
	_player.health.take_damage(99999.0)
	_check(not _player.input_enabled and _world.hud._death_overlay.visible, "morte trava o jogador e avisa na tela")
	await _seconds(3.0)
	_check(_player.input_enabled and _player.health.current == _player.health.maximum and _player.global_position.distance_to(_world.SPAWN_POINT) < 1.5, "renasce na praça com a vida cheia")
	_combat.aim_override = null


func _test_zones() -> void:
	var map := GameDatabase.get_map_by_id("valen_bastion")
	var problems: Array[String] = []
	for zone: Dictionary in map["spawn_zones"]:
		if zone.has("needs_quest"):
			_check(not _world.spawners.has(zone["monster_id"]), "%s só aparece mais adiante na história" % zone["monster_id"])
			continue
		var spawner: MonsterSpawner = _world.spawners[zone["monster_id"]]
		var alive := spawner.alive()
		if alive.size() != int(zone["max_alive"]):
			problems.append("%s: %d vivos" % [zone["monster_id"], alive.size()])
		for monster in alive:
			var offset := monster.global_position - spawner.global_position
			if Vector2(offset.x, offset.z).length() > zone["radius"] + 1.0:
				problems.append("%s fora da zona" % monster.name)
			if absf(monster.global_position.y - _world.terrain.data.get_height(monster.global_position)) > 0.6:
				problems.append("%s fora do chão" % monster.name)
	var models := _world.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is CharacterModel)
	var handless: Array[String] = []
	for model: CharacterModel in models:
		if not _has_hands(model) and not model.outfit.resource_path in handless:
			handless.append(model.outfit.resource_path)
	_check(models.size() >= 19 and handless.is_empty(), "os %d personagens têm mãos %s" % [models.size(), handless])
	_check(problems.is_empty(), "8 slimes e 7 goblins nas zonas de maps.json %s" % [problems])


func _test_species(id: String) -> void:
	await _go_to(_arena)
	_player.health.revive()
	var monster := _spawn(id, Vector3(0, 0, -30))
	var start := monster.global_position
	await _seconds(7.0)
	_check(monster.global_position.distance_to(start) > 0.8, "%s: faz ronda (%.1f m)" % [id, monster.global_position.distance_to(start)])
	_check(monster.state in [Monster.State.IDLE, Monster.State.PATROL], "%s: ignora jogador distante" % id)
	monster.free()

	monster = _spawn(id, Vector3(0, 0, -6))
	await _seconds(0.5)
	_check(monster.state == Monster.State.CHASE, "%s: persegue quem chega perto" % id)
	var reached := await _until(func() -> bool: return monster.state == Monster.State.WIND_UP, 5.0)
	_check(reached and is_instance_valid(monster._telegraph), "%s: avisa o golpe no chão" % id)
	var hurt := await _until(func() -> bool: return _player.health.current < _player.health.maximum, 2.0)
	_check(hurt, "%s: o golpe fere (%d de vida)" % [id, _player.health.maximum - _player.health.current])

	await _until(func() -> bool: return monster.state == Monster.State.WIND_UP, 4.0)
	_player.health.revive()
	await _until(func() -> bool: return monster._state_left < 0.15, 2.0)
	_player.try_dash(Vector3.BACK)
	await _seconds(0.35)
	_check(_player.health.current == _player.health.maximum, "%s: dash evita o golpe" % id)

	# Longe demais de casa, ele desiste, volta e se cura.
	monster.health.take_damage(10.0)
	monster._home = monster.global_position + Vector3(0, 0, 40)
	var gave_up := await _until(func() -> bool: return monster.state == Monster.State.RETURN, 3.0)
	_check(gave_up, "%s: desiste longe de casa" % id)

	var experience := _combat.experience + _combat.level * 100000
	monster.died.connect(_world._on_monster_died)
	monster.health.take_damage(99999.0)
	_check(not monster.is_alive() and _combat.experience + _combat.level * 100000 != experience, "%s: morre e dá experiência" % id)
	await _seconds(2.7)
	_check(not is_instance_valid(monster), "%s: some depois da animação" % id)


func _test_loot() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var slime := GameDatabase.get_monster_by_id("slime_aether")
	var table: Dictionary = GameDatabase.economy["drop_tables"]["normal_monster"]
	var total := 20000
	var count := {"gold": 0, "potion": 0, "equipment": 0}
	var rarities := {"normal": 0, "magic": 0, "rare": 0, "excellent": 0, "ancient": 0}
	for i in total:
		for drop in LootTable.roll(slime, rng):
			if drop["kind"] == "material":
				continue
			count[drop["kind"]] += 1
			if drop["kind"] == "equipment":
				rarities[drop["rarity"]] += 1
	var wrong: Array[String] = []
	for kind: String in count:
		if absf(float(count[kind]) / total - table[kind + "_chance"]) > 0.015:
			wrong.append("%s %.3f" % [kind, float(count[kind]) / total])
	for rarity: String in rarities:
		if absf(float(rarities[rarity]) / count["equipment"] - table["rarity_weights"][rarity]) > 0.03:
			wrong.append("%s %.3f" % [rarity, float(rarities[rarity]) / count["equipment"]])
	_check(wrong.is_empty(), "20 mil sorteios seguem as chances do JSON %s" % [wrong])

	await _go_to(_arena)
	_world.luma.global_position = _arena
	_world.luma.set_physics_process(false)
	var sword := GameDatabase.get_item_by_id("wpn_iron_greatsword")
	var drops: Array[Dictionary] = []
	for rarity: String in rarities:
		drops.append(LootTable.equipment_drop(sword, rarity))
	drops.append({"kind": "gold", "amount": 25, "name": "25 de ouro", "color": LootTable.GOLD_COLOR})
	drops.append({"kind": "potion", "name": "Poção de vida", "color": LootTable.POTION_COLOR})
	var fallen := LootDrop.scatter(_world, _world.terrain, _arena + Vector3(4, 0, -4), drops)
	await _seconds(1.0)
	var beams := fallen.map(func(drop: LootDrop) -> bool: return drop._beam.visible)
	_check(beams == [false, true, true, true, true, false, false], "feixe de luz a partir de Mágico %s" % [beams])
	var colors := fallen.slice(0, 5).map(func(drop: LootDrop) -> Color: return drop.data["color"])
	_check(colors == GameDatabase.rarities.map(func(rarity: Dictionary) -> Color: return Color(rarity["color_hex"])), "cores dos feixes vêm das raridades do JSON")

	var gold := Inventory.gold
	Inventory.potions = 1
	var potions := Inventory.potions
	var items := Inventory.items.size()
	_world.luma.set_physics_process(true)
	var cleaned := await _until(func() -> bool: return get_tree().get_nodes_in_group("loot").is_empty(), 12.0)
	_check(cleaned, "Luma recolhe tudo sozinha")
	_check(Inventory.gold == gold + 25 and Inventory.potions == potions + 1 and Inventory.items.size() == items + 5, "ouro, poção e equipamentos vão para o inventário")

	await _go_to(_arena + Vector3(18, 0, 6))
	await _seconds(2.0)
	_check(_world.luma.global_position.distance_to(_player.global_position) < 3.0, "Luma acompanha o jogador (%.1f m)" % _world.luma.global_position.distance_to(_player.global_position))


# --- Apoio -----------------------------------------------------------------------------------


func _spawn(id: String, offset: Vector3) -> Monster:
	var monster: Monster = MONSTER.instantiate()
	var point := _arena + offset
	point.y = _world.terrain.data.get_height(point) + 0.1
	monster.setup(id, point, 20.0)
	monster.position = point
	_world.add_child(monster)
	return monster


## Alvo resistente que não anda nem ataca.
func _dummy(offset: Vector3) -> Monster:
	var monster := _spawn("goblin_scavenger", offset)
	monster.health.setup(5000.0, 0.0)
	monster.set_physics_process(false)
	return monster


## Alguma malha do personagem precisa ter vértices presos aos dedos.
func _has_hands(model: CharacterModel) -> bool:
	for mesh: MeshInstance3D in model.skeleton.find_children("*", "MeshInstance3D", true, false):
		if mesh.skin == null:
			continue
		var fingers := range(mesh.skin.get_bind_count()).filter(func(i: int) -> bool: return str(mesh.skin.get_bind_name(i)).begins_with("index_"))
		for surface in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(surface)
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var per_vertex: int = bones.size() / (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var used := {}
			for index in (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array):
				used[index] = true
			for vertex: int in used:
				for i in per_vertex:
					if weights[vertex * per_vertex + i] > 0.3 and bones[vertex * per_vertex + i] in fingers:
						return true
	return false


func _go_to(point: Vector3) -> void:
	point.y = _world.terrain.data.get_height(point) + 0.1
	_player.global_position = point
	_player.velocity = Vector3.ZERO
	await _frames(10)


## Entrega o evento na hora. Com o computador ocupado, o Godot pode rodar vários passos de física antes.
func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _press(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = pressed
		_send(event)
		await _frames(2)


func _until(condition: Callable, limit: float) -> bool:
	for i in ceili(limit * Engine.physics_ticks_per_second):
		if condition.call():
			return true
		await get_tree().physics_frame
	return false


func _seconds(time: float) -> void:
	await _frames(ceili(time * Engine.physics_ticks_per_second))


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	print("[%s] %s" % ["OK" if condition else "FALHA", description])
	if not condition:
		_failures += 1
