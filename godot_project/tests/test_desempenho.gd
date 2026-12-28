extends "res://tests/test_aventuras.gd"
## Teste do que segura os quadros por segundo: resolução automática, luzes acesas, céu, texturas e busca do caminho.
##   godot --headless --path godot_project res://tests/test_desempenho.tscn

const GOAL := 1000.0 / 60.0
const HEAVY_FOLDERS: PackedStringArray = [
	"res://assets/characters/quaternius", "res://assets/environment/future", "res://assets/textures/superficies",
	"res://assets/monsters", "res://assets/monsters/robos", "res://assets/terrain",
]


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	OS.add_logger(_errors)
	GraphicsQuality.settings_path = "user://teste_desempenho.cfg"
	SaveGame.path = "user://teste_desempenho_%d.save" % OS.get_process_id()
	get_window().size = Vector2i(1152, 648)
	await get_tree().process_frame
	# Os efeitos que nascem com o mapa precisam de uma cena em uso.
	var stage := Node.new()
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	_test_scale()
	_test_textures()
	for map: String in ["tomorrow_ruins", "ithravel_castle"]:
		await _test_lamps(map)
	DirAccess.remove_absolute(GraphicsQuality.settings_path)
	_check(_errors.count == 0, "nenhum erro durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(mini(_failures, 1))


func _test_scale() -> void:
	print("--- Resolução automática")
	_check(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "mobile", "o jogo usa o renderizador leve")
	for profile: GraphicsQuality.Profile in GraphicsQuality.PRESETS:
		_check(GraphicsQuality.PRESETS[profile]["auto_scale"], "ligada no perfil %s" % GraphicsQuality.NAMES[profile])
	_check(GraphicsQuality.next_scale(0.7, 0.7, 18.5, 16.0, GOAL) == 0.65, "quadro atrasado por causa da placa desce um passo")
	_check(GraphicsQuality.next_scale(0.7, 0.7, 30.0, 28.0, GOAL) == 0.6, "muito atrasado desce dois")
	_check(GraphicsQuality.next_scale(0.7, 0.7, 30.0, 6.0, GOAL) == 0.7, "atraso que não é da placa não tira nitidez")
	_check(GraphicsQuality.next_scale(0.5, 0.7, 30.0, 28.0, GOAL) == 0.5, "nunca passa do piso")
	_check(GraphicsQuality.next_scale(0.55, 0.7, GOAL, 8.0, GOAL) == 0.6, "com folga, sobe de novo")
	_check(GraphicsQuality.next_scale(0.55, 0.7, GOAL, 13.0, GOAL) == 0.55, "sem folga, fica onde está")
	_check(GraphicsQuality.next_scale(0.7, 0.7, GOAL, 3.0, GOAL) == 0.7, "nunca passa da escolha do jogador")
	GraphicsQuality.set_option("scale", 0.85)
	_check(is_equal_approx(GraphicsQuality.live_scale, 0.85) and is_equal_approx(get_tree().root.scaling_3d_scale, 0.85), "escolher uma resolução vale na hora")
	GraphicsQuality.set_option("fps_limit", 30)
	_check(is_equal_approx(GraphicsQuality.frame_goal(), 1000.0 / 30.0), "o limite de quadros muda o alvo")
	GraphicsQuality.set_option("fps_limit", 0)


func _test_textures() -> void:
	print("--- Texturas")
	var raw := PackedStringArray()
	var count := 0
	for folder in HEAVY_FOLDERS:
		for file in DirAccess.get_files_at(folder):
			if not file.ends_with(".import"):
				continue
			var config := ConfigFile.new()
			config.load(folder.path_join(file))
			if config.get_value("remap", "importer", "") != "texture":
				continue
			count += 1
			if config.get_value("params", "compress/mode") != 2 or not config.get_value("params", "mipmaps/generate"):
				raw.append(file)
	_check(count > 40 and raw.is_empty(), "%d texturas do cenário comprimidas e com versões menores %s" % [count, raw])


func _test_lamps(map: String) -> void:
	print("--- Luzes em %s" % map)
	if _world != null:
		_world.free()
	PlayerSession.reset("blade_vanguard")
	# Sem o Sineiro na praça, seja qual for a hora em que o teste roda.
	BellClock.mark_beaten()
	_world = load(PlayerSession.MAPS[map]).instantiate()
	get_tree().root.add_child(_world)
	await _seconds(1.5)
	var keeper := _world.lamps
	var player := _world.player
	player.set_physics_process(false)
	var total := keeper._lamps.size()
	_check(total > 60, "o mapa tem muitas luzes (%d)" % total)
	var most := 0
	var dark := 0
	for i in range(0, total, 7):
		player.global_position = keeper._spots[i] - Vector3(0, 1.5, 0)
		keeper.refresh()
		most = maxi(most, keeper.lit_count())
		if not keeper._lit.has(keeper._lamps[i]) and keeper._lamps[i].is_visible_in_tree():
			dark += 1
	_check(most > 1 and most < LampKeeper.LIMIT, "nunca acende mais que as vagas (%d)" % most)
	_check(dark == 0, "a luz ao lado do herói está sempre acesa")
	var before := keeper._others.size()
	var extra: Array[OmniLight3D] = []
	for i in 12:
		var flash := OmniLight3D.new()
		_world.add_child(flash)
		flash.global_position = player.global_position
		extra.append(flash)
	await _frames(2)
	keeper.refresh()
	_check(keeper.lit_count() <= LampKeeper.LEAST, "os golpes tomam a vez dos lampiões, até sobrarem %d" % LampKeeper.LEAST)
	for flash in extra:
		flash.free()
	keeper.refresh()
	_check(keeper._others.size() == before, "luz que sumiu sai da conta")
	var sun: DirectionalLight3D = _world.find_children("*", "DirectionalLight3D", true, false)[0]
	_check(sun.sky_mode == DirectionalLight3D.SKY_MODE_LIGHT_ONLY, "a cor do sol não refaz o céu")
	if _world.terrain != null:
		var environment: Environment = _world.get_node("WorldEnvironment").environment
		environment.ambient_light_color = Color(0.5, 0.2, 0.1)
		keeper._share_ambient()
		var wanted := Color(0.5, 0.2, 0.1).srgb_to_linear() * environment.ambient_light_energy
		_check(keeper._ambient.is_equal_approx(Vector3(wanted.r, wanted.g, wanted.b)), "o chão acompanha a luz ambiente")
	player.set_physics_process(true)
	await _seconds(0.5)
