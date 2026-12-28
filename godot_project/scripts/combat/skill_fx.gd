class_name SkillFx
extends RefCounted
## Peças que os efeitos das skills combinam: estouro de partículas, marca no chão, impacto, clarão e raio.
## Tudo é reaproveitado e tem limite, para não pesar em placas de vídeo integradas; nada depende do brilho em tela cheia.

const TEXTURES := "res://assets/textures/vfx/%s.png"
const MARK_SHADER := preload("res://assets/shaders/ground_mark.gdshader")

## Cores de cada elemento: principal e clara.
const PALETTE := {
	"fire": [Color("#ff7a24"), Color("#ffd27a")], "arcane": [Color("#8f7bff"), Color("#e2d8ff")], "nature": [Color("#4fd08a"), Color("#d8ffb0")],
	"rune": [Color("#3fc4e8"), Color("#d4f7ff")], "steel": [Color("#ffdf9a"), Color("#ffffff")], "earth": [Color("#6b513a"), Color("#b0906a")],
	"brass": [Color("#c98a35"), Color("#ffe0a0")], "steam": [Color("#cfd3d8"), Color("#ffffff")], "gold": [Color("#ffc23d"), Color("#fff0b0")],
}
## Partículas. "speed", "life" e "size" são [menor, maior]; "gravity" puxa para baixo; "add" soma luz; "mesh" troca o sprite por uma forma.
const KINDS := {
	"spark": {"texture": "faisca", "add": true, "speed": [3.5, 8.0], "life": 0.42, "gravity": 13.0, "size": [0.7, 1.3], "mesh": "streak", "damping": 3.0},
	"ember": {"texture": "faisca", "add": true, "speed": [0.6, 2.2], "life": 1.1, "gravity": -1.6, "size": [0.12, 0.28], "damping": 0.6},
	"star": {"texture": "estrela", "add": true, "speed": [1.2, 3.4], "life": 0.6, "gravity": -0.6, "size": [0.35, 0.75], "damping": 3.4},
	"smoke": {"texture": "fumaca", "add": false, "speed": [0.5, 1.6], "life": 1.0, "gravity": -0.9, "size": [0.6, 1.2], "damping": 1.6, "grow": true},
	"dust": {"texture": "fumaca", "add": false, "speed": [2.4, 4.2], "life": 0.6, "gravity": -0.3, "size": [0.5, 1.0], "damping": 6.0, "grow": true},
	"steam": {"texture": "fumaca", "add": false, "speed": [0.8, 2.0], "life": 0.8, "gravity": -2.2, "size": [0.35, 0.75], "damping": 1.5, "grow": true},
	"shard": {"add": false, "speed": [3.0, 6.5], "life": 0.75, "gravity": 15.0, "size": [0.6, 1.5], "mesh": "shard"},
	"leaf": {"add": false, "speed": [0.9, 2.6], "life": 1.1, "gravity": 0.9, "size": [0.7, 1.3], "mesh": "leaf", "damping": 1.4},
	"gear": {"add": false, "speed": [3.0, 6.0], "life": 0.9, "gravity": 14.0, "size": [0.6, 1.2], "mesh": "gear"},
}
const MARKS := {
	"crack": ["marca_rachadura", Color(0.03, 0.02, 0.02, 0.85)], "burn": ["marca_queimado", Color(0.02, 0.015, 0.015, 0.8)],
	"root": ["marca_raizes", Color(0.05, 0.07, 0.03, 0.8)], "rune": ["marca_runa", Color(0.0, 0.0, 0.0, 0.0)],
}
## Quantos estouros iguais podem estar no ar ao mesmo tempo; o mais antigo dá lugar ao novo.
const BURSTS_PER_KIND := 6
const MAX_MARKS := 8
## Efeitos animados por quadros: folha, colunas, linhas, quadros, segundos, se soma luz e se recebe a cor pedida.
## As folhas saem do Brackeys VFX Bundle por scripts/preparar_efeitos.py.
const FLIPS := {
	"hit": ["golpe", 4, 3, 11, 0.24, true, true], "hit_big": ["golpe_forte", 5, 2, 10, 0.34, true, true],
	"charge": ["carga", 4, 3, 12, 0.55, true, true], "vortex": ["vortice", 6, 4, 23, 0.55, true, true],
	"ring_spark": ["anel_raio", 6, 5, 30, 0.6, true, true], "ring_fire": ["anel_fogo", 6, 5, 30, 0.7, true, true],
	"explosion": ["explosao", 5, 5, 25, 0.75, false, false], "blast": ["explosao_fumaca", 5, 5, 25, 0.8, false, false],
	"smoke": ["fumaca", 5, 5, 25, 0.9, false, false],
}
const FLIP_ADD := preload("res://assets/shaders/flipbook_add.gdshader")
const FLIP_MIX := preload("res://assets/shaders/flipbook_mix.gdshader")
const MAX_FLIPS := 16
const MAX_FLIPS_LIGHT := 9
const MAX_LIGHTS := 3
const MAX_HOLD := 0.08

