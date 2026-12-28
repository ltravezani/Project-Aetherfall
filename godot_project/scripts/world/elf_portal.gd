class_name ElfPortal
extends Node3D
## Portais de Ysmerel, sem máquina nem engrenagem. "dew": um arco de raízes vivas, com a lua entre as pontas, que
## dorme seco e floresce quando se abre. "gate": o portão partido de Ithravel, com um pedaço de noite no lugar da porta.

const BLOOM_TIME := 3.6
const BLOSSOMS := 84
const VEIL := preload("res://assets/shaders/dew_veil.gdshader")

var kind := "dew"
## Quanto o portal já se abriu, de 0 a 1.
var opened := 0.0

var _veil := ShaderMaterial.new()
var _flowers: MultiMeshInstance3D
## Lugar de cada flor com o tamanho cheio, na ordem em que abrem: de baixo para cima.
var _places: Array[Transform3D] = []
var _stones := Node3D.new()
var _light := OmniLight3D.new()
var _petals: CPUParticles3D
var _tween: Tween


static func create(shape: String, colors: Array) -> ElfPortal:
	var portal := ElfPortal.new()
	portal.name = "ElfPortal"
	portal.kind = shape
	portal._veil.shader = VEIL
	portal._veil.set_shader_parameter("color_a", colors[0])
	portal._veil.set_shader_parameter("color_b", colors[1])
	portal._light.light_color = colors[1]
	return portal


func _ready() -> void:
	if kind == "dew":
		_build_arch()
	else:
		_build_gate()
	_light.position = Vector3(0, 3.0, 1.6)
	_light.omni_range = 12.0
	_light.light_specular = 0.2
	add_child(_light)
	add_child(_stones)
	_set_opened(opened)


func _process(delta: float) -> void:
	_stones.rotate_y(delta * 0.35)
	for i in _stones.get_child_count():
		var stone: Node3D = _stones.get_child(i)
		stone.position.y = sin(Time.get_ticks_msec() * 0.0011 + i * 1.7) * 0.22
		stone.rotate_y(delta * 0.8)


## Abre ou fecha. Ao abrir diante do herói, as flores sobem pelas raízes uma a uma.
func set_open(value: bool, slowly: bool) -> void:
	if _tween != null:
		_tween.kill()
	if not slowly:
		_set_opened(1.0 if value else 0.0)
		return
	_tween = create_tween()
	_tween.tween_method(_set_opened, opened, 1.0 if value else 0.0, BLOOM_TIME)
	if value:
		Sfx.play("bloom", self, -4.0, 0.0)
		SkillFx.burst(self, global_position + Vector3.UP * 2.0, "star", ElfKit.DEW, 26, 1.6)
		Vfx.shockwave(self, global_position, 7.0, Color(ElfKit.DEW, 0.8), 1.4)


func _set_opened(value: float) -> void:
	opened = value
	_veil.set_shader_parameter("open", smoothstep(0.55, 1.0, value))
	_light.light_energy = lerpf(0.25, 2.4, value)
	_stones.visible = value > 0.3
	_stones.scale = Vector3.ONE * maxf(0.01, smoothstep(0.3, 1.0, value))
	if _petals != null:
		_petals.emitting = value > 0.8
	if _flowers != null:
		for i in _places.size():
			var grown := smoothstep(0.0, 0.3, value * 1.3 - float(i) / _places.size())
			_flowers.multimesh.set_instance_transform(i, _places[i].scaled_local(Vector3.ONE * maxf(0.001, grown * (1.0 + 0.25 * sin(grown * PI)))))


# --- Arco do Orvalho -------------------------------------------------------------------------


