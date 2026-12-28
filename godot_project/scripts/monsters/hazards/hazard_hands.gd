class_name HazardHands
extends Node3D
## Ponteiros de luz que giram a partir do centro da arena, cada um no seu passo.

const WIDTH := 2.0
const HIT_INTERVAL := 0.9

## Ponteiros: {node, length, speed}.
var _hands: Array[Dictionary] = []
var _age := -1.0
var _warning := 1.8
var _time := 10.0
var _until_hit := 0.0


static func create(boss: Node3D, center: Vector3) -> HazardHands:
	var hands := HazardHands.new()
	hands.top_level = true
	boss.add_child(hands)
	hands.global_position = center + Vector3.UP * 0.14
	hands.hide()
	return hands


func add_hand(length: float, speed: float, low: Color, high: Color) -> void:
	var node := BossMonster.beam(WIDTH, length, low, high)
	node.position.y = 0.015 * _hands.size()
	add_child(node)
	_hands.append({"node": node, "length": length, "speed": speed})


## Mesma velocidade para todos os ponteiros.
func set_pace(speed: float) -> void:
	for hand in _hands:
		hand["speed"] = speed


func is_running() -> bool:
	return _age >= 0.0


## Os primeiros "count" ponteiros aparecem espalhados, param durante o aviso e então giram por "time" segundos.
func start(warning: float, time: float, away_from: Vector3, count := 99) -> void:
	_age = 0.0
	_warning = warning
	_time = time
	_until_hit = 0.0
	var offset := away_from - global_position
	# O primeiro nasce do lado oposto ao do herói.
	var yaw := atan2(-offset.x, -offset.z) + PI
	var used := mini(count, _hands.size())
	for i in _hands.size():
		var node: MeshInstance3D = _hands[i]["node"]
		node.visible = i < used
		node.rotation.y = yaw + TAU * i / used
	show()


## Avança o giro. Verdadeiro se um ponteiro passou pelo ponto, no máximo uma vez a cada HIT_INTERVAL.
func update(delta: float, point: Vector3) -> bool:
	if _age < 0.0:
		return false
	_age += delta
	_until_hit -= delta
	if _age > _warning + _time:
		clear()
		return false
	var is_active := _age > _warning
	var is_hit := false
	for hand in _hands:
		var node: MeshInstance3D = hand["node"]
		if not node.visible:
			continue
		if is_active:
			# Começa devagar, para o sentido do giro ficar claro.
			node.rotation.y += hand["speed"] * delta * minf(1.0, (_age - _warning) / 0.8 + 0.2)
		node.set_instance_shader_parameter("power", 1.0 if is_active else 0.15 + 0.3 * _age / _warning)
		var local := node.global_transform.affine_inverse() * point
		is_hit = is_hit or absf(local.x) < WIDTH / 2.0 and local.z < 0.0 and local.z > -float(hand["length"])
	if not is_active or not is_hit or _until_hit > 0.0:
		return false
	_until_hit = HIT_INTERVAL
	return true


func clear() -> void:
	_age = -1.0
	hide()
