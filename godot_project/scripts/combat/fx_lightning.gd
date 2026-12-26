class_name FxLightning
extends MeshInstance3D
## Raio em ziguezague entre dois pontos. "to" pode mudar enquanto ele existe.

const REDRAW := 0.045

var to := Vector3.ZERO

var _from := Vector3.ZERO
var _color := Color.WHITE
var _seconds := 0.3
var _left := 0.3
var _width := 0.16
var _until_redraw := 0.0
var _strip := ImmediateMesh.new()


func setup(from: Vector3, end: Vector3, color: Color, seconds: float, width: float) -> void:
	_from = from
	to = end
	_color = color
	_seconds = seconds
	_left = seconds
	_width = width


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _strip
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	material_override = SkillFx.strip_material()


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	_until_redraw -= delta
	if _until_redraw <= 0.0:
		_until_redraw = REDRAW
		_redraw()


func _redraw() -> void:
	_strip.clear_surfaces()
	var camera := get_viewport().get_camera_3d()
	var way := to - _from
	if camera == null or way.length() < 0.3:
		return
	var strength := _left / _seconds
	var count := clampi(ceili(way.length() / 0.45), 4, 22)
	for strand in 3:
		var bend := 0.16 if strand == 0 else 0.42
		var path := PackedVector3Array()
		for i in count + 1:
			var part := float(i) / count
			# As pontas ficam presas; o meio treme.
			var loose := minf(1.0, minf(part, 1.0 - part) * 6.0) * bend
			path.append(_from + way * part + Vector3(randf_range(-loose, loose), randf_range(-loose, loose), randf_range(-loose, loose)))
		_strand(path, camera.global_position, _width * (1.0 if strand == 0 else 0.4), _color, strength * (0.75 if strand == 0 else 0.5))
		if strand == 0:
			_strand(path, camera.global_position, _width * 0.35, Color.WHITE, strength)


func _strand(path: PackedVector3Array, eye: Vector3, width: float, color: Color, alpha: float) -> void:
	_strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in path.size():
		var side := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).cross(eye - path[i]).normalized() * width * 0.5
		for edge: float in [-1.0, 1.0]:
			_strip.surface_set_color(Color(color, alpha))
			_strip.surface_set_uv(Vector2(edge * 0.5 + 0.5, 0.5))
			_strip.surface_add_vertex(path[i] + side * edge)
	_strip.surface_end()
