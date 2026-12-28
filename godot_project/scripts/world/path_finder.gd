class_name PathFinder
extends RefCounted
## Caminho a pé entre dois pontos do mapa: A* em uma grade de 1 m, conferindo os obstáculos só onde passa.
## A busca é dividida entre quadros para não travar o jogo.

const CELL := 1.0
const BODY_RADIUS := 0.55
## Conferência rente ao chão: muretas e degraus baixos, que o corpo acima não toca, também seguram o herói.
const FOOT_RADIUS := 0.42
const FOOT_HEIGHT := 0.57
## Distância mínima até um personagem parado.
const NPC_GAP := 1.1
## Mundo e objetos.
const MASK := 1 | 16
## Desnível máximo entre duas células vizinhas.
const MAX_STEP := 0.7
## Inclinação máxima medida em volta da célula; acima dela o herói escorrega.
const MAX_SLOPE := 0.8
## Cada metro de subida ou descida pesa como estes metros a mais: o caminho prefere trilhas a encostas.
const CLIMB_COST := 2.5
## Desnível por metro a partir do qual o caminho não é encurtado em linha reta.
const GENTLE_STEP := 0.3
## Acima de 1 a busca abre menos células, em troca de um caminho um pouco mais longo.
const EAGERNESS := 2.0
## Peso de passar encostado em um obstáculo: havendo espaço, o caminho abre a curva.
const EDGE_COST := 1.2
const MAX_CELLS := 60000
const NEIGHBORS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]

## Células abertas antes de desistir.
var max_cells := MAX_CELLS
var finished := false
## Verdadeiro se o caminho chega ao destino; falso se vai só até o ponto alcançável mais próximo.
var reached := false
var path: PackedVector2Array = []

var _map: GameMap
var _space: PhysicsDirectSpaceState3D
var _query := PhysicsShapeQueryParameters3D.new()
var _foot := PhysicsShapeQueryParameters3D.new()
var _goal: Vector2i
var _goal_radius := 0.0
var _goal_point: Vector2
var _nearest: Vector2i
var _nearest_distance := INF
var _walkable: Dictionary[Vector2i, bool] = {}
var _heights: Dictionary[Vector2i, float] = {}
var _cost: Dictionary[Vector2i, float] = {}
var _from: Dictionary[Vector2i, Vector2i] = {}
var _closed: Dictionary[Vector2i, bool] = {}
## Fila de prioridade binária: [prioridade, célula].
var _heap: Array[Array] = []
## Pontos entre as células, conferidos a cada meio metro ao encurtar o caminho.
var _clear: Dictionary[Vector2i, bool] = {}
## Células do caminho achado, do começo ao fim, enquanto ele é encurtado.
var _cells: Array[Vector2i] = []
var _anchor := 0
var _ahead := 2


## "blocked": células onde o herói já ficou preso.
func _init(map: GameMap, from: Vector2, to: Vector2, goal_radius: float, blocked: Array[Vector2i] = []) -> void:
	for cell in blocked:
		_walkable[cell] = false
	_map = map
	_space = map.get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = BODY_RADIUS
	_query.shape = shape
	_query.collision_mask = MASK
	_query.exclude = [map.player.get_rid()]
	var foot := SphereShape3D.new()
	foot.radius = FOOT_RADIUS
	_foot.shape = foot
	_foot.collision_mask = MASK
	_foot.exclude = _query.exclude
	_goal = cell_of(to)
	_goal_point = to
	_goal_radius = goal_radius
	# Os personagens com serviço ficam parados: o caminho passa em volta deles, e não por cima.
	for npc: Node3D in map.npcs.values():
		var place := Vector2(npc.global_position.x, npc.global_position.z)
		if place.distance_to(to) < 1.5 and goal_radius < 1.5:
			continue
		var middle := cell_of(place)
		for x in range(-1, 2):
			for y in range(-1, 2):
				if (Vector2(middle + Vector2i(x, y)) * CELL).distance_to(place) < NPC_GAP:
					_walkable[middle + Vector2i(x, y)] = false
	var start := cell_of(from)
	_walkable[start] = true
	_cost[start] = 0.0
	_nearest = start
	_push(_estimate(start), start)


static func cell_of(point: Vector2) -> Vector2i:
	return Vector2i((point / CELL).round())


## Avança a busca por no máximo "budget" microssegundos.
func advance(budget: int) -> void:
	var limit := Time.get_ticks_usec() + budget
	while not finished and Time.get_ticks_usec() < limit:
		if not _cells.is_empty():
			_shorten()
			continue
		if _heap.is_empty() or _closed.size() > max_cells:
			_trace(_nearest)
			continue
		var cell: Vector2i = _pop()
		if _closed.has(cell):
			continue
		_closed[cell] = true
		var distance := (Vector2(cell) * CELL).distance_to(_goal_point)
		if distance < _nearest_distance:
			_nearest_distance = distance
			_nearest = cell
		if distance <= maxf(_goal_radius, CELL * 0.75):
			reached = true
			_trace(cell)
			continue
		_open_neighbors(cell)


