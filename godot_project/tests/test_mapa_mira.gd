extends Node
## Teste dos mapas com foto e ícones e da mira automática das skills. Execute na raiz do projeto:
##   godot --headless --path godot_project res://tests/test_mapa_mira.tscn
## Para uma parte só: acrescente "-- mapas" ou "-- mira".

class ErrorCounter extends Logger:
	var count := 0

	func _log_error(_function: String, file: String, _line: int, _code: String, _rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING and not file.contains("rendering/dummy"):
			count += 1


var _failures := 0
var _errors := ErrorCounter.new()
var _world: GameMap


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	process_mode = Node.PROCESS_MODE_ALWAYS
	OS.add_logger(_errors)
	GraphicsQuality.settings_path = "user://teste_mapa_mira.cfg"
	get_window().size = Vector2i(1152, 648)
	var parts := OS.get_cmdline_user_args()
	if parts.is_empty() or "mapas" in parts:
		for map_id: String in PlayerSession.MAPS:
			await _test_map(map_id)
	if parts.is_empty() or "mira" in parts:
		await _test_aim("aether_arcanist")
		await _test_aim("blade_vanguard")
	DirAccess.remove_absolute(GraphicsQuality.settings_path)
	_check(_errors.count == 0, "nenhum erro de script durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _open(map_id: String, class_id: String) -> void:
	PlayerSession.reset(class_id)
	_world = load(PlayerSession.MAPS[map_id]).instantiate()
	add_child(_world)
	await _seconds(0.4)


func _close() -> void:
	_world.queue_free()
	await get_tree().process_frame


func _test_map(map_id: String) -> void:
	await _open(map_id, "blade_vanguard")
	_check(_world.hud.minimap.is_ready(), "%s: tem a foto aérea" % map_id)
	_world._open_menu("map")
	await get_tree().process_frame
	await get_tree().process_frame
	var panel := _world._map_panel
	var view := panel.view
	var frame := Rect2(Vector2.ZERO, view.size)
	var places: Array = _world.map["npcs"] + _world.map["pois"] + _world.map["portals"]
	_check(places.all(func(place: Dictionary) -> bool: return frame.has_point(view.to_view(Vector2(place["pos"][0], place["pos"][2])))), "%s: pessoas, lugares e portais cabem no mapa grande" % map_id)
	_check(get_viewport().get_visible_rect().encloses(panel._frame.get_global_rect()), "%s: o mapa com a legenda cabe na tela %s" % [map_id, panel._frame.size])
	var markers := view.markers()
	var plain := markers.filter(func(marker: Array) -> bool: return marker[1] == "").size()
	_check(markers.size() > plain, "%s: %d com ícone próprio e %d pontos azuis" % [map_id, markers.size() - plain, plain])
	if _world.stash_spot != Vector2.INF:
		_check(markers.any(func(marker: Array) -> bool: return marker[2] == "Seu baú" and marker[1] == "stash"), "%s: o baú tem ícone" % map_id)
	var chest: CryptObject = _world.chests[0]
	_world.player.global_position = chest.global_position + Vector3(2, 0.3, 0)
	_check(view.markers().any(func(marker: Array) -> bool: return marker[1] == "chest"), "%s: baú de tesouro aparece de perto" % map_id)
	PlayerSession.opened.append(chest.id)
	_check(not view.markers().any(func(marker: Array) -> bool: return marker[1] == "chest" and marker[0].distance_to(Vector2(chest.global_position.x, chest.global_position.z)) < 0.1), "%s: e some depois de aberto" % map_id)
	panel.close()
	if map_id == "crypt_of_embers":
		_world.hud.track_boss((_world as CryptOfEmbers).boss)
		for shows_fps: bool in [false, true]:
			GraphicsQuality.set_option("show_fps", shows_fps)
			await get_tree().process_frame
			await get_tree().process_frame
			var box := _world.hud._boss_box.get_global_rect()
			_check(box.position.y < 32.0 and box.end.y < 100.0, "nome e vida do chefe no topo da tela: %s" % box)
			_check(not box.intersects(_world.hud.portrait.get_global_rect()) and not box.intersects(_world.hud.minimap.get_global_rect()), "sem cobrir o retrato nem o minimapa")
	await _close()


func _spawn(offset: Vector2) -> Monster:
	var monster: Monster = MonsterSpawner.MONSTER_SCENE.instantiate()
	var here := _world.player.global_position
	monster.setup("corrupted_treant", here, 60.0)
	monster.position = _world.ground_point([here.x + offset.x, 0, here.z + offset.y])
	_world.add_child(monster)
	return monster


func _test_aim(class_id: String) -> void:
	await _open("valen_bastion", class_id)
	var player := _world.player
	var combat := player.combat
	player.global_position = _world.ground_point([60, 0, -70]) + Vector3.UP * 0.2
	await _seconds(0.3)
	for monster: Monster in get_tree().get_nodes_in_group("monsters"):
		monster.remove_from_group("monsters")
	_check(combat.nearest_visible() == null, "%s: sem monstro por perto, não há alvo" % class_id)
	var near := _spawn(Vector2(9.5, 0))
	var far := _spawn(Vector2(-12.0, 0))
	await _seconds(0.3)
	_check(combat.auto_target == near and combat._target_mark.visible, "%s: a marca fica no mais próximo" % class_id)
	GraphicsQuality.set_option("auto_aim", false)
	_check(combat.nearest_visible() == null, "%s: desligar a opção devolve a mira ao mouse" % class_id)
	GraphicsQuality.set_option("auto_aim", true)
	player.health.maximum = 99999.0
	player.health.current = 99999.0
	combat.add_fury(100.0)
	var before := near.health.current
	var far_before := far.health.current
	# Meteoros alcançam dali mesmo; o Corte Giratório precisa que o herói chegue perto.
	var index := 1 if class_id == "aether_arcanist" else 0
	combat.use_skill(index)
	var walks := _world.auto_travel.active
	for i in 60:
		await _seconds(0.1)
		if near.health.current < before:
			break
	_check(near.health.current < before, "%s: %s acerta o mais próximo com o mouse em outro lugar" % [class_id, combat.skills[index]["name"]])
	_check(is_equal_approx(far.health.current, far_before), "%s: e não o mais distante" % class_id)
	_check(walks == (class_id == "blade_vanguard"), "%s: só anda até o alvo quando a skill é de perto" % class_id)
	if class_id == "aether_arcanist":
		await _seconds(0.8)
		var from := player.global_position
		Input.action_press("move_left")
		await _seconds(0.3)
		var way := player.velocity.normalized()
		from = player.global_position
		combat.use_skill(2)
		var jump := player.global_position - from
		Input.action_release("move_left")
		_check(jump.length() > 2.0 and jump.normalized().dot(way) > 0.95, "Passo Etéreo foge para onde o herói anda (%.1f m)" % jump.length())
	await _close()


func _seconds(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _check(passed: bool, text: String) -> void:
	print("[%s] %s" % ["OK" if passed else "FALHA", text])
	if not passed:
		_failures += 1