static var _bursts: Dictionary[String, Array] = {}
static var _next_burst: Dictionary[String, int] = {}
static var _looks: Dictionary[String, Material] = {}
static var _meshes: Dictionary[String, Mesh] = {}
static var _marks: Array = []
static var _lights: Array = []
static var _flips: Array = []
static var _holding := false


## Deixa um exemplar de cada peça pronto no mapa, para o primeiro golpe não engasgar.
static func warm(map: Node3D) -> void:
	_bursts.clear()
	_marks.clear()
	_lights.clear()
	_flips.clear()
	for kind: String in FLIPS:
		var sheet := MeshInstance3D.new()
		sheet.mesh = QuadMesh.new()
		sheet.material_override = _flip_material(kind)
		sheet.position.y = -60.0
		map.add_child(sheet)
	for kind: String in KINDS:
		_burst_node(map, kind)
	for kind: String in MARKS:
		var sample := MeshInstance3D.new()
		sample.mesh = QuadMesh.new()
		sample.material_override = _mark_material(kind)
		sample.position.y = -60.0
		map.add_child(sample)
	map.add_child(FxRibbon.sample())


## Solta "amount" partículas. "reach" multiplica a velocidade; "way" e "spread" (em graus) dão a direção; "ring" abre o estouro em roda.
static func burst(at: Node3D, point: Vector3, kind: String, color: Color, amount := 12, reach := 1.0, way := Vector3.UP, spread := 75.0, ring := 0.0) -> void:
	var node := _burst_node(_stage(at), kind)
	var rules: Dictionary = KINDS[kind]
	node.emitting = false
	node.global_position = point
	node.amount = maxi(2, roundi(amount * (0.6 if _is_light() else 1.0)))
	node.direction = way
	node.spread = spread
	node.color = color
	node.initial_velocity_min = rules["speed"][0] * reach
	node.initial_velocity_max = rules["speed"][1] * reach
	node.scale_amount_min = rules["size"][0] * sqrt(reach)
	node.scale_amount_max = rules["size"][1] * sqrt(reach)
	node.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE if ring <= 0.0 else CPUParticles3D.EMISSION_SHAPE_RING
	node.emission_sphere_radius = 0.12 * reach
	node.emission_ring_radius = ring
	node.emission_ring_inner_radius = ring * 0.8
	node.emission_ring_height = 0.1
	node.emission_ring_axis = Vector3.UP
	# Em roda, as partículas se afastam do meio.
	node.radial_accel_min = 9.0 * reach if ring > 0.0 else 0.0
	node.radial_accel_max = node.radial_accel_min
	node.restart()


## Poeira que se abre rente ao chão.
static func dust_ring(at: Node3D, point: Vector3, radius: float, amount := 14) -> void:
	burst(at, point + Vector3.UP * 0.15, "dust", Color(0.66, 0.58, 0.48, 0.6), amount, 1.0, Vector3.UP, 35.0, radius)


