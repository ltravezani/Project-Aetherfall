class_name HazardDial
extends MeshInstance3D
## Mostrador de doze fatias no chão da arena. Cada fatia marcada avisa e depois estoura; quem está nela se fere.

const SLICES := 12
const FLASH_TIME := 0.45

var reach := 26.0

## Tempo até cada fatia estourar; negativo se ela não foi marcada.
var _left := PackedFloat32Array()
var _warning := 1.0
var _free := 0
var _burst := 0
var _flash := 0.0


static func create(boss: Node3D, center: Vector3, radius: float, low: Color, high: Color) -> HazardDial:
	var dial := HazardDial.new()
	dial.reach = radius
	dial._left.resize(SLICES)
	dial._left.fill(-1.0)
	var look := ShaderMaterial.new()
	look.shader = preload("res://assets/shaders/dial_floor.gdshader")
	look.set_shader_parameter("low", low)
	look.set_shader_parameter("high", high)
	look.set_shader_parameter("extent", radius * 2.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	dial.mesh = plane
	dial.material_override = look
	dial.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dial.top_level = true
	boss.add_child(dial)
	dial.global_position = center + Vector3.UP * 0.13
	dial.hide()
	return dial


## Fatia de um ponto: 0 é o norte, e elas andam como as horas.
func slice_of(point: Vector3) -> int:
	var offset := point - global_position
	return posmod(floori(atan2(offset.x, -offset.z) / TAU * SLICES + 0.5), SLICES)


func is_running() -> bool:
	for left in _left:
		if left >= 0.0:
			return true
	return false


## As fatias estouram uma a uma, a partir de "first", no sentido "way" (1 ou -1).
func sweep(first: int, way: int, gap: float, warning: float) -> void:
	_warning = warning
	_free = 0
	for i in SLICES:
		_left[posmod(first + i * way, SLICES)] = warning + i * gap


## Todas estouram juntas, menos as da lista.
func blast_all_but(free: Array, warning: float) -> void:
	_warning = warning
	_free = 0
	for i in SLICES:
		_left[i] = -1.0 if i in free else warning
		_free |= (1 << i) if i in free else 0


## Três fatias livres espalhadas, uma delas a duas ou três de "here", para dar tempo de chegar.
static func pick_free(here: int) -> Array[int]:
	var first := here + [-3, -2, 2, 3].pick_random() as int
	var free: Array[int] = []
	for step: int in [0, 4, 8]:
		free.append(posmod(first + step, SLICES))
	return free


## Avança o tempo. Verdadeiro se a fatia em que o ponto está estourou agora.
func update(delta: float, point: Vector3) -> bool:
	var warned := 0
	var fallen := 0
	for i in SLICES:
		if _left[i] < 0.0:
			continue
		_left[i] -= delta
		if _left[i] < 0.0:
			_left[i] = -1.0
			fallen |= 1 << i
		elif _left[i] <= _warning:
			warned |= 1 << i
	_flash = maxf(_flash - delta / FLASH_TIME, 0.0)
	if fallen != 0:
		_burst = fallen if _flash < 0.4 else _burst | fallen
		_flash = 1.0
		if not is_running():
			_free = 0
	visible = warned != 0 or _flash > 0.0 or _free != 0
	set_instance_shader_parameter("warned", float(warned))
	set_instance_shader_parameter("burst", float(_burst))
	set_instance_shader_parameter("free", float(_free))
	set_instance_shader_parameter("power", _flash)
	var offset := point - global_position
	return fallen & (1 << slice_of(point)) != 0 and Vector2(offset.x, offset.z).length() < reach


## Verdadeiro se a fatia ainda vai estourar.
func is_marked(slice: int) -> bool:
	return _left[slice] >= 0.0


func clear() -> void:
	_left.fill(-1.0)
	_free = 0
	_burst = 0
	_flash = 0.0
	hide()
