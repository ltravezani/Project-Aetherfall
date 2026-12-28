class_name Vfx
extends RefCounted
## Efeitos visuais curtos do combate. Cada um se apaga sozinho.

const RING_SHADER := preload("res://assets/shaders/ground_ring.gdshader")
const SLASH_SHADER := preload("res://assets/shaders/slash_arc.gdshader")

## Terreno que os círculos acompanham; o mapa define ao carregar.
static var terrain: Terrain3D

static var _materials: Dictionary[Shader, ShaderMaterial] = {}


## Onda que cresce no chão até o raio dado. "edge" tinge só o fio de fora.
static func shockwave(at: Node3D, point: Vector3, radius: float, color: Color, duration := 0.35, edge := Color.TRANSPARENT) -> void:
	var ring := _quad(at, RING_SHADER, draped_plane(point, radius * 2.0), point)
	ring.set_instance_shader_parameter("ring_color", color)
	ring.set_instance_shader_parameter("edge_color", edge)
	ring.set_instance_shader_parameter("fill", 0.12)
	var flash := Steampunk.add_halo(ring, Vector3.UP * 0.6, Color(color, 1.0), radius * 1.3)
	var tween := ring.create_tween()
	tween.tween_method(func(value: float) -> void:
		flash.scale = Vector3.ONE * maxf(0.01, radius * 1.3 * (1.0 - value))
		ring.set_instance_shader_parameter("progress", value)
		ring.set_instance_shader_parameter("ring_color", Color(color, color.a * (1.0 - value * value))), 0.1, 1.0, duration)
	tween.tween_callback(ring.queue_free)


## Aviso de ataque: o círculo enche até o golpe acontecer. Devolve o nó para poder ser cancelado.
static func telegraph(at: Node3D, point: Vector3, radius: float, duration: float) -> MeshInstance3D:
	var ring := _quad(at, RING_SHADER, draped_plane(point, radius * 2.0), point)
	ring.set_instance_shader_parameter("ring_color", Color(1.0, 0.42, 0.2, 0.75))
	var tween := ring.create_tween()
	tween.tween_method(func(value: float) -> void: ring.set_instance_shader_parameter("fill", value * 0.5), 0.0, 1.0, duration)
	tween.tween_callback(ring.queue_free)
	return ring


## Rastro da espada à frente de "yaw"; "mirrored" varre para o outro lado. Com arc = TAU, faz o giro completo.
static func slash(at: Node3D, point: Vector3, yaw: float, radius: float, arc: float, color: Color, duration := 0.28, edge := Color.TRANSPARENT, mirrored := false) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	var quad := _quad(at, SLASH_SHADER, plane, point)
	quad.rotation.y = yaw
	if mirrored:
		quad.scale.x = -1.0
	quad.set_instance_shader_parameter("slash_color", color)
	quad.set_instance_shader_parameter("edge_color", edge)
	quad.set_instance_shader_parameter("arc", arc)
	var tween := quad.create_tween()
	tween.tween_method(func(value: float) -> void: quad.set_instance_shader_parameter("progress", value), 0.0, 1.0, duration)
	tween.tween_callback(quad.queue_free)


## Número ou aviso que sobe e some.
static func floating_text(at: Node3D, point: Vector3, text: String, color: Color, size := 1.0) -> void:
	var label := Label3D.new()
	label.text = text
	label.modulate = color
	label.font_size = UiStyle.font_size(64)
	label.outline_size = 18
	label.pixel_size = 0.0052 * size
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	at.get_tree().current_scene.add_child(label)
	label.global_position = point + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.2, 0.2))
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y + 1.1, 0.75).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "modulate:a", 0.0, 0.3).set_delay(0.45)
	tween.tween_property(label, "outline_modulate:a", 0.0, 0.3).set_delay(0.45)
	tween.chain().tween_callback(label.queue_free)


## Plano que acompanha as ondulações do terreno, para o chão não cobrir parte do desenho.
static func draped_plane(center: Vector3, size: float, lift := 0.1) -> Mesh:
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	if terrain == null:
		plane.center_offset = Vector3.UP * lift
		return plane
	plane.subdivide_width = clampi(ceili(size * 1.5), 2, 14)
	plane.subdivide_depth = plane.subdivide_width
	var arrays := plane.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in vertices.size():
		var height := terrain.data.get_height(center + vertices[i])
		vertices[i].y = lift + (0.0 if is_nan(height) else height - center.y)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _quad(at: Node3D, shader: Shader, mesh: Mesh, point: Vector3) -> MeshInstance3D:
	if not _materials.has(shader):
		_materials[shader] = ShaderMaterial.new()
		_materials[shader].shader = shader
	var quad := MeshInstance3D.new()
	quad.mesh = mesh
	quad.material_override = _materials[shader]
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	at.get_tree().current_scene.add_child(quad)
	quad.global_position = point
	return quad