## Marca no chão por "seconds"; os últimos 40% são a erosão. Devolve o nó, para quem quiser mudar o calor.
static func mark(at: Node3D, point: Vector3, kind: String, radius: float, color: Color, seconds := 3.0, open := 0.12) -> MeshInstance3D:
	_marks = _marks.filter(func(old: Variant) -> bool: return is_instance_valid(old))
	while _marks.size() >= MAX_MARKS:
		_retire(_marks.pop_front(), "erosion", 0.4, 1.0)
	var node := MeshInstance3D.new()
	# Um pouco acima das outras, para duas marcas no mesmo lugar não brigarem.
	node.mesh = Vfx.draped_plane(point, radius * 2.0, 0.05 + _marks.size() * 0.006)
	node.material_override = _mark_material(kind)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_instance_shader_parameter("heat_color", color)
	node.set_instance_shader_parameter("turn", randf() * TAU if kind != "rune" else 0.0)
	_stage(at).add_child(node)
	node.global_position = point
	_marks.append(node)
	var tween := node.create_tween()
	tween.tween_method(func(part: float) -> void: node.set_instance_shader_parameter("reveal", part * 1.15), 0.05, 1.0, open)
	tween.parallel().tween_method(func(part: float) -> void: node.set_instance_shader_parameter("heat", part), 1.4, 0.15 if kind != "rune" else 0.8, seconds * 0.6 + open)
	tween.tween_method(func(part: float) -> void: node.set_instance_shader_parameter("erosion", part), 0.0, 1.0, seconds * 0.4)
	tween.tween_callback(node.queue_free)
	return node


## Clarão e faíscas. A pausa dos golpes fortes é hold().
static func impact(at: Node3D, point: Vector3, color: Color, strength := 0.5, kind := "spark") -> void:
	flash(at, point, color, 0.7 + strength * 1.1)
	burst(at, point, kind, color.lerp(Color.WHITE, 0.25), roundi(5 + strength * 9.0), 0.6 + strength * 0.5, Vector3.UP, 95.0)


## Toca um dos FLIPS uma vez, virado para a câmera ou deitado no chão. "size" é a largura do quadro, em metros.
static func flip(at: Node3D, point: Vector3, kind: String, color: Color, size: float, on_ground := false, pace := 1.0) -> void:
	_flips = _flips.filter(func(old: Variant) -> bool: return is_instance_valid(old))
	while _flips.size() >= (MAX_FLIPS_LIGHT if _is_light() else MAX_FLIPS):
		var old: MeshInstance3D = _flips.pop_front()
		var tint: Color = old.get_instance_shader_parameter("tint")
		_retire(old, "tint", tint, Color(tint, 0.0))
	var node := MeshInstance3D.new()
	node.mesh = Vfx.draped_plane(point, size, 0.14) if on_ground else _mesh("quad")
	node.material_override = _flip_material(kind)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_instance_shader_parameter("tint", color)
	node.set_instance_shader_parameter("flat_down", on_ground)
	node.set_instance_shader_parameter("part", 0.0)
	_stage(at).add_child(node)
	node.global_position = point
	if not on_ground:
		node.scale = Vector3.ONE * size
	_flips.append(node)
	var tween := node.create_tween()
	tween.tween_method(func(part: float) -> void: node.set_instance_shader_parameter("part", part), 0.0, 1.0, FLIPS[kind][4] / pace)
	tween.tween_callback(node.queue_free)


## Apaga depressa quem deu lugar a um efeito novo, em vez de sumir de uma vez.
static func _retire(node: MeshInstance3D, parameter: String, from: Variant, to: Variant) -> void:
	var tween := node.create_tween()
	tween.tween_method(func(value: Variant) -> void: node.set_instance_shader_parameter(parameter, value), from, to, 0.15)
	tween.tween_callback(node.queue_free)


## Estrela de luz que abre e some.
static func flash(at: Node3D, point: Vector3, color: Color, size := 1.2, sprite := "brilho", seconds := 0.16) -> void:
	var node := MeshInstance3D.new()
	node.mesh = _mesh("quad")
	node.material_override = _sprite(sprite, color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage(at).add_child(node)
	node.global_position = point
	node.scale = Vector3.ONE * size * 0.45
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3.ONE * size, seconds * 0.35).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "scale", Vector3.ONE * 0.01, seconds * 0.65).set_ease(Tween.EASE_IN)
	tween.tween_callback(node.queue_free)


## Luz curta e sem sombra. Só três por vez, e nenhuma no perfil Leve.
static func light(at: Node3D, point: Vector3, color: Color, energy := 2.5, seconds := 0.45, reach := 7.0) -> void:
	if _is_light():
		return
	_lights = _lights.filter(func(old: Variant) -> bool: return is_instance_valid(old))
	if _lights.size() >= MAX_LIGHTS:
		return
	var node := OmniLight3D.new()
	node.light_color = color
	node.light_energy = energy
	node.omni_range = reach
	node.shadow_enabled = false
	_stage(at).add_child(node)
	node.global_position = point + Vector3.UP * 0.8
	_lights.append(node)
	var tween := node.create_tween()
	tween.tween_property(node, "light_energy", 0.0, seconds).set_ease(Tween.EASE_IN)
	tween.tween_callback(node.queue_free)