func _build_arch() -> void:
	var bark := MeshKit.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 90
	for side: float in [-1.0, 1.0]:
		# Cada feixe sai do chão, sobe, cruza o outro no alto e termina em ponta, como uma lua deitada.
		var line := ElfKit.curve([
			Vector3(side * 4.6, -0.5, 0.5), Vector3(side * 3.6, 0.7, 0.1), Vector3(side * 3.2, 2.5, 0.0), Vector3(side * 2.3, 4.3, side * 0.12),
			Vector3(side * 0.3, 5.6, side * 0.24), Vector3(-side * 1.5, 6.5, side * 0.2), Vector3(-side * 2.1, 7.6, 0.0), Vector3(-side * 1.8, 8.5, 0.0),
		], 5)
		ElfKit.braid(bark, line, 0.42, 3, 9.0, 0.22, side)
		for i in line.size():
			if i < 4 or i > line.size() - 4:
				continue
			for k in 2 if i % 3 != 0 else 1:
				var way := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 1), rng.randf_range(-1, 1)).normalized()
				_places.append(_flower_place(line[i] + way * 0.36, way, rng.randf_range(0.7, 1.25)))
		# Raízes que se espalham pelo chão.
		for i in 5:
			var way := Vector3(side, 0, 0).rotated(Vector3.UP, (i - 2) * 0.62 + rng.randf_range(-0.15, 0.15))
			var from := Vector3(side * 3.9, 0.35, 0.2)
			var far := rng.randf_range(1.6, 3.0)
			MeshKit.tube(bark, [from, from + way * far * 0.4 + Vector3.UP * 0.12, from + way * far * 0.75 - Vector3.UP * 0.12, from + way * far - Vector3.UP * 0.6], [0.26, 0.2, 0.13, 0.04], 6)
			_places.append(_flower_place(from + way * far * 0.5 + Vector3.UP * 0.22, Vector3.UP, rng.randf_range(0.6, 1.0)))
	MeshKit.instance(self, bark, ElfKit.bark())
	_places.sort_custom(func(a: Transform3D, b: Transform3D) -> bool: return a.origin.y < b.origin.y)
	while _places.size() > BLOSSOMS:
		_places.remove_at(rng.randi() % _places.size())
	_add_flowers()
	var moon := MeshKit.begin()
	MeshKit.plate(moon, ElfKit.crescent(0.78, 0.55), 0.14, 0.04, Transform3D(Basis.IDENTITY, Vector3(0, 7.0, 0)))
	MeshKit.instance(self, moon, ElfKit.silver())
	var drop := MeshKit.begin()
	ElfKit.gem(drop, Vector3(0, 7.15, 0), 0.8, 0.2)
	MeshKit.instance(self, drop, ElfKit.glow(ElfKit.DEW, 1.6))
	_add_veil(Vector2(6.4, 5.7), 0.0, 0.0)
	_add_pool()
	for i in 5:
		var stone := MeshKit.begin()
		ElfKit.gem(stone, Vector3.ZERO, 0.7, 0.17)
		var node := MeshKit.instance(_stones, stone, ElfKit.glow(ElfKit.MOON, 1.3))
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 5.0) * 4.3
		node.position = way
	_stones.position.y = 3.6
	_petals = ElfKit.petals(self, Vector3(0, 6.4, 0), 3.2, ElfKit.ROSE, 16)


func _flower_place(at: Vector3, up: Vector3, size: float) -> Transform3D:
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(side, up, side.cross(up)).scaled(Vector3.ONE * size), at)


func _add_flowers() -> void:
	var tool := MeshKit.begin()
	ElfKit.flower(tool, Vector3.ZERO, Vector3.UP, 0.62, Color("#ffe3ec"))
	for i in 3:
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 3.0)
		ElfKit.blade(tool, Vector3.ZERO, (way + Vector3.UP * 0.2).normalized(), Vector3.UP, 0.42, 0.2, ElfKit.LEAF)
	_flowers = MultiMeshInstance3D.new()
	_flowers.multimesh = MultiMesh.new()
	_flowers.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_flowers.multimesh.mesh = tool.commit()
	_flowers.multimesh.instance_count = _places.size()
	_flowers.material_override = ElfKit.leaf()
	add_child(_flowers)


## Espelho d'água raso ao pé do arco, com um aro de pedras claras e gotas de luz.
func _add_pool() -> void:
	var stones := MeshKit.begin()
	var lights := MeshKit.begin()
	for i in 22:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 22.0)
		MeshKit.box(stones, Transform3D(Basis(Vector3.UP, -TAU * i / 22.0 + 0.1 * (i % 3)), way * 3.15 + Vector3.UP * 0.06), Vector3(0.72, 0.2 + 0.05 * (i % 2), 0.42))
		if i % 2 == 0:
			ElfKit.gem(lights, way * 3.65 + Vector3.UP * 0.16, 0.26, 0.07)
	MeshKit.instance(self, stones, ElfKit.stone())
	MeshKit.instance(self, lights, ElfKit.glow(ElfKit.DEW, 1.5))
	var water := MeshKit.begin()
	MeshKit.lathe(water, [Vector2(3.0, 0.09), Vector2(0.0, 0.1)], 28)
	MeshKit.instance(self, water, ElfKit.glow(Color("#2f8f86"), 0.7))