func _open_neighbors(cell: Vector2i) -> void:
	for step in NEIGHBORS:
		var next := cell + step
		if _closed.has(next) or not _can_step(cell, next):
			continue
		# Na diagonal, os dois lados precisam estar livres para não raspar em quinas.
		if step.x != 0 and step.y != 0 and not (is_walkable(cell + Vector2i(step.x, 0)) and is_walkable(cell + Vector2i(0, step.y))):
			continue
		var cost: float = _cost[cell] + (Vector2(step) * CELL).length() + absf(_height(cell) - _height(next)) * CLIMB_COST
		if _is_edge(next):
			cost += EDGE_COST
		if cost < _cost.get(next, INF):
			_cost[next] = cost
			_from[next] = cell
			_push(cost + _estimate(next) * EAGERNESS, next)


func _can_step(from: Vector2i, to: Vector2i) -> bool:
	return is_walkable(to) and absf(_height(from) - _height(to)) < MAX_STEP * (Vector2(to - from).length())


func is_walkable(cell: Vector2i) -> bool:
	if not _walkable.has(cell):
		var point := Vector2(cell) * CELL
		var free := _map.has_floor(point) and _map.is_path(point)
		if free:
			var slope := Vector2(_ground(point + Vector2(0.5, 0)) - _ground(point - Vector2(0.5, 0)), _ground(point + Vector2(0, 0.5)) - _ground(point - Vector2(0, 0.5)))
			free = slope.length() < MAX_SLOPE
		if free:
			free = _fits(Vector3(point.x, _height(cell), point.y))
		_walkable[cell] = free
	return _walkable[cell]


func _fits(ground: Vector3) -> bool:
	_query.transform.origin = ground + Vector3.UP * 1.05
	_foot.transform.origin = ground + Vector3.UP * FOOT_HEIGHT
	return _space.intersect_shape(_query, 1).is_empty() and _space.intersect_shape(_foot, 1).is_empty()


func _is_edge(cell: Vector2i) -> bool:
	for i in 4:
		if not is_walkable(cell + NEIGHBORS[i]):
			return true
	return false


## Dá para ir reto entre dois pontos quaisquer, sem raspar em nada.
func is_open_way(from: Vector2, to: Vector2) -> bool:
	var steps := ceili(minf(from.distance_to(to), 6.0) * 2.0)
	var way := (to - from).limit_length(6.0)
	for i in range(1, steps + 1):
		if not _is_clear(from + way * i / steps):
			return false
	return true


## O corpo passa por este ponto qualquer, e não só pelos centros das células.
func _is_clear(point: Vector2) -> bool:
	var key := Vector2i((point * 2.0).round())
	if not _clear.has(key):
		var place := Vector2(key) / 2.0
		_clear[key] = _walkable.get(cell_of(place / CELL), true) and _map.has_floor(place) and _fits(Vector3(place.x, _ground(place), place.y))
	return _clear[key]


func _height(cell: Vector2i) -> float:
	if not _heights.has(cell):
		_heights[cell] = _ground(Vector2(cell) * CELL)
	return _heights[cell]


func _ground(point: Vector2) -> float:
	return _map.ground_point([point.x, 0.0, point.y]).y


func _estimate(cell: Vector2i) -> float:
	return (Vector2(cell) * CELL).distance_to(_goal_point)


func _trace(cell: Vector2i) -> void:
	_cells = [cell]
	while _from.has(_cells[-1]):
		_cells.append(_from[_cells[-1]])
	_cells.reverse()
	path.append(Vector2(_cells[0]) * CELL)


## Tira, um passo por vez, os pontos intermediários onde dá para ir reto.
func _shorten() -> void:
	if _ahead < _cells.size():
		if not _is_straight(_cells[_anchor], _cells[_ahead]):
			_anchor = _ahead - 1
			path.append(Vector2(_cells[_anchor]) * CELL)
		_ahead += 1
		return
	path.append(Vector2(_cells[-1]) * CELL)
	finished = true


func _is_straight(from: Vector2i, to: Vector2i) -> bool:
	var length := Vector2(to - from).length()
	var previous := from
	for i in range(1, ceili(length * 2.0) + 1):
		var cell := Vector2i(Vector2(from).lerp(Vector2(to), i / ceilf(length * 2.0)).round())
		if cell != previous and (not _can_step(previous, cell) or absf(_height(previous) - _height(cell)) > GENTLE_STEP * Vector2(cell - previous).length()):
			return false
		previous = cell
	for i in range(1, ceili(length * 2.0)):
		if not _is_clear(Vector2(from).lerp(Vector2(to), i / ceilf(length * 2.0)) * CELL):
			return false
	return true


func _push(priority: float, cell: Vector2i) -> void:
	var index := _heap.size()
	_heap.append([priority, cell])
	while index > 0:
		var parent := (index - 1) >> 1
		if _heap[parent][0] <= _heap[index][0]:
			break
		var swap := _heap[parent]
		_heap[parent] = _heap[index]
		_heap[index] = swap
		index = parent


func _pop() -> Vector2i:
	var top: Vector2i = _heap[0][1]
	var last: Array = _heap.pop_back()
	if _heap.is_empty():
		return top
	_heap[0] = last
	var index := 0
	while true:
		var child := index * 2 + 1
		if child >= _heap.size():
			break
		if child + 1 < _heap.size() and _heap[child + 1][0] < _heap[child][0]:
			child += 1
		if _heap[index][0] <= _heap[child][0]:
			break
		var swap := _heap[child]
		_heap[child] = _heap[index]
		_heap[index] = swap
		index = child
	return top