## Pausa de impacto: o jogo quase para por um instante. Desliga na mesma tela do tremor da câmera.
static func hold(at: Node3D, seconds: float) -> void:
	if _holding or not GraphicsQuality.options["hit_pause"]:
		return
	_holding = true
	var pace := Engine.time_scale
	Engine.time_scale = pace * 0.05
	await at.get_tree().create_timer(minf(seconds, MAX_HOLD), true, false, true).timeout
	Engine.time_scale = pace
	_holding = false


## Raio entre dois pontos, que treme e some.
static func lightning(at: Node3D, from: Vector3, to: Vector3, color: Color, seconds := 0.3, width := 0.16) -> FxLightning:
	var bolt := FxLightning.new()
	bolt.setup(from, to, color, seconds, width)
	_stage(at).add_child(bolt)
	return bolt


## Vulto do personagem na pose de agora, que se desfaz no lugar.
static func silhouette(character: CharacterModel, color: Color, seconds := 0.55) -> void:
	var ghost := Node3D.new()
	_stage(character).add_child(ghost)
	var material := MonsterVisual.ethereal(color, color.lerp(Color.WHITE, 0.4), 1.0)
	material.next_pass = null
	for mesh: MeshInstance3D in character.skeleton.find_children("*", "MeshInstance3D", true, false):
		# Sem tela, como nos testes, o esqueleto não chega à placa de vídeo e não há pose para copiar.
		if mesh.get_skin_reference() == null or not mesh.get_skin_reference().get_skeleton().is_valid() or not mesh.is_visible_in_tree():
			continue
		var copy := MeshInstance3D.new()
		copy.mesh = mesh.bake_mesh_from_current_skeleton_pose()
		copy.material_override = material
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.add_child(copy)
		copy.global_transform = mesh.global_transform
	var tween := ghost.create_tween().set_parallel()
	for copy: MeshInstance3D in ghost.get_children():
		tween.tween_property(copy, "transparency", 1.0, seconds).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(ghost.queue_free)


# --- Apoio -----------------------------------------------------------------------------------


static func _is_light() -> bool:
	return GraphicsQuality.profile == GraphicsQuality.Profile.LIGHT


## O mapa em que "at" está. Os efeitos ficam nele, e não em quem os soltou.
static func _stage(at: Node3D) -> Node:
	var node: Node = at
	while node != null and not node.is_in_group("maps"):
		node = node.get_parent()
	return node if node != null else at.get_parent()


static func _burst_node(stage: Node, kind: String) -> CPUParticles3D:
	var ready: Array = _bursts.get(kind, []).filter(func(node: Variant) -> bool: return is_instance_valid(node) and node.is_inside_tree())
	_bursts[kind] = ready
	for node: CPUParticles3D in ready:
		if not node.emitting:
			return node
	if ready.size() >= BURSTS_PER_KIND:
		_next_burst[kind] = (_next_burst.get(kind, 0) + 1) % ready.size()
		return ready[_next_burst[kind]]
	var rules: Dictionary = KINDS[kind]
	var node := CPUParticles3D.new()
	node.emitting = false
	node.one_shot = true
	node.explosiveness = 0.92
	node.lifetime = rules["life"]
	node.lifetime_randomness = 0.35
	node.gravity = Vector3.DOWN * rules["gravity"]
	node.damping_min = rules.get("damping", 0.0)
	node.damping_max = node.damping_min
	node.mesh = _mesh(rules.get("mesh", "quad"))
	node.material_override = _particle_material(kind)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.particle_flag_align_y = rules.get("mesh", "") == "streak"
	node.particle_flag_rotate_y = false
	node.angle_min = 0.0 if node.particle_flag_align_y else -180.0
	node.angle_max = 0.0 if node.particle_flag_align_y else 180.0
	node.angular_velocity_min = -260.0 if rules.has("mesh") and not node.particle_flag_align_y else -40.0
	node.angular_velocity_max = -node.angular_velocity_min
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.85), Color(1, 1, 1, 0)])
	node.color_ramp = fade
	var size := Curve.new()
	if rules.has("grow"):
		size.add_point(Vector2(0, 0.35))
		size.add_point(Vector2(1, 1))
	else:
		size.add_point(Vector2(0, 1))
		size.add_point(Vector2(0.6, 0.85))
		size.add_point(Vector2(1, 0.1))
	node.scale_amount_curve = size
	stage.add_child(node)
	ready.append(node)
	return node