# --- Portão de Ithravel ----------------------------------------------------------------------


func _build_gate() -> void:
	var stone := MeshKit.begin()
	var trim := MeshKit.begin()
	var thorns := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		# Torres finas em folha; a da direita está partida.
		var height := 7.4 if side < 0.0 else 5.2
		MeshKit.lathe(stone, [Vector2(1.05, 0.0), Vector2(1.05, 0.5), Vector2(0.72, 0.8), Vector2(0.62, height * 0.6), Vector2(0.8, height), Vector2(0.0, height)], 8, Color.WHITE, Vector3(side * 4.1, 0, 0))
		if side < 0.0:
			MeshKit.lathe(stone, [Vector2(0.95, height), Vector2(0.62, height + 0.9), Vector2(0.0, height + 3.0)], 8, Color(0.62, 0.6, 0.86), Vector3(side * 4.1, 0, 0))
		for ring: float in [0.9, height * 0.6]:
			MeshKit.hoop(trim, Vector3(side * 4.1, ring, 0), 0.74, 0.07, 0.0, TAU, Basis(Vector3.RIGHT, PI / 2.0), 6)
		# Ogiva em duas metades.
		var arch := ElfKit.curve([Vector3(side * 3.3, 0.0, 0), Vector3(side * 3.25, 2.6, 0), Vector3(side * 2.4, 4.8, 0), Vector3(side * 0.1, 6.9, 0)], 5)
		var radii := PackedFloat32Array()
		for i in arch.size():
			radii.append(lerpf(0.42, 0.3, float(i) / arch.size()))
		MeshKit.tube(stone, arch, radii, 6)
		# Folhas da porta, abertas para trás e tortas.
		var panel: PackedVector2Array = [Vector2(0, 0), Vector2(side * -2.4, 0), Vector2(side * -2.4, 5.4), Vector2(side * -1.2, 4.4), Vector2(0, 3.0)]
		MeshKit.plate(stone, panel, 0.2, 0.05, Transform3D(Basis.from_euler(Vector3(0, side * 1.9, -side * 0.05)), Vector3(side * 2.95, 0, -0.35)), Color(0.72, 0.7, 0.9))
		var vine := ElfKit.curve([Vector3(side * 5.4, -0.2, 0.9), Vector3(side * 3.9, 1.6, 0.9), Vector3(side * 3.6, 3.4, -0.5), Vector3(side * 2.4, 5.0, 0.6), Vector3(side * 0.7, 6.6, 0.5), Vector3(-side * 0.9, 6.9, 0.2)], 5)
		ElfKit.braid(thorns, vine, 0.2, 2, 8.0, 0.3)
		for i in vine.size():
			var way := Vector3(sin(i * 2.4), cos(i * 1.7), sin(i * 3.1 + 1.0)).normalized()
			MeshKit.crystal(thorns, vine[i], way, 0.55, 0.06, Color(0.8, 0.7, 0.9))
	MeshKit.plate(trim, ElfKit.crescent(0.72, 0.5), 0.16, 0.04, Transform3D(Basis(Vector3.BACK, PI), Vector3(0, 7.5, 0)))
	for i in 9:
		MeshKit.box(stone, Transform3D(Basis(Vector3.UP, i * 0.7), Vector3(4.6 + sin(i * 2.0) * 1.2, 0.15, 1.2 + cos(i * 3.0) * 1.1)), Vector3(0.7, 0.5, 0.5) * (0.6 + 0.12 * (i % 4)))
	MeshKit.instance(self, stone, ElfKit.stone(true))
	MeshKit.instance(self, trim, ElfKit.silver())
	MeshKit.instance(self, thorns, ElfKit.bark(true))
	_add_veil(Vector2(6.3, 6.7), 1.0, 1.0)
	for i in 4:
		var shard := MeshKit.begin()
		ElfKit.gem(shard, Vector3.ZERO, 0.6, 0.13)
		var node := MeshKit.instance(_stones, shard, ElfKit.glow(ElfKit.NIGHT, 1.3))
		node.position = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 4.0) * 2.6
	_stones.position.y = 8.6


func _add_veil(size: Vector2, stars: float, pointed: float) -> void:
	_veil.set_shader_parameter("stars", stars)
	_veil.set_shader_parameter("pointed", pointed)
	var quad := QuadMesh.new()
	quad.size = size
	var node := MeshInstance3D.new()
	node.name = "Veil"
	node.mesh = quad
	node.material_override = _veil
	node.position.y = size.y / 2.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
