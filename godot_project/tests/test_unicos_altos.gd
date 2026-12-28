extends "res://tests/test_unicos.gd"
## Teste dos quatro itens únicos do nível 80, um por classe, contra alvos parados.
##   godot --headless --path godot_project res://tests/test_unicos_altos.tscn


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	OS.add_logger(_errors)
	Engine.physics_ticks_per_second = 60 * SPEED
	Engine.max_physics_steps_per_frame = 8 * SPEED
	Engine.time_scale = SPEED
	GraphicsQuality.settings_path = "user://teste_unicos_altos.cfg"
	SaveGame.path = "user://teste_unicos_altos_%d.save" % OS.get_process_id()
	await get_tree().process_frame
	get_tree().current_scene = null
	for step: Array in [["blade_vanguard", _test_gate], ["aether_arcanist", _test_minutes], ["sylvan_ranger", _test_sky], ["rune_gunblade", _test_boiler]]:
		await _enter(step[0])
		await (step[1] as Callable).call()
	DirAccess.remove_absolute(SaveGame.path)
	DirAccess.remove_absolute(GraphicsQuality.settings_path)
	_check(_errors.count == 0, "nenhum erro durante o teste (%d)" % _errors.count)
	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(mini(_failures, 1))


## Dano de uma skill em cada alvo depois de "frames" quadros.
func _measure(kind: String, aim: Vector3, foes: Array[Monster], frames: int) -> Array[float]:
	for foe in foes:
		foe.health.current = foe.health.maximum
	_cast(kind, aim)
	await _frames(frames)
	var lost: Array[float] = []
	for foe in foes:
		lost.append(_lost(foe))
	return lost


func _test_gate() -> void:
	_stand(Vector3.ZERO)
	var foes: Array[Monster] = [_dummy(Vector3(0, 0, -3.5)), _dummy(Vector3(0, 0, -7.0))]
	await _frames(3)
	var plain := await _measure("line_quake", foes[1].global_position, foes, 130)
	_wear("unq_last_gate_helm", 80)
	var going := await _measure("line_quake", foes[1].global_position, foes, 45)
	await _frames(85)
	_check(plain.min() > 0.0 and going.min() > 0.0, "a Fenda fere os dois alvos (%d e %d)" % plain)
	_check(_lost(foes[0]) > going[0] * 1.25 and _lost(foes[1]) > going[1] * 1.25, "Elmo do Último Portão: na volta fere de novo (%d para %d)" % [going[0], _lost(foes[0])])
	await _clear(foes)


func _test_minutes() -> void:
	var combat := _world.player.combat
	_stand(Vector3.ZERO)
	var foes: Array[Monster] = [_dummy(Vector3(0, 0, -4)), _dummy(Vector3(2.5, 0, -6)), _dummy(Vector3(-1.5, 0, -8))]
	await _frames(3)
	var other := combat.skills.find_custom(func(skill: Dictionary) -> bool: return skill["kind"] == "aoe_ground")
	for worn in 2:
		if worn == 1:
			_wear("unq_stolen_minutes", 80)
		combat.cooldowns[other] = 9.0
		var clock := combat.clock
		var lost := await _measure("chain", foes[0].global_position, foes, 60)
		var gained := 9.0 - combat.cooldowns[other] - (combat.clock - clock)
		if worn == 0:
			_check(lost.min() > 0.0 and absf(gained) < 0.05, "a Corrente passa pelos três sem mexer na recarga")
		else:
			_check(absf(gained - 1.0) < 0.05, "Luvas dos Minutos Roubados: dois saltos tiram %.2f s da recarga" % gained)
	await _clear(foes)


func _test_sky() -> void:
	_stand(Vector3.ZERO)
	var foes: Array[Monster] = [_dummy(Vector3(0, 0, -5)), _dummy(Vector3(7.0, 0, -5))]
	await _frames(3)
	var plain := await _measure("arrow_rain", foes[0].global_position, foes, 260)
	_check(plain[0] > 0.0 and plain[1] == 0.0, "a chuva fica parada e não alcança o segundo alvo")
	_wear("unq_patient_sky", 80)
	# O primeiro alvo some no meio da chuva, e ela anda até o outro.
	for foe in foes:
		foe.health.current = foe.health.maximum
	_cast("arrow_rain", foes[0].global_position)
	await _frames(70)
	_check(_lost(foes[0]) > 0.0, "a chuva começa no alvo")
	foes[0].queue_free()
	await _frames(230)
	_check(_lost(foes[1]) > 0.0, "Botas do Céu Paciente: a chuva anda até o próximo inimigo (%d)" % _lost(foes[1]))
	foes.remove_at(0)
	await _clear(foes)


func _test_boiler() -> void:
	_stand(Vector3.ZERO)
	var foes: Array[Monster] = [_dummy(Vector3(0, 0, -4)), _dummy(Vector3(7.5, 0, -4))]
	await _frames(3)
	var plain := await _measure("pressure_bomb", foes[0].global_position, foes, 150)
	_check(plain[0] > 0.0 and plain[1] == 0.0, "a bomba só pega o primeiro alvo")
	_wear("unq_restless_boiler", 80)
	var bounced := await _measure("pressure_bomb", foes[0].global_position, foes, 150)
	_check(bounced[0] > 0.0 and bounced[1] > 0.0, "Caldeira Inquieta: a bomba quica até o segundo (%d e %d)" % bounced)
	await _clear(foes)
