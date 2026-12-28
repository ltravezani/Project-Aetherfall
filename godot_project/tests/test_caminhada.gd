extends "res://tests/test_caminho.gd"
## Teste da caminhada automática: leva o herói montado e a pé a todos os lugares de cada mapa e confere
## se ele chega em um tempo próximo do ideal, sem dar voltas nem ficar preso nos cantos.
##   godot --headless --path godot_project res://tests/test_caminhada.tscn -- valen_bastion

## Tempo aceito em relação ao do caminho andado sem parar, e a folga de partida e chegada.
const SLACK := 1.3
const SPARE := 1.5
## Voltas a mais do que as do próprio caminho, em graus.
const EXTRA_TURN := 270.0
## E mais um pouco por metro: caminhos longos têm mais desvios pequenos.


func _ready() -> void:
	OS.add_logger(_errors)
	Engine.physics_ticks_per_second = 60 * SPEED
	Engine.max_physics_steps_per_frame = 8 * SPEED
	Engine.time_scale = SPEED
	seed(4)
	await get_tree().process_frame
	get_tree().current_scene = null
	var wanted := OS.get_cmdline_user_args()
	for map_id: String in PlayerSession.MAPS:
		if wanted.is_empty() or map_id in wanted:
			await _walk_map(map_id)
	_check(_errors.count == 0, "nenhum erro durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(mini(_failures, 1))


func _walk_map(map_id: String) -> void:
	PlayerSession.reset()
	PlayerSession.level = 45
	Inventory.mounts.assign(["mnt_winter_courser"])
	Inventory.mount = "mnt_winter_courser"
	get_tree().change_scene_to_file(PlayerSession.MAPS[map_id])
	await _wait_map(map_id)
	for monster: Node in get_tree().get_nodes_in_group("monsters"):
		monster.queue_free()
	for spawner: Node in _world.spawners.values():
		spawner.process_mode = Node.PROCESS_MODE_DISABLED
	var player := _world.player
	if _world is IthravelCastle:
		# Com os selos quebrados e o Castelão vencido, o castelo inteiro fica aberto.
		for door: StaticBody3D in [_world._seal_door, _world._hall_door]:
			door.collision_layer = 0
	player.health.maximum = 9999999.0
	player.health.current = 9999999.0
	var goals: Array[Vector2] = []
	for node: Node3D in _world.npcs.values() + _world.portals.values():
		goals.append(Vector2(node.global_position.x, node.global_position.z))
	for poi: Dictionary in _world.map["pois"]:
		goals.append(Vector2(poi["pos"][0], poi["pos"][2]))
	var order := RandomNumberGenerator.new()
	order.seed = 11
	var slow := 0
	var total := 0.0
	var ideal := 0.0
	for i in 22:
		var goal := goals[order.randi_range(0, goals.size() - 1)]
		var from := Vector2(player.global_position.x, player.global_position.z)
		if from.distance_to(goal) < 8.0 or _world is IthravelCastle and _world.slabs.is_over(goal):
			continue
		player.combat._since_hurt = 99.0
		_world._travel_goal = {"kind": "point"}
		_world.auto_travel.go_to(goal, 2.5)
		while _world.auto_travel._finder != null and not _world.auto_travel._finder.finished:
			await get_tree().physics_frame
		if _world.auto_travel._finder == null:
			print("  %s -> %s: sem caminho" % [from.round(), goal.round()])
			slow += 1
			continue
		var path := _world.auto_travel._finder.path.duplicate()
		var length := 0.0
		var bends := 0.0
		for k in range(1, path.size()):
			length += path[k].distance_to(path[k - 1])
			if k > 1:
				bends += absf((path[k] - path[k - 1]).angle_to(path[k - 1] - path[k - 2]))
		var time := 0.0
		var turned := 0.0
		var walls := 0
		var touched: Dictionary[Vector2, int] = {}
		var last := Vector2.ZERO
		while _world.auto_travel.active and time < 90.0:
			await get_tree().physics_frame
			time += 1.0 / 60.0
			var pace := Vector2(player.velocity.x, player.velocity.z)
			if pace.length() > 1.0:
				if last != Vector2.ZERO:
					turned += absf(pace.angle_to(last))
				last = pace
			if player.is_on_wall():
				walls += 1
				var spot := Vector2(player.global_position.x, player.global_position.z).round()
				touched[spot] = touched.get(spot, 0) + 1
		var best := length / player.ride_speed()
		var extra := rad_to_deg(turned - bends)
		total += time
		ideal += best
		if time > best * SLACK + SPARE or extra > EXTRA_TURN + length * 0.5:
			slow += 1
			print("  %s -> %s: %.0f m em %.1f s (ideal %.1f), %d° a mais, %d quadros na parede %s, sobrou %.1f m" % [from.round(), goal.round(), length, time, best, extra, walls, touched.keys().filter(func(spot: Vector2) -> bool: return touched[spot] > 12), Vector2(player.global_position.x, player.global_position.z).distance_to(goal)])
	print("  %s: %.0f s no total, ideal %.0f s" % [map_id, total, ideal])
	_check(slow == 0, "%s: nenhuma viagem com voltas ou paradas (%d)" % [map_id, slow])
