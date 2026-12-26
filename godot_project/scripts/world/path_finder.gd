class_name PathFinder
extends RefCounted
## Caminho a pé entre dois pontos do mapa: A* em uma grade de 1 m, conferindo os obstáculos só onde passa.
## A busca é dividida entre quadros para não travar o jogo.

const CELL := 1.0
const BODY_RADIUS := 0.55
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
	_goal = cell_of(to)
	_goal_point = to
	_goal_radius = goal_radius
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
		if _heap.is_empty() or _closed.size() > max_cells:
			_finish(_nearest)
			return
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
			_finish(cell)
			return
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
		if cost < _cost.get(next, INF):
			_cost[next] = cost
			_from[next] = cell
			_push(cost + _estimate(next) * EAGERNESS, next)


func _can_step(from: Vector2i, to: Vector2i) -> bool:
	return is_walkable(to) and absf(_height(from) - _height(to)) < MAX_STEP * (Vector2(to - from).length())


func is_walkable(cell: Vector2i) -> bool:
	if not _walkable.has(cell):
		var point := Vector2(cell) * CELL
		var free := _map.has_floor(point)
		if free:
			var slope := Vector2(_ground(point + Vector2(0.5, 0)) - _ground(point - Vector2(0.5, 0)), _ground(point + Vector2(0, 0.5)) - _ground(point - Vector2(0, 0.5)))
			free = slope.length() < MAX_SLOPE
		if free:
			_query.transform = Transform3D(Basis.IDENTITY, Vector3(point.x, _height(cell) + 1.05, point.y))
			free = _space.intersect_shape(_query, 1).is_empty()
		_walkable[cell] = free
	return _walkable[cell]


func _height(cell: Vector2i) -> float:
	if not _heights.has(cell):
		_heights[cell] = _ground(Vector2(cell) * CELL)
	return _heights[cell]


func _ground(point: Vector2) -> float:
	return _map.ground_point([point.x, 0.0, point.y]).y


func _estimate(cell: Vector2i) -> float:
	return (Vector2(cell) * CELL).distance_to(_goal_point)


func _finish(cell: Vector2i) -> void:
	finished = true
	var cells: Array[Vector2i] = [cell]
	while _from.has(cells[-1]):
		cells.append(_from[cells[-1]])
	cells.reverse()
	# Tira os pontos intermediários onde dá para ir reto.
	var anchor := 0
	path.append(Vector2(cells[0]) * CELL)
	for i in range(2, cells.size()):
		if not _is_straight(cells[anchor], cells[i]):
			anchor = i - 1
			path.append(Vector2(cells[anchor]) * CELL)
	path.append(Vector2(cells[-1]) * CELL)


func _is_straight(from: Vector2i, to: Vector2i) -> bool:
	var length := Vector2(to - from).length()
	var previous := from
	for i in range(1, ceili(length * 2.0) + 1):
		var cell := Vector2i(Vector2(from).lerp(Vector2(to), i / ceilf(length * 2.0)).round())
		if cell != previous and (not _can_step(previous, cell) or absf(_height(previous) - _height(cell)) > GENTLE_STEP * Vector2(cell - previous).length()):
			return false
		previous = cell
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
