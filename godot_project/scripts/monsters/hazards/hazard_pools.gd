class_name HazardPools
extends Node3D
## Poças de metal derretido que ficam no chão por um tempo e ferem quem pisa nelas.

const RADIUS := 2.4
const LIFE := 13.0
const MOST := 7
const HIT_INTERVAL := 0.7

## Poças: [malha, tempo restante].
var _pools: Array[Array] = []
var _until_hit := 0.0


static func create(boss: Node3D) -> HazardPools:
	var pools := HazardPools.new()
	pools.top_level = true
	boss.add_child(pools)
	return pools


func add(at: Vector3) -> void:
	if _pools.size() >= MOST:
		_pools.pop_front()[0].queue_free()
	var shelf := MeshKit.shelf("pools")
	if shelf.is_empty():
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * RADIUS * 2.3
		var look := ShaderMaterial.new()
		look.shader = preload("res://assets/shaders/pool.gdshader")
		plane.material = look
		shelf["plane"] = plane
	var node := MeshInstance3D.new()
	node.mesh = shelf["plane"]
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.global_position = at + Vector3.UP * (0.08 + _pools.size() * 0.006)
	node.set_instance_shader_parameter("seed", randf() * 50.0)
	node.set_instance_shader_parameter("open", 0.0)
	_pools.append([node, LIFE])


func count() -> int:
	return _pools.size()


## Verdadeiro se o ponto está em uma poça, no máximo uma vez a cada HIT_INTERVAL.
func update(delta: float, point: Vector3) -> bool:
	_until_hit -= delta
	var is_inside := false
	for pool in _pools:
		pool[1] -= delta
		var node: MeshInstance3D = pool[0]
		var open := minf(clampf((LIFE - pool[1]) / 0.4, 0.0, 1.0), clampf(pool[1] / 1.2, 0.0, 1.0))
		node.set_instance_shader_parameter("open", open)
		var offset := point - node.global_position
		is_inside = is_inside or open > 0.8 and Vector2(offset.x, offset.z).length() < RADIUS * 0.85
		if pool[1] <= 0.0:
			node.queue_free()
	_pools = _pools.filter(func(pool: Array) -> bool: return pool[1] > 0.0)
	if not is_inside or _until_hit > 0.0:
		return false
	_until_hit = HIT_INTERVAL
	return true


func clear() -> void:
	for pool in _pools:
		pool[0].queue_free()
	_pools.clear()
