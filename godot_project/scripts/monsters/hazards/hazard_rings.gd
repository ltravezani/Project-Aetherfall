class_name HazardRings
extends Node3D
## Ondas em anel com uma abertura por onde o herói passa. Saem do centro ou, com "inward", fecham sobre ele.

const START := 2.2
const DEPTH := 0.55

var reach := 31.0
var half_gap := 0.42

## Ondas em andamento: {node, center, radius, gap, wait, warning, speed, inward, has_hit}.
var _rings: Array[Dictionary] = []
var _look: ShaderMaterial


static func create(boss: Node3D, radius: float, low: Color, high: Color) -> HazardRings:
	var rings := HazardRings.new()
	rings.reach = radius
	rings._look = ShaderMaterial.new()
	rings._look.shader = preload("res://assets/shaders/tide_ring.gdshader")
	rings._look.set_shader_parameter("extent", radius * 2.0 + 6.0)
	rings._look.set_shader_parameter("low", low)
	rings._look.set_shader_parameter("high", high)
	rings.top_level = true
	boss.add_child(rings)
	return rings


func is_running() -> bool:
	return not _rings.is_empty()


## "wait" segundos até a onda andar; ela mostra a abertura nos últimos "warning" segundos.
func start(center: Vector3, gap: float, wait: float, warning: float, speed: float, inward := false) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (reach * 2.0 + 6.0)
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = _look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.global_position = center + Vector3.UP * (0.12 + _rings.size() * 0.012)
	var radius := reach if inward else START
	for entry: Array in [["gap", gap], ["half_gap", half_gap], ["radius", radius], ["power", 0.0], ["inward", 1.0 if inward else 0.0]]:
		node.set_instance_shader_parameter(entry[0], entry[1])
	node.visible = wait <= warning
	_rings.append({"node": node, "center": center, "radius": radius, "gap": gap, "wait": wait, "warning": warning, "speed": speed, "inward": inward, "has_hit": false})


## Várias ondas seguidas. A abertura da primeira fica perto de "near", e cada uma anda um pouco para o lado.
func start_series(center: Vector3, near: Vector3, count: int, interval: float, warning: float, speed: float) -> void:
	var offset := near - center
	var gap := atan2(offset.x, offset.z) + (0.8 if randf() < 0.5 else -0.8)
	for i in count:
		start(center, gap, warning + i * interval, warning, speed)
		gap += 0.6 if randf() < 0.5 else -0.6


## Avança as ondas. Verdadeiro se uma delas alcançou o ponto agora.
func update(delta: float, point: Vector3) -> bool:
	var is_hit := false
	for ring in _rings:
		var node: MeshInstance3D = ring["node"]
		ring["wait"] -= delta
		if ring["wait"] > 0.0:
			node.visible = ring["wait"] < ring["warning"]
			continue
		node.show()
		ring["radius"] += ring["speed"] * delta * (-1.0 if ring["inward"] else 1.0)
		node.set_instance_shader_parameter("radius", ring["radius"])
		node.set_instance_shader_parameter("power", 1.0)
		var offset: Vector3 = point - ring["center"]
		if not ring["has_hit"] and absf(Vector2(offset.x, offset.z).length() - ring["radius"]) < DEPTH and not is_in_gap(ring, point):
			ring["has_hit"] = true
			is_hit = true
		if is_over(ring):
			node.queue_free()
	_rings = _rings.filter(func(ring: Dictionary) -> bool: return not is_over(ring))
	return is_hit


func is_over(ring: Dictionary) -> bool:
	return ring["radius"] < 0.8 if ring["inward"] else ring["radius"] > reach


func is_in_gap(ring: Dictionary, point: Vector3) -> bool:
	var offset: Vector3 = point - ring["center"]
	return absf(angle_difference(atan2(offset.x, offset.z), ring["gap"])) < half_gap


func clear() -> void:
	for ring in _rings:
		ring["node"].queue_free()
	_rings.clear()
