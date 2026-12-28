class_name DarkFloor
extends MeshInstance3D
## Chão tomado pelo escuro: só é seguro perto de uma luz acesa. Usado no Jardim sem Luz e na luta contra Naevra.

const MOST := 12

var half_size := Vector2(24.0, 24.0)
## Luzes que abrem o escuro: cada uma tem is_lit e reach.
var lamps: Array[GlowLamp] = []
var power := 1.0

var _look := ShaderMaterial.new()


static func create(center: Vector3, half: Vector2) -> DarkFloor:
	var floor_node := DarkFloor.new()
	floor_node.half_size = half
	floor_node.position = center + Vector3.UP * 0.12
	var plane := PlaneMesh.new()
	plane.size = half * 2.0
	floor_node.mesh = plane
	floor_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_node._look.shader = preload("res://assets/shaders/dark_floor.gdshader")
	floor_node._look.set_shader_parameter("half_size", half)
	floor_node.material_override = floor_node._look
	return floor_node


func _process(_delta: float) -> void:
	var places: Array[Vector3] = []
	for lamp in lamps:
		if lamp.is_lit and places.size() < MOST:
			places.append(Vector3(lamp.global_position.x - global_position.x, lamp.global_position.z - global_position.z, lamp.reach))
	while places.size() < MOST:
		places.append(Vector3.ZERO)
	_look.set_shader_parameter("lights", places)
	_look.set_shader_parameter("power", power)


func covers(point: Vector3) -> bool:
	return absf(point.x - global_position.x) < half_size.x - 0.8 and absf(point.z - global_position.z) < half_size.y - 0.8


func is_safe(point: Vector3) -> bool:
	if not visible or not covers(point):
		return true
	for lamp in lamps:
		if lamp.is_lit and Vector2(point.x - lamp.global_position.x, point.z - lamp.global_position.z).length() < lamp.reach:
			return true
	return false
