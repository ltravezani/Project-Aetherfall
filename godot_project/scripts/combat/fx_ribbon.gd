class_name FxRibbon
extends MeshInstance3D
## Fita de luz que segue um nó: rastro de projéteis, saltos e dashes. Fica virada para a câmera e some sozinha.

const MAX_POINTS := 26
const STEP := 0.16

var _target: Node3D
var _offset := Vector3.ZERO
var _color := Color.WHITE
var _width := 0.2
var _life := 0.3
var _left := INF
## [ponto, idade]
var _points: Array[Array] = []
var _strip := ImmediateMesh.new()


## "seconds" é por quanto tempo a fita segue o alvo; sem ele, até o alvo sumir. "life" é o tempo de cada pedaço.
static func follow(target: Node3D, color: Color, width := 0.2, life := 0.3, seconds := INF, offset := Vector3.ZERO) -> FxRibbon:
	var ribbon := FxRibbon.new()
	ribbon._target = target
	ribbon._offset = offset
	ribbon._color = color
	ribbon._width = width
	ribbon._life = life
	ribbon._left = seconds
	SkillFx._stage(target).add_child(ribbon)
	return ribbon


## Fita parada entre dois pontos, que afina até sumir.
static func between(at: Node3D, from: Vector3, to: Vector3, color: Color, width := 0.5, life := 0.4) -> FxRibbon:
	var ribbon := FxRibbon.new()
	ribbon._color = color
	ribbon._width = width
	ribbon._life = life
	ribbon._left = 0.0
	for i in 9:
		# A ponta de chegada é a mais nova.
		ribbon._points.append([from.lerp(to, i / 8.0), life * (1.0 - i / 8.0) * 0.5])
	SkillFx._stage(at).add_child(ribbon)
	return ribbon


## Exemplar parado, só para o material ficar pronto antes do primeiro uso.
static func sample() -> FxRibbon:
	var ribbon := FxRibbon.new()
	ribbon._points.append([Vector3(0, -60, 0), 0.0])
	ribbon._points.append([Vector3(0.1, -60, 0), 0.0])
	ribbon._left = 0.0
	return ribbon


func _ready() -> void:
	top_level = true
	mesh = _strip
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	material_override = SkillFx.strip_material()
	global_transform = Transform3D.IDENTITY


func _process(delta: float) -> void:
	for point in _points:
		point[1] += delta
	_points = _points.filter(func(point: Array) -> bool: return point[1] < _life)
	_left -= delta
	if _left > 0.0 and is_instance_valid(_target) and _target.is_inside_tree():
		var here := _target.get_global_transform_interpolated() * _offset
		if _points.is_empty() or here.distance_to(_points[-1][0]) > STEP:
			_points.append([here, 0.0])
			if _points.size() > MAX_POINTS:
				_points.pop_front()
	elif _points.is_empty():
		queue_free()
		return
	_draw_strip()


func _draw_strip() -> void:
	_strip.clear_surfaces()
	var camera := get_viewport().get_camera_3d()
	if _points.size() < 2 or camera == null:
		return
	var eye := camera.global_position
	_strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _points.size():
		var here: Vector3 = _points[i][0]
		var way: Vector3 = _points[mini(i + 1, _points.size() - 1)][0] - _points[maxi(i - 1, 0)][0]
		var side := way.cross(eye - here).normalized()
		var fresh: float = 1.0 - _points[i][1] / _life
		var tone := _color.lerp(Color.WHITE, fresh * fresh * 0.25)
		for edge: float in [-1.0, 1.0]:
			_strip.surface_set_color(Color(tone, _color.a * fresh))
			_strip.surface_set_uv(Vector2(edge * 0.5 + 0.5, 0.5))
			_strip.surface_add_vertex(here + side * edge * _width * 0.5 * (0.25 + fresh * 0.75))
	_strip.surface_end()
