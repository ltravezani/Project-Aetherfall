class_name AutoTravel
extends Node
## Leva o jogador a pé até um ponto do mapa. Mover-se, atacar, usar o dash ou abrir um menu cancela.
## Com "through_actions", como ao andar com o botão direito, golpes e magias não interrompem a caminhada.

signal arrived
signal canceled

## Tempo de busca do caminho por quadro, em microssegundos.
const SEARCH_BUDGET := 3000
## Com o herói parado à espera do caminho, a busca pode gastar mais.
const STILL_BUDGET := 9000
## Quanto a viagem espera o golpe ou a esquiva que já estava em curso quando ela foi pedida.
const SETTLE_TIME := 1.2
const STUCK_TIME := 0.8
const MAX_RETRIES := 4
## Viagens mais longas do que isto, em metros, começam montadas.
const RIDE_DISTANCE := 35.0

var active := false
var through_actions := false

var _map: GameMap
var _player: Player
var _target: Vector2
## Distância do alvo em que o jogador para.
var _stop_distance := 1.0
## Alvo que se move (um monstro); fica nulo para pontos fixos.
var _follow: Node3D
var _finder: PathFinder
var _next := 0
var _checked_position := Vector2.ZERO
var _since_check := 0.0
var _retries := 0
## Onde o herói ficou preso nesta viagem, e a distância que faltava na última vez.
var _blocked: Array[Vector2i] = []
var _best_left := INF
## Um salto ou teleporte tirou o herói do caminho.
var _moved_away := false
var _last_place := Vector2.ZERO
## Segundos em que o golpe ou a esquiva de antes do pedido ainda não cancela a viagem.
var _settling := 0.0


func setup(map: GameMap) -> void:
	_map = map
	_player = map.player


func go_to(target: Vector2, stop_distance: float, follow: Node3D = null, keep_through_actions := false) -> void:
	through_actions = keep_through_actions
	_target = target
	_stop_distance = stop_distance
	_follow = follow
	_retries = 0
	_blocked.clear()
	_best_left = INF
	active = true
	_settling = SETTLE_TIME if _is_occupied() else 0.0
	_moved_away = false
	_last_place = _position()
	if GraphicsQuality.options["auto_mount"] and Inventory.mount != "" and _player.can_ride and _player.mount == null \
			and _last_place.distance_to(target) > RIDE_DISTANCE and _player.combat.is_calm(Player.RIDE_CALM):
		_player.ride()
	_search()


func stop() -> void:
	if not active:
		return
	_end()
	canceled.emit()


func _is_occupied() -> bool:
	return _player.combat.busy_left > 0.0 or _player.is_invulnerable


## Falso se o caminho só foi até o ponto alcançável mais próximo, como diante de uma porta fechada.
func has_reached() -> bool:
	return _position().distance_to(_target) <= _stop_distance + 3.0


## Um golpe comum para quem só clicou no chão e soltou; com o botão ainda apertado, ou em uma magia, ele segue.
func _is_interrupted() -> bool:
	return _player.combat.busy_left > 0.0 and not (through_actions and (Input.is_action_pressed("walk_to") or not _player.combat.is_basic_attack))


func _end() -> void:
	active = false
	_finder = null
	_follow = null
	_player.auto_direction = Vector3.ZERO


## Durante a busca, o jogador segue na direção em que já ia.
func _search() -> void:
	_finder = PathFinder.new(_map, _position(), _target, _stop_distance, _blocked)
	_next = 1
	_since_check = 0.0
	_checked_position = _position()


func _position() -> Vector2:
	return Vector2(_player.global_position.x, _player.global_position.z)


func _physics_process(delta: float) -> void:
	if not active:
		return
	if not _player.input_enabled or _player.health.is_dead() or _player.is_moving_by_hand():
		stop()
		return
	_settling = maxf(0.0, _settling - delta) if _is_occupied() else 0.0
	if _settling <= 0.0 and (_player.is_invulnerable or _is_interrupted()):
		stop()
		return
	var place := _position()
	_moved_away = _moved_away or _player.is_leaping() or place.distance_to(_last_place) > 2.0
	_last_place = place
	if _moved_away and not _player.is_leaping():
		_moved_away = false
		_search()
	if not _finder.finished:
		_finder.advance(SEARCH_BUDGET if _player.auto_direction != Vector3.ZERO else STILL_BUDGET)
		return
	if _follow != null and is_instance_valid(_follow):
		_target = Vector2(_follow.global_position.x, _follow.global_position.z)
	var here := _position()
	if here.distance_to(_target) <= _stop_distance:
		_end()
		arrived.emit()
		return
	while _next < _finder.path.size() and here.distance_to(_finder.path[_next]) < 0.7:
		_next += 1
	if _next >= _finder.path.size():
		# O alvo andou, ou o caminho só vai até perto dele.
		if _follow != null and _finder.reached and _retries < MAX_RETRIES:
			_retries += 1
			_search()
		else:
			_end()
			arrived.emit()
		return
	var direction := (_finder.path[_next] - here).normalized()
	_player.auto_direction = Vector3(direction.x, 0.0, direction.y)
	_since_check += delta
	if _since_check > STUCK_TIME:
		if here.distance_to(_checked_position) < 1.0:
			# Quem avançou desde a última parada ganha novas tentativas.
			if here.distance_to(_target) < _best_left - 5.0:
				_best_left = here.distance_to(_target)
				_retries = 0
			_retries += 1
			_block_ahead(here, direction)
			if _retries > MAX_RETRIES:
				stop()
				return
			_search()
			return
		_since_check = 0.0
		_checked_position = here


## O que segura o herói vira obstáculo na próxima busca: um personagem inteiro, ou só a célula à frente.
func _block_ahead(here: Vector2, direction: Vector2) -> void:
	var center := here + direction * 0.9
	var reach := 0.1
	for i in _player.get_slide_collision_count():
		var other := _player.get_slide_collision(i).get_collider() as CollisionObject3D
		if other != null and other.collision_layer & 8:
			center = Vector2(other.global_position.x, other.global_position.z)
			reach = 1.5
	var middle := PathFinder.cell_of(center)
	for x in range(-2, 3):
		for y in range(-2, 3):
			var cell := middle + Vector2i(x, y)
			if cell == middle or (Vector2(cell) * PathFinder.CELL).distance_to(center) < reach:
				_blocked.append(cell)
