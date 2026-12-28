extends Node
## Teste automático da varredura visual: terreno, tela de viagem, contorno do herói, portais e piso da Cripta.
##   godot --headless --path godot_project res://tests/test_varredura.tscn

var _failures := 0


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	process_mode = Node.PROCESS_MODE_ALWAYS
	var tree := get_tree()
	await tree.process_frame
	tree.current_scene = null
	for id: String in PlayerSession.MAPS:
		PlayerSession.travel("", id)
		var screen := LoadingScreen._current
		PlayerSession.travel("", "crypt_of_embers")
		_check(screen != null and LoadingScreen._current == screen, "%s: só uma viagem por vez" % id)
		await tree.scene_changed
		var map := tree.current_scene as GameMap
		_check(map != null and map.map_id == id, "  chega ao mapa pedido")
		_check(not tree.paused, "  o jogo volta a andar")
		await tree.create_timer(1.5).timeout
		_check(LoadingScreen._current == null and not is_instance_valid(screen), "  a tela de viagem sai")
		_check(map.player.is_on_floor(), "  herói pisa no chão")
		var meshes := map.player.character.skeleton.find_children("*", "MeshInstance3D", true, false)
		_check(not meshes.is_empty() and meshes.all(func(mesh: MeshInstance3D) -> bool: return mesh.material_overlay != null), "  contorno do herói atrás de obstáculos")
		_check(map.portals.values().all(func(portal: MapPortal) -> bool:
			# O caminho dos elfos tem forma própria; os outros portais são máquinas.
			var is_elven := "ysmerel_realm" in [id, portal.to_map]
			return (portal._elven != null) == is_elven and portal._gears.size() == (0 if is_elven else 3)), "  portais com engrenagens, e os dos elfos com o arco vivo")
		if map.terrain != null:
			_check_terrain(map)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	tree.quit(_failures)


## A colisão tem de seguir a altura do terreno em pontos exatos da malha.
func _check_terrain(map: GameMap) -> void:
	var space := map.get_world_3d().direct_space_state
	var floor_body := map.get_node("TerrainFloor") as StaticBody3D
	var skip: Array[RID] = []
	for body: CollisionObject3D in map.find_children("*", "CollisionObject3D", true, false):
		if body != floor_body:
			skip.append(body.get_rid())
	var worst := 0.0
	for x in range(-200, 201, 20):
		for z in range(-200, 201, 20):
			var query := PhysicsRayQueryParameters3D.create(Vector3(x, 400, z), Vector3(x, -60, z), 1, skip)
			var hit := space.intersect_ray(query)
			var height := map.terrain.data.get_height(Vector3(x, 0, z))
			worst = maxf(worst, absf(hit["position"].y - height) if not hit.is_empty() else 999.0)
	_check(worst < 0.05, "  chão sólido na altura do terreno (diferença %.3f m)" % worst)


func _check(passed: bool, what: String) -> void:
	print("[%s] %s" % ["OK" if passed else "FALHA", what])
	if not passed:
		_failures += 1