static func _particle_material(kind: String) -> Material:
	var key := "particle " + kind
	if _looks.has(key):
		return _looks[key]
	var rules: Dictionary = KINDS[kind]
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if rules.has("texture"):
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_texture = load(TEXTURES % rules["texture"])
		material.disable_fog = rules["add"]
		if rules["add"]:
			material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		if not rules.has("mesh"):
			material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			material.billboard_keep_scale = true
	else:
		material.roughness = 0.8
		material.metallic = 0.7 if kind == "gear" else 0.0
	_looks[key] = material
	return material


static func _sprite(sprite: String, color: Color) -> Material:
	var key := "%s %s" % [sprite, color.to_html(false)]
	if not _looks.has(key):
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		material.billboard_keep_scale = true
		material.disable_fog = true
		material.albedo_texture = load(TEXTURES % sprite)
		material.albedo_color = Color(color, 1.0).lerp(Color.WHITE, 0.3)
		_looks[key] = material
	return _looks[key]


## Luz para fitas e raios: forte no meio da largura e apagada nas bordas, com a cor de cada vértice.
static func strip_material() -> StandardMaterial3D:
	if not _looks.has("strip"):
		var across := GradientTexture2D.new()
		across.gradient = Gradient.new()
		across.gradient.offsets = PackedFloat32Array([0.0, 0.32, 0.5, 0.68, 1.0])
		across.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.45), Color.WHITE, Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
		across.width = 32
		across.height = 4
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.disable_fog = true
		material.albedo_texture = across
		_looks["strip"] = material
	return _looks["strip"]


static func _flip_material(kind: String) -> ShaderMaterial:
	var key := "flip " + kind
	if not _looks.has(key):
		var rules: Array = FLIPS[kind]
		var material := ShaderMaterial.new()
		material.shader = FLIP_ADD if rules[5] else FLIP_MIX
		material.set_shader_parameter("sheet", load(TEXTURES % ("quadros_" + rules[0])))
		material.set_shader_parameter("columns", float(rules[1]))
		material.set_shader_parameter("rows", float(rules[2]))
		material.set_shader_parameter("frames", float(rules[3]))
		material.set_shader_parameter("tinted", rules[6])
		_looks[key] = material
	return _looks[key]


static func _mark_material(kind: String) -> ShaderMaterial:
	var key := "mark " + kind
	if not _looks.has(key):
		var material := ShaderMaterial.new()
		material.shader = MARK_SHADER
		material.set_shader_parameter("mark_texture", load(TEXTURES % MARKS[kind][0]))
		material.set_shader_parameter("body_color", MARKS[kind][1])
		_looks[key] = material
	return _looks[key]


static func _mesh(shape: String) -> Mesh:
	if _meshes.has(shape):
		return _meshes[shape]
	var tool := MeshKit.begin()
	match shape:
		"streak":
			# Dois planos cruzados ao longo do movimento.
			var plane := QuadMesh.new()
			plane.size = Vector2(0.075, 0.5)
			var cross := SurfaceTool.new()
			cross.begin(Mesh.PRIMITIVE_TRIANGLES)
			cross.append_from(plane, 0, Transform3D.IDENTITY)
			cross.append_from(plane, 0, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO))
			_meshes[shape] = cross.commit()
			return _meshes[shape]
		"shard":
			MeshKit.crystal(tool, Vector3.DOWN * 0.05, Vector3.UP, 0.13, 0.05, Color.WHITE)
		"leaf":
			var tip := Vector3(0, 0.1, 0)
			var foot := Vector3(0, -0.09, 0)
			for side: float in [-1.0, 1.0]:
				MeshKit.triangle(tool, foot, Vector3(side * 0.045, 0.0, 0.018), tip, Color.WHITE)
		"gear":
			_meshes[shape] = Steampunk.gear_mesh(0.11, 8, 0.035)
			return _meshes[shape]
		_:
			_meshes[shape] = QuadMesh.new()
			return _meshes[shape]
	_meshes[shape] = tool.commit()
	return _meshes[shape]
