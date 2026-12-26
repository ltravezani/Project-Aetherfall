extends Node
## Teste automático do Sprint 1. Execute na raiz do projeto:
##   godot --headless --path godot_project --import   (só na primeira vez)
##   godot --headless --path godot_project res://tests/test_sprint1.tscn

const WORLD := preload("res://scenes/world/valen_bastion.tscn")

var _failures := 0


func _ready() -> void:
	MonsterSpawner.elite_chance = 0.0
	var world := WORLD.instantiate()
	add_child(world)
	var player: Player = world.get_node("Player")
	await _frames(30)

	_check(GameDatabase.maps.size() == 5, "GameDatabase carrega os 5 mapas")
	_check(player.is_on_floor(), "jogador apoiado no chão")

	var character := player.character
	_check(character.skeleton.get_bone_count() == 65, "esqueleto do personagem montado")
	_check(character.animation_player.current_animation == "Idle", "animação parado")
	_check(ClassDB.class_exists("Terrain3D"), "addon Terrain3D carregado")

	var start := player.global_position
	Input.action_press("move_right")
	await _frames(60)
	_check(character.animation_player.current_animation == "Jog_Fwd", "animação correndo")
	var moved := player.global_position - start
	_check(moved.x > 5.0 and absf(moved.z) < 0.1, "D move para a direita (%.1f m em 1 s)" % moved.x)
	Input.action_release("move_right")
	await _frames(30)
	_check(player.velocity.length() < 0.1, "jogador para ao soltar a tecla")

	start = player.global_position
	_check(player.try_dash(Vector3.BACK), "dash inicia")
	_check(player.is_invulnerable, "invulnerável durante o dash")
	await _frames(3)
	_check(character.animation_player.current_animation == "Roll", "animação de rolamento no dash")
	_check(not player.try_dash(Vector3.BACK), "recarga impede dash repetido")
	await _frames(30)
	_check(player.global_position.z - start.z > 3.0, "dash desloca o jogador")
	_check(not player.is_invulnerable, "invulnerabilidade termina")
	await _frames(40)
	_check(player.try_dash(Vector3.BACK), "dash volta após a recarga")
	await _frames(30)

	player.global_position = Vector3(0.0, 0.1, 5.0)
	player.velocity = Vector3.ZERO
	Input.action_press("move_forward")
	await _frames(90)
	Input.action_release("move_forward")
	_check(player.global_position.z > 0.8, "obelisco bloqueia a passagem")

	var rig := player.camera_rig
	rig.zoom(-100.0)
	_check(is_equal_approx(rig.target_distance, rig.min_distance), "zoom respeita o mínimo")
	rig.zoom(100.0)
	_check(is_equal_approx(rig.target_distance, rig.max_distance), "zoom respeita o máximo")

	print("RESULTADO: %s" % ("PASS" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	print("[%s] %s" % ["OK" if condition else "FALHA", description])
	if not condition:
		_failures += 1
