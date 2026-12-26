class_name TownRecall
extends Node
## Volta à cidade mais próxima (tecla T): o herói se concentra por alguns segundos e some em um redemoinho.
## Andar, lutar, esquivar ou levar um golpe interrompe.

const TIME := 3.0
const TONE := Color("#7fd8ff")

var left := 0.0

var _map: GameMap
var _player: Player
var _rune: MeshInstance3D
var _until_spark := 0.0
var _shown := 0


func setup(map: GameMap) -> void:
	_map = map
	_player = map.player
	_player.health.damaged.connect(func(_amount: int, _critical: bool, _source: Node3D) -> void: cancel("Retorno interrompido pelo golpe"))


func is_active() -> bool:
	return left > 0.0


func toggle() -> void:
	if is_active():
		cancel("Retorno cancelado")
		return
	if not _player.is_on_floor() or not _player.combat.is_calm(0.0):
		_map.hud.show_notice("Termine o golpe para voltar à cidade")
		return
	_map.auto_travel.stop()
	_player.dismount()
	left = TIME
	_shown = 0
	_until_spark = 0.0
	_rune = SkillFx.mark(_player, _player.global_position, "rune", 1.7, TONE, TIME + 0.4, 0.5)
	_map.hud.show_notice("Voltando para %s. Fique parado" % GameDatabase.get_map_by_id(destination())["name"], UiStyle.GOOD)
	Sfx.play("shield", _player, -10.0)


func cancel(reason: String) -> void:
	if not is_active():
		return
	left = 0.0
	if is_instance_valid(_rune):
		_rune.queue_free()
	_map.hud.show_notice(reason)


## A própria cidade, para quem já está em uma. Nas masmorras, a do portal aberto mais perto do herói.
func destination() -> String:
	if _map.is_town():
		return _map.map_id
	var best := PlayerSession.HOME
	var nearest := INF
	for portal: MapPortal in _map.portals.values():
		var distance := portal.global_position.distance_to(_player.global_position)
		if portal.is_open() and portal.to_map in PlayerSession.TOWNS and distance < nearest:
			nearest = distance
			best = portal.to_map
	return best


func _physics_process(delta: float) -> void:
	if not is_active():
		return
	if _player.health.is_dead() or not _player.input_enabled:
		cancel("Retorno cancelado")
		return
	if _player.is_moving_by_hand() or _map.auto_travel.active or _player.is_invulnerable or _player.combat.busy_left > 0.0:
		cancel("Retorno cancelado: é preciso ficar parado")
		return
	left -= delta
	_until_spark -= delta
	if _until_spark <= 0.0:
		_until_spark = 0.45
		SkillFx.flip(_player, _player.global_position + Vector3.UP * 1.0, "charge", TONE, 3.4)
		SkillFx.burst(_player, _player.global_position + Vector3.UP * 0.1, "star", TONE, 6, 0.8, Vector3.UP, 12.0, 1.1)
	if ceili(left) != _shown and left > 0.0:
		_shown = ceili(left)
		Vfx.floating_text(_player, _player.global_position + Vector3.UP * 2.3, str(_shown), TONE, 1.3)
	if left <= 0.0:
		left = 0.0
		_arrive()


func _arrive() -> void:
	var town := destination()
	Sfx.play("dash", _player, -6.0)
	if town != _map.map_id:
		_player.input_enabled = false
		PlayerSession.recall(_map.map_id, town)
		return
	SkillFx.flip(_player, _player.global_position, "vortex", Color(TONE, 0.5), 5.0, true)
	_player.velocity = Vector3.ZERO
	_player.global_position = _map.ground_point([_map.spawn_point.x, 0.0, _map.spawn_point.z]) + Vector3.UP * 0.2
	_player.reset_physics_interpolation()
	_player.camera_rig.snap()
	SkillFx.flip(_player, _player.global_position, "vortex", Color(TONE, 0.5), 5.0, true)
	SkillFx.dust_ring(_player, _player.global_position, 1.0, 10)
