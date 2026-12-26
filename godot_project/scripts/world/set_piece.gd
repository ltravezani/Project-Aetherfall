class_name SetPiece
extends Node3D
## Conjuntos grandes montados por código: autômato caído, dirigível destroçado, ruínas, torres de extração...
## MapDetail espalha estas peças pelos vazios de cada mapa.

## Tipo -> metros livres de que precisa em volta do centro.
const REACH: Dictionary[String, float] = {
	"colossus": 5.5, "airship": 9.0, "derrick": 4.0, "crane": 4.5, "ruin": 6.0, "gateway": 5.0, "pump": 3.5, "camp": 5.0,
	"graves": 4.5, "sunken_gear": 4.0, "hollow_log": 4.5, "rune_ring": 5.5, "wagon": 3.5, "column_fallen": 4.0,
	"sarcophagi": 4.0, "cage": 2.5, "foundry": 4.0, "bone_heap": 2.5, "ice_spikes": 4.0,
}
const RANGE := 85.0
const WOOD := Color("#6e4a34")
const RUST := Color(0.36, 0.17, 0.1)

## Formas prontas, por tipo, variação e tema.
static var _built: Dictionary[String, Dictionary] = {}
static var _flame: ShaderMaterial

var kind := "ruin"
var variation := 0
## "id", "stone" (cor), "glow" (cor), "cloth" (cor), "snow" e "moss" (verdadeiro ou falso).
var theme := {}

var _rng := RandomNumberGenerator.new()
var _tools: Dictionary[String, SurfaceTool] = {}
## [tamanho, posição, giro] de cada caixa de colisão.
var _boxes: Array[Array] = []
## [tipo, ...] de cada luz, fumaça, fogo ou engrenagem.
var _extras: Array[Array] = []
var _gears: Array[Array] = []


static func create(piece: String, look: Dictionary, number: int) -> SetPiece:
	var node := SetPiece.new()
	node.kind = piece
	node.theme = look
	node.variation = number
	node.name = piece.to_pascal_case()
	return node


func _ready() -> void:
	var key := "%s|%d|%s" % [kind, variation, theme["id"]]
	if not _built.has(key):
		_rng.seed = hash(key)
		call("_build_" + kind)
		var mesh := ArrayMesh.new()
		for look in _tools:
			_tools[look].set_material(_material(look))
			_tools[look].commit(mesh)
		_built[key] = {"mesh": mesh, "boxes": _boxes, "extras": _extras}
		_tools = {}
	var parts := _built[key]
	var body_mesh := MeshInstance3D.new()
	body_mesh.mesh = parts["mesh"]
	body_mesh.visibility_range_end = RANGE
	add_child(body_mesh)
	var body := StaticBody3D.new()
	body.collision_layer = NatureProp.OBJECT_LAYER
	body.collision_mask = 0
	for box: Array in parts["boxes"]:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = box[0]
		shape.position = box[1]
		shape.rotation.y = box[2]
		body.add_child(shape)
	add_child(body)
	for extra: Array in parts["extras"]:
		_add_extra(extra)
	set_process(not _gears.is_empty())


func _process(delta: float) -> void:
	for gear in _gears:
		(gear[0] as Node3D).rotate_object_local(Vector3.BACK, gear[1] * delta)


func _add_extra(extra: Array) -> void:
	match extra[0]:
		"light":
			var light := OmniLight3D.new()
			light.position = extra[1]
			light.light_color = extra[2]
			light.omni_range = extra[3]
			light.light_energy = extra[4]
			light.light_specular = 0.2
			light.distance_fade_enabled = true
			light.distance_fade_begin = 26.0
			light.distance_fade_length = 9.0
			add_child(light)
		"smoke":
			Steampunk.add_plume(self, extra[1], extra[2])
		"fire":
			if _flame == null:
				_flame = MonsterVisual.ethereal(Color("#ff6a1a"), Color("#ffd98a"), 1.6)
			var fire := MonsterVisual.blob(self, extra[1], extra[2], _flame, MonsterVisual.cone(1.0, 0.5))
			fire.visibility_range_end = 60.0
		"gear":
			var gear := MeshInstance3D.new()
			gear.mesh = Steampunk.gear_mesh(extra[1], extra[2], extra[3])
			gear.material_override = Steampunk.metal_material(extra[4])
			gear.transform = extra[5]
			gear.visibility_range_end = 60.0
			add_child(gear)
			_gears.append([gear, extra[6]])


# --- Ferramentas -----------------------------------------------------------------------------


func _on(look: String) -> SurfaceTool:
	if not _tools.has(look):
		_tools[look] = MeshKit.begin()
	return _tools[look]


func _material(look: String) -> Material:
	match look:
		"stone":
			return MapLook.stone_material(theme["stone"], 0.34)
		"iron":
			return Steampunk.metal_material(Steampunk.IRON)
		"brass":
			return Steampunk.metal_material(Steampunk.BRASS.darkened(0.15))
		"copper":
			return Steampunk.metal_material(Steampunk.COPPER)
		"rust":
			return Steampunk.metal_material(RUST)
		"glow":
			return MeshKit.matte(theme["glow"], 1.7)
		"snow":
			var snow := ShaderMaterial.new()
			snow.shader = preload("res://assets/shaders/snow.gdshader")
			return snow
		"ice":
			return _ice_material()
		"ember":
			var ember := MeshKit.matte(Color("#ffb060"), 2.2)
			ember.vertex_color_use_as_albedo = false
			return ember
	return MeshKit.matte(Color.WHITE)


static func _ice_material() -> StandardMaterial3D:
	var ice := MeshKit.matte(Color.WHITE)
	ice.emission_enabled = true
	ice.emission = Color("#2f7fb8")
	ice.emission_energy_multiplier = 0.25
	ice.rim_enabled = true
	ice.rim = 0.7
	return ice


func _shade(color: Color, amount := 0.3) -> Color:
	return color.darkened(_rng.randf() * amount)


func _box(look: String, at: Vector3, size: Vector3, turn := Vector3.ZERO, color := Color.WHITE) -> void:
	MeshKit.box(_on(look), Transform3D(Basis.from_euler(turn), at), size, color)


func _solid(size: Vector3, at: Vector3, yaw := 0.0) -> void:
	_boxes.append([size, at, yaw])


## Blocos caídos em volta de um ponto.
func _rubble(center: Vector3, spread: float, count: int, size := 0.5) -> void:
	for i in count:
		var spot := center + Vector3(_rng.randf_range(-spread, spread), 0.0, _rng.randf_range(-spread, spread))
		var wide := size * _rng.randf_range(0.4, 1.1)
		_box("stone", spot + Vector3.UP * wide * 0.2, Vector3(wide * 1.3, wide * 0.7, wide), Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf() * TAU, _rng.randf_range(-0.4, 0.4)), _shade(Color.WHITE, 0.35))


## O que a natureza pôs por cima: neve, musgo ou nada.
func _cover(at: Vector3, wide: float, deep: float) -> void:
	if theme["snow"]:
		_box("snow", at + Vector3.UP * 0.07, Vector3(wide + 0.08, 0.16, deep + 0.08), Vector3(0, _rng.randf_range(-0.04, 0.04), 0))
	elif theme["moss"]:
		for i in ceili(wide):
			var bit := _rng.randf_range(0.25, 0.6)
			MeshKit.lathe(_on("plain"), [Vector2(bit, 0.0), Vector2(bit * 0.8, bit * 0.22), Vector2(0.0, bit * 0.32)], 7, _shade(Color("#3f6b4a")), at + Vector3(_rng.randf_range(-0.5, 0.5) * wide, -0.03, _rng.randf_range(-0.4, 0.4) * deep))


## Parede em fiadas de blocos; "heights" dá quantas fiadas sobram em cada metro.
func _wall(from: Vector3, yaw: float, heights: PackedInt32Array, thick := 0.7) -> void:
	var along := Vector3.RIGHT.rotated(Vector3.UP, yaw)
	for i in heights.size():
		var spot := from + along * (i + 0.5) * 1.1
		for row in heights[i]:
			_box("stone", spot + Vector3.UP * (0.3 + row * 0.6) + along * (0.18 if row % 2 == 0 else -0.18), Vector3(1.08, 0.58, thick + _rng.randf_range(-0.06, 0.08)), Vector3(0, yaw + _rng.randf_range(-0.03, 0.03), 0), _shade(Color.WHITE, 0.3))
		if heights[i] > 0:
			_cover(spot + Vector3.UP * heights[i] * 0.6, 1.0, thick)
			_solid(Vector3(1.3, maxf(heights[i] * 0.6, 1.2), thick + 0.2), spot + Vector3.UP * maxf(heights[i] * 0.3, 0.6), yaw)


func _gear_part(look: String, radius: float, teeth: int, thick: float, place: Transform3D) -> void:
	_on(look).append_from(Steampunk.gear_mesh(radius, teeth, thick), 0, place)


# --- Peças -----------------------------------------------------------------------------------


## Autômato gigante sentado, com o peito aberto e um olho ainda aceso.
func _build_colossus() -> void:
	var iron := _on("iron")
	var brass := _on("brass")
	var rust := _on("rust")
	MeshKit.lathe(rust, [Vector2(1.0, 0.1), Vector2(1.55, 0.7), Vector2(1.75, 2.0), Vector2(1.5, 3.1), Vector2(0.7, 3.6), Vector2(0.0, 3.65)], 16)
	for y: float in [0.8, 2.0, 3.0]:
		MeshKit.lathe(brass, [Vector2(1.5, y - 0.1), Vector2(1.84, y - 0.08), Vector2(1.84, y + 0.08), Vector2(1.5, y + 0.1)], 16)
	for i in 10:
		var angle := TAU * i / 10.0
		MeshKit.lathe(brass, [Vector2(0.11, 0.0), Vector2(0.08, 0.07), Vector2(0.0, 0.09)], 6, Color.WHITE, Vector3(cos(angle) * 1.55, 3.0, sin(angle) * 1.55))
	# Peito: fornalha com engrenagem.
	_gear_part("brass", 0.85, 12, 0.2, Transform3D(Basis(), Vector3(0, 1.95, 1.72)))
	_box("glow", Vector3(0, 1.95, 1.62), Vector3(0.7, 0.7, 0.1))
	# Cabeça tombada para o lado.
	var tilt := Basis(Vector3.BACK, 0.32)
	var neck := Vector3(0.25, 3.75, 0.35)
	_on("iron").append_from(_dome(0.85, 0.95), 0, Transform3D(tilt, neck))
	MeshKit.box(brass, Transform3D(tilt, neck + tilt * Vector3(0, 0.05, 0.1)), Vector3(1.6, 0.24, 1.6))
	for side: float in [-0.32, 0.32]:
		MeshKit.box(_on("glow") if side > 0.0 else iron, Transform3D(tilt, neck + tilt * Vector3(side, 0.35, 0.78)), Vector3(0.3, 0.2, 0.14))
	MeshKit.tube(iron, [neck + tilt * Vector3(0, 1.0, 0), neck + tilt * Vector3(0, 1.45, -0.1)], [0.1, 0.16], 8)
	# Braços largados e pernas esticadas.
	for side: float in [-1.0, 1.0]:
		var shoulder := Vector3(side * 1.75, 2.8, 0)
		var elbow := Vector3(side * 2.9, 1.3, 0.7)
		var hand := Vector3(side * 2.7, 0.35, 2.4) if side > 0.0 else Vector3(side * 3.7, 0.3, 1.6)
		MeshKit.lathe(brass, [Vector2(0.0, -0.55), Vector2(0.5, -0.35), Vector2(0.62, 0.0), Vector2(0.45, 0.4), Vector2(0.0, 0.55)], 10, Color.WHITE, shoulder)
		MeshKit.tube(iron, [shoulder, elbow], [0.32, 0.26], 9)
		MeshKit.lathe(rust, [Vector2(0.0, -0.4), Vector2(0.42, 0.0), Vector2(0.0, 0.4)], 9, Color.WHITE, elbow)
		MeshKit.tube(iron, [elbow, hand], [0.3, 0.42], 9)
		for k in 4:
			var finger := hand + Vector3(side * (k - 1.5) * 0.22, 0, 0.3)
			MeshKit.tube(brass, [finger, finger + Vector3(0, 0.05, 0.5), finger + Vector3(0, -0.25, 0.8)], [0.11, 0.1, 0.05], 6)
		MeshKit.tube(iron, [Vector3(side * 0.8, 0.6, 0.8), Vector3(side * 1.2, 1.1, 2.3), Vector3(side * 1.3, 0.35, 3.8)], [0.4, 0.36, 0.3], 9)
		_box("rust", Vector3(side * 1.3, 0.35, 4.1), Vector3(0.9, 0.7, 1.1), Vector3(-0.3, side * 0.2, 0))
		_box("brass", Vector3(side * 1.2, 1.15, 2.3), Vector3(0.7, 0.5, 0.5), Vector3(-0.3, 0, 0))
		_solid(Vector3(1.4, 1.4, 4.4), Vector3(side * 1.4, 0.7, 2.4))
		_solid(Vector3(1.6, 1.6, 1.8), Vector3(side * 3.0, 0.8, 1.2))
	_cover(Vector3(-0.4, 3.55, -0.4), 1.6, 1.2)
	_rubble(Vector3(-2.2, 0, -1.6), 1.3, 7)
	_solid(Vector3(3.4, 4.0, 3.2), Vector3(0, 2.0, 0))
	_extras.append(["light", Vector3(0, 2.0, 2.8), theme["glow"], 8.0, 1.8])
	_extras.append(["smoke", Vector3(-1.0, 3.2, -0.6), false])
	_ice_over(Vector3(-1.4, 0, 1.9), 5)


## Meia esfera sem índices, para poder se juntar às outras formas.
func _dome(radius: float, height: float) -> ArrayMesh:
	var tool := MeshKit.begin()
	var profile := PackedVector2Array()
	for i in 7:
		var angle := PI / 2.0 * i / 6.0
		profile.append(Vector2(cos(angle) * radius, sin(angle) * height))
	MeshKit.lathe(tool, profile, 16)
	return tool.commit()


## No gelo, cristais crescem por cima da peça.
func _ice_over(at: Vector3, count: int) -> void:
	if not theme["snow"]:
		return
	for i in count:
		var way := Vector3(_rng.randf_range(-0.6, 0.6), 1.0, _rng.randf_range(-0.6, 0.6)).normalized()
		MeshKit.crystal(_on("ice"), at + Vector3(way.x, -0.05, way.z) * 0.8, way, _rng.randf_range(0.8, 2.2), 0.18, Color("#5f98c8"))


## Dirigível caído de lado: costelas do casco, balão rasgado, hélice que ainda gira.
func _build_airship() -> void:
	var wood := _on("plain")
	var brass := _on("brass")
	# Casco: quilha, costelas e tábuas com falhas.
	MeshKit.tube(wood, [Vector3(-6.2, 1.6, 0.4), Vector3(-5.0, 0.4, 0.2), Vector3(0, 0.1, 0), Vector3(4.6, 0.3, 0), Vector3(6.4, 1.5, -0.2)], [0.18, 0.26, 0.3, 0.26, 0.14], 7, WOOD.darkened(0.3))
	for i in 9:
		var x := -4.8 + i * 1.2
		var wide := 1.9 * sqrt(maxf(0.1, 1.0 - pow(x / 6.2, 2.0)))
		for side: float in [-1.0, 1.0]:
			if side > 0.0 and i in [3, 4]:
				continue
			MeshKit.tube(wood, [Vector3(x, 0.15, 0), Vector3(x, 0.5, side * wide * 0.75), Vector3(x, 1.5, side * wide), Vector3(x, 2.3, side * wide * 0.95)], [0.13, 0.12, 0.1, 0.07], 6, _shade(WOOD))
			for row in 5:
				if _rng.randf() < 0.24:
					continue
				var out: float = [0.55, 0.86, 1.0, 1.02, 0.98][row]
				_box("plain", Vector3(x + 0.6, 0.38 + row * 0.42, side * wide * out), Vector3(1.22, 0.36, 0.09), Vector3(side * [0.9, 0.5, 0.15, 0.0, -0.05][row], _rng.randf_range(-0.05, 0.05), _rng.randf_range(-0.04, 0.04)), _shade(WOOD, 0.4))
	for i in 7:
		_box("plain", Vector3(-3.8 + i * 1.1, 0.9, 0), Vector3(0.9, 0.08, 2.4), Vector3(0, 0, _rng.randf_range(-0.1, 0.1)), _shade(WOOD.lightened(0.1), 0.35))
	# Balão: aros de latão e panos rasgados, caídos atrás do casco.
	for i in 6:
		var x := -5.0 + i * 2.0
		var tall := 3.6 * sqrt(maxf(0.12, 1.0 - pow(x / 6.4, 2.0)))
		var hoop := PackedVector3Array()
		var radii := PackedFloat32Array()
		for k in 9:
			var angle := PI * k / 8.0
			hoop.append(Vector3(x, sin(angle) * tall, -4.6 + cos(angle) * tall * 0.8))
			radii.append(0.08)
		MeshKit.tube(brass, hoop, radii, 6)
		if i == 5:
			break
		var next := 3.6 * sqrt(maxf(0.12, 1.0 - pow((x + 2.0) / 6.4, 2.0)))
		for k in 8:
			if _rng.randf() < 0.42:
				continue
			var a := PI * k / 8.0
			var b := PI * (k + 1) / 8.0
			var corners := [Vector3(x, sin(a) * tall, -4.6 + cos(a) * tall * 0.8), Vector3(x + 2.0, sin(a) * next, -4.6 + cos(a) * next * 0.8), Vector3(x + 2.0, sin(b) * next, -4.6 + cos(b) * next * 0.8), Vector3(x, sin(b) * tall, -4.6 + cos(b) * tall * 0.8)]
			var cloth := _shade(theme["cloth"], 0.3)
			MeshKit.quad(wood, corners[0], corners[1], corners[2], corners[3], cloth)
			MeshKit.quad(wood, corners[3], corners[2], corners[1], corners[0], cloth.darkened(0.45))
	# Motor e hélice na popa.
	_box("iron", Vector3(5.2, 1.5, 0), Vector3(1.5, 1.3, 1.5), Vector3(0, 0, 0.1))
	MeshKit.tube(_on("copper"), [Vector3(4.8, 2.1, 0.4), Vector3(4.8, 3.2, 0.5), Vector3(5.2, 3.5, 0.5)], [0.17, 0.17, 0.2], 8)
	_box("glow", Vector3(5.2, 1.4, 0.77), Vector3(0.6, 0.35, 0.06))
	_extras.append(["gear", 1.5, 6, 0.12, Steampunk.BRASS, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(6.2, 1.8, 0)), 0.5])
	_extras.append(["smoke", Vector3(5.2, 3.7, 0.5), true])
	_extras.append(["light", Vector3(5.0, 1.8, 1.9), theme["glow"], 7.0, 1.6])
	_cover(Vector3(-1.0, 0.95, 0), 3.0, 1.6)
	_ice_over(Vector3(-4.4, 0, 2.0), 6)
	_solid(Vector3(12.6, 2.4, 3.6), Vector3(0.2, 1.2, 0))
	_solid(Vector3(11.0, 3.0, 4.8), Vector3(0, 1.5, -4.6))


## Torre de treliça que queima o gás do subsolo no topo.
func _build_derrick() -> void:
	var iron := _on("iron")
	const TALL := 9.0
	for level in 6:
		var low := TALL * level / 6.0
		var high := TALL * (level + 1) / 6.0
		var a := lerpf(1.9, 0.55, level / 6.0)
		var b := lerpf(1.9, 0.55, (level + 1) / 6.0)
		for k in 4:
			var from := Vector3.RIGHT.rotated(Vector3.UP, PI / 4.0 + k * PI / 2.0)
			var to := Vector3.RIGHT.rotated(Vector3.UP, PI / 4.0 + (k + 1) * PI / 2.0)
			MeshKit.tube(iron, [from * a + Vector3.UP * low, from * b + Vector3.UP * high], [0.11, 0.1], 5)
			MeshKit.tube(iron, [from * a + Vector3.UP * low, to * b + Vector3.UP * high], [0.05, 0.05], 4)
			MeshKit.tube(_on("rust"), [from * b + Vector3.UP * high, to * b + Vector3.UP * high], [0.07, 0.07], 4)
	for k in 4:
		var foot := Vector3.RIGHT.rotated(Vector3.UP, PI / 4.0 + k * PI / 2.0) * 1.9
		_box("stone", foot + Vector3.UP * 0.2, Vector3(0.9, 0.6, 0.9), Vector3(0, _rng.randf(), 0))
	MeshKit.tube(_on("copper"), [Vector3(0, 0, 0), Vector3(0, TALL + 0.7, 0)], [0.24, 0.2], 9)
	MeshKit.lathe(_on("brass"), [Vector2(0.2, TALL + 0.4), Vector2(0.5, TALL + 0.8), Vector2(0.36, TALL + 0.8), Vector2(0.0, TALL + 0.6)], 10)
	MeshKit.lathe(_on("brass"), [Vector2(0.7, 0.0), Vector2(0.7, 0.8), Vector2(0.4, 1.1), Vector2(0.0, 1.1)], 12)
	_extras.append(["gear", 0.75, 10, 0.16, Steampunk.BRASS, Transform3D(Basis(), Vector3(0.0, 1.5, 0.9)), 0.8])
	_extras.append(["gear", 0.45, 8, 0.16, Steampunk.COPPER, Transform3D(Basis(), Vector3(1.05, 1.8, 0.9)), -1.33])
	_extras.append(["fire", Vector3(0, TALL + 1.5, 0), Vector3(0.7, 1.7, 0.7)])
	_extras.append(["light", Vector3(0, 3.0, 2.0), Color("#ff9a45"), 11.0, 1.7])
	_extras.append(["smoke", Vector3(0, TALL + 2.2, 0), true])
	_cover(Vector3(0, 1.1, 0), 0.9, 0.9)
	_solid(Vector3(3.0, 5.0, 3.0), Vector3(0, 2.5, 0))


## Guindaste de madeira com corrente e uma carga esquecida.
func _build_crane() -> void:
	var wood := _on("plain")
	_box("stone", Vector3(0, 0.25, 0), Vector3(2.4, 0.6, 2.4))
	MeshKit.tube(wood, [Vector3(0, 0.3, 0), Vector3(0.1, 6.2, 0)], [0.24, 0.18], 8, WOOD)
	MeshKit.tube(wood, [Vector3(-1.6, 4.6, 0), Vector3(4.0, 6.4, 0)], [0.16, 0.12], 7, _shade(WOOD))
	MeshKit.tube(wood, [Vector3(0, 2.6, 0), Vector3(2.0, 5.7, 0)], [0.11, 0.11], 6, _shade(WOOD))
	MeshKit.tube(_on("iron"), [Vector3(3.9, 6.3, 0), Vector3(3.9, 2.0, 0)], [0.04, 0.04], 5)
	for i in 9:
		_box("iron", Vector3(3.9, 2.2 + i * 0.45, 0), Vector3(0.18, 0.24, 0.07), Vector3(0, i * PI / 2.0, 0))
	_box("rust", Vector3(-1.5, 4.0, 0), Vector3(1.0, 1.1, 1.0), Vector3(0, 0.1, 0.2))
	_gear_part("brass", 1.1, 14, 0.24, Transform3D(Basis(Vector3.UP, 0.7), Vector3(3.9, 1.3, 0)))
	_extras.append(["gear", 0.6, 10, 0.14, Steampunk.BRASS, Transform3D(Basis(), Vector3(0.1, 1.5, 0.35)), 0.25])
	for i in 4:
		_box("plain", Vector3(-1.6 + (i % 2) * 0.95, 0.4 + floorf(i / 3.0) * 0.82, 2.0), Vector3(0.85, 0.8, 0.85), Vector3(0, _rng.randf_range(-0.3, 0.3), 0), _shade(WOOD.lightened(0.08)))
	_cover(Vector3(-1.2, 0.82, 2.0), 1.5, 0.7)
	_solid(Vector3(2.4, 3.0, 2.4), Vector3(0, 1.5, 0))
	_solid(Vector3(1.9, 1.4, 1.0), Vector3(-1.15, 0.7, 2.0))
	_solid(Vector3(1.4, 2.4, 1.4), Vector3(3.9, 1.2, 0))


## Canto de uma casa ou capela em ruínas, com janela em arco.
func _build_ruin() -> void:
	var left := PackedInt32Array()
	for i in 6:
		left.append(clampi(6 - i + _rng.randi_range(-1, 1), 0, 7))
	var right := PackedInt32Array()
	for i in 5:
		right.append(clampi(6 - i + _rng.randi_range(-1, 1), 0, 7))
	right[2] = 1
	_wall(Vector3(-3.4, 0, -2.6), 0.0, left)
	_wall(Vector3(-3.4, 0, -2.6), -PI / 2.0, right)
	# Arco da janela, onde a parede baixa.
	for i in 7:
		var angle := PI * i / 6.0
		_box("stone", Vector3(-3.4, 2.2 + sin(angle) * 1.0, 0.15 + cos(angle) * 0.95), Vector3(0.75, 0.42, 0.42), Vector3(-angle, 0, 0), _shade(Color.WHITE, 0.2))
	for i in 5:
		for k in 5:
			if _rng.randf() < 0.55:
				_box("stone", Vector3(-2.2 + i * 1.1, 0.03, -1.4 + k * 1.1), Vector3(1.05, 0.1, 1.05), Vector3(0, _rng.randf_range(-0.08, 0.08), 0), _shade(Color.WHITE, 0.45))
	MeshKit.tube(_on("plain"), [Vector3(-2.6, 3.4, -2.2), Vector3(1.6, 0.2, 0.6)], [0.15, 0.14], 6, _shade(WOOD, 0.5))
	MeshKit.tube(_on("plain"), [Vector3(-3.0, 2.7, -0.8), Vector3(0.4, 0.15, 2.2)], [0.13, 0.12], 6, _shade(WOOD, 0.5))
	_rubble(Vector3(1.6, 0, 1.2), 2.2, 13, 0.6)
	_candles(Vector3(-2.5, 0.05, -1.7), 6)
	_ice_over(Vector3(2.2, 0, -1.8), 4)


func _candles(at: Vector3, count: int) -> void:
	for i in count:
		var foot := at + Vector3(_rng.randf_range(-0.45, 0.45), 0, _rng.randf_range(-0.45, 0.45))
		var tall := _rng.randf_range(0.14, 0.45)
		MeshKit.lathe(_on("plain"), [Vector2(0.1, 0.0), Vector2(0.07, 0.05), Vector2(0.065, tall), Vector2(0.0, tall)], 7, Color("#cbb795"), foot)
		MeshKit.lathe(_on("ember"), [Vector2(0.0, 0.0), Vector2(0.04, 0.06), Vector2(0.0, 0.18)], 6, Color("#ffb45a"), foot + Vector3.UP * tall)
	_extras.append(["light", at + Vector3(0.3, 0.8, 0.5), Color("#ffa552"), 5.0, 1.3])


## Portal de pedra partido, com uma engrenagem presa no arco.
func _build_gateway() -> void:
	for side: float in [-1.0, 1.0]:
		var rows := 7 if side < 0.0 else 5
		for row in rows:
			_box("stone", Vector3(side * 2.4, 0.35 + row * 0.68, 0), Vector3(1.4, 0.66, 1.3) * (1.0 - row * 0.012), Vector3(0, _rng.randf_range(-0.06, 0.06), 0), _shade(Color.WHITE, 0.25))
		_solid(Vector3(1.6, 4.0, 1.5), Vector3(side * 2.4, 2.0, 0))
	for i in 5:
		var angle := PI - i * 0.36
		_box("stone", Vector3(cos(angle) * 2.4, 4.9 + sin(angle) * 1.9, 0), Vector3(0.85, 0.9, 1.15), Vector3(0, 0, angle - PI), _shade(Color.WHITE, 0.2))
	_cover(Vector3(2.4, 3.7, 0), 1.3, 1.2)
	_gear_part("brass", 1.0, 12, 0.22, Transform3D(Basis(Vector3.BACK, 0.2), Vector3(-2.3, 4.1, 0.75)))
	_box("glow", Vector3(-2.4, 2.2, 0.68), Vector3(0.12, 1.5, 0.05))
	_box("glow", Vector3(-2.4, 2.5, 0.68), Vector3(0.5, 0.1, 0.05), Vector3(0, 0, 0.6))
	_box("glow", Vector3(2.4, 1.8, 0.68), Vector3(0.12, 1.2, 0.05))
	_extras.append(["light", Vector3(0, 2.4, 1.6), theme["glow"], 8.0, 1.5])
	_rubble(Vector3(1.6, 0, 1.6), 1.8, 10, 0.7)
	_ice_over(Vector3(-3.4, 0, 0.6), 4)


## Bomba a vapor em funcionamento: volante girando, caldeira e canos.
func _build_pump() -> void:
	_box("stone", Vector3(0, 0.15, 0), Vector3(4.2, 0.4, 2.8))
	var iron := _on("iron")
	var brass := _on("brass")
	MeshKit.lathe(_on("copper"), [Vector2(0.75, 0.3), Vector2(0.95, 0.5), Vector2(0.95, 2.0), Vector2(0.6, 2.5), Vector2(0.0, 2.6)], 14, Color.WHITE, Vector3(-1.2, 0, 0))
	for y: float in [0.7, 1.9]:
		MeshKit.lathe(brass, [Vector2(0.9, y - 0.07), Vector2(1.03, y), Vector2(0.9, y + 0.07)], 14, Color.WHITE, Vector3(-1.2, 0, 0))
	_box("glow", Vector3(-1.2, 0.95, 0.95), Vector3(0.5, 0.35, 0.08))
	MeshKit.tube(iron, [Vector3(-1.2, 2.5, 0), Vector3(-1.2, 4.2, 0), Vector3(-1.2, 4.3, 0)], [0.17, 0.17, 0.26], 9)
	MeshKit.tube(brass, [Vector3(-0.4, 1.6, 0.3), Vector3(0.4, 1.7, 0.3), Vector3(0.8, 1.2, 0.3), Vector3(0.8, 0.3, 0.3)], [0.13, 0.13, 0.13, 0.13], 8)
	MeshKit.tube(iron, [Vector3(1.4, 0.3, -0.5), Vector3(1.4, 1.75, -0.5)], [0.16, 0.12], 7)
	MeshKit.tube(_on("copper"), [Vector3(1.6, 0.55, 0), Vector3(3.0, 0.5, 0.2), Vector3(3.2, -0.3, 0.2)], [0.2, 0.2, 0.2], 8)
	_extras.append(["gear", 1.35, 18, 0.18, Steampunk.BRASS, Transform3D(Basis(), Vector3(1.4, 1.75, -0.2)), 1.4])
	_extras.append(["gear", 0.5, 8, 0.18, Steampunk.COPPER, Transform3D(Basis(), Vector3(0.0, 2.65, -0.2)), -3.2])
	_extras.append(["smoke", Vector3(-1.2, 4.5, 0), true])
	_extras.append(["light", Vector3(-1.2, 1.2, 1.7), Color("#ff9a45"), 6.0, 1.6])
	_solid(Vector3(4.2, 2.6, 2.8), Vector3(0, 1.3, 0))


## Acampamento abandonado: tenda, fogueira acesa, troncos e bagagem.
func _build_camp() -> void:
	var plain := _on("plain")
	var cloth: Color = theme["cloth"]
	for side: float in [-1.0, 1.0]:
		var corners := [Vector3(-2.6, 2.3, -3.4), Vector3(-2.6, 2.4, 0.0), Vector3(-2.6 + side * 1.6, 0, 0.1), Vector3(-2.6 + side * 1.5, 0, -3.5)]
		if side < 0.0:
			corners.reverse()
		MeshKit.quad(plain, corners[0], corners[1], corners[2], corners[3], cloth)
		corners.reverse()
		MeshKit.quad(plain, corners[0], corners[1], corners[2], corners[3], cloth.darkened(0.5))
		MeshKit.tube(plain, [Vector3(-2.6 + side * 1.75, -0.1, 0.1), Vector3(-2.6 - side * 0.2, 2.7, 0.0)], [0.06, 0.05], 6, WOOD)
	MeshKit.triangle(plain, Vector3(-2.6, 2.3, -3.4), Vector3(-1.1, 0, -3.5), Vector3(-4.1, 0, -3.5), cloth.darkened(0.5))
	MeshKit.triangle(plain, Vector3(-2.6, 2.3, -3.4), Vector3(-4.1, 0, -3.5), Vector3(-1.1, 0, -3.5), cloth.darkened(0.2))
	for i in 9:
		var angle := TAU * i / 9.0
		_box("stone", Vector3(1.0 + cos(angle) * 0.75, 0.12, 1.0 + sin(angle) * 0.75), Vector3(0.42, 0.34, 0.34), Vector3(0, -angle, 0), _shade(Color.WHITE))
	for i in 4:
		var way := Vector3.RIGHT.rotated(Vector3.UP, i * 0.8)
		MeshKit.tube(plain, [Vector3(1, 0.1, 1) - way * 0.55, Vector3(1, 0.3, 1) + way * 0.5], [0.09, 0.08], 6, Color("#3a2a22"))
	for spot: Vector3 in [Vector3(1.2, 0.25, 3.2), Vector3(3.2, 0.25, 0.8)]:
		var way := Vector3.RIGHT if spot.z > 2.0 else Vector3.BACK
		MeshKit.tube(plain, [spot - way * 1.0, spot + way * 1.0], [0.27, 0.25], 9, _shade(WOOD))
		_solid(Vector3(2.0, 1.0, 0.6) if spot.z > 2.0 else Vector3(0.6, 1.0, 2.0), spot + Vector3.UP * 0.2)
	for i in 3:
		_box("plain", Vector3(0.2 + i * 0.85, 0.36, -2.4 - (i % 2) * 0.3), Vector3(0.75, 0.72, 0.75), Vector3(0, _rng.randf(), 0), _shade(WOOD.lightened(0.1)))
	MeshKit.lathe(plain, [Vector2(0.5, 0.0), Vector2(0.55, 0.3), Vector2(0.3, 0.75), Vector2(0.12, 0.85), Vector2(0.2, 1.0), Vector2(0.0, 0.95)], 9, _shade(Color("#8a7350")), Vector3(3.1, 0, -1.6))
	# Tripé com panela.
	for i in 3:
		var foot := Vector3(1, 0, 1) + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 3.0 + 0.4) * 1.0
		MeshKit.tube(_on("iron"), [foot, Vector3(1, 2.0, 1)], [0.04, 0.04], 5)
	MeshKit.lathe(_on("iron"), [Vector2(0.0, 0.8), Vector2(0.25, 0.85), Vector2(0.32, 1.1), Vector2(0.28, 1.2), Vector2(0.0, 1.15)], 10, Color.WHITE, Vector3(1, 0, 1))
	_extras.append(["fire", Vector3(1, 0.5, 1), Vector3(0.5, 0.8, 0.5)])
	_extras.append(["light", Vector3(1.4, 1.4, 1.6), Color("#ff9a45"), 9.0, 2.0])
	_extras.append(["smoke", Vector3(1, 1.6, 1), false])
	_solid(Vector3(3.0, 2.0, 3.6), Vector3(-2.6, 1.0, -1.7))
	_solid(Vector3(1.6, 1.2, 1.6), Vector3(1, 0.6, 1))
	_solid(Vector3(2.8, 1.2, 1.3), Vector3(1.1, 0.6, -2.5))


## Cemitério esquecido: lápides tortas, grade de ferro e uma lanterna.
func _build_graves() -> void:
	for i in 7:
		var spot := Vector3(-2.7 + (i % 4) * 1.8, 0, -1.3 + floorf(i / 4.0) * 2.4 + _rng.randf_range(-0.2, 0.2))
		var lean := Vector3(_rng.randf_range(-0.16, 0.16), _rng.randf_range(-0.2, 0.2), _rng.randf_range(-0.16, 0.16))
		if i % 3 == 0:
			_box("stone", spot + Vector3.UP * 0.8, Vector3(0.26, 1.7, 0.24), lean, _shade(Color.WHITE))
			_box("stone", spot + Vector3.UP * 1.1, Vector3(0.95, 0.26, 0.24), lean, _shade(Color.WHITE))
		else:
			_box("stone", spot + Vector3.UP * 0.5, Vector3(0.85, 1.15, 0.24), lean, _shade(Color.WHITE))
			_box("stone", spot + Vector3.UP * 1.12, Vector3(0.6, 0.24, 0.24), lean, _shade(Color.WHITE))
		MeshKit.lathe(_on("plain"), [Vector2(0.75, -0.05), Vector2(0.6, 0.16), Vector2(0.0, 0.24)], 9, _shade(Color("#4a3a30")), spot + Vector3(0, 0, 0.95))
		_cover(spot + Vector3.UP * 1.2, 0.5, 0.2)
		_solid(Vector3(0.9, 1.3, 0.4), spot + Vector3.UP * 0.65)
	for i in 15:
		if _rng.randf() < 0.2:
			continue
		var x := -3.6 + i * 0.5
		MeshKit.tube(_on("iron"), [Vector3(x, 0, -2.7), Vector3(x + _rng.randf_range(-0.08, 0.08), 1.25, -2.7), Vector3(x, 1.45, -2.7)], [0.035, 0.035, 0.0], 4)
	for y: float in [0.35, 1.05]:
		MeshKit.tube(_on("iron"), [Vector3(-3.7, y, -2.7), Vector3(3.5, y, -2.7)], [0.04, 0.04], 4)
	_solid(Vector3(7.3, 1.4, 0.3), Vector3(0, 0.7, -2.7))
	_candles(Vector3(0.9, 0, 0.6), 7)
	_ice_over(Vector3(3.4, 0, 0.4), 3)


## Engrenagem enorme meio enterrada, com terra e entulho em volta.
func _build_sunken_gear() -> void:
	_gear_part("rust", 3.1, 20, 0.6, Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, 0.22) * Basis(Vector3.BACK, 0.3), Vector3(0, 0.75, 0)))
	_gear_part("brass", 1.5, 14, 0.4, Transform3D(Basis(Vector3.UP, 1.2) * Basis(Vector3.RIGHT, -1.25), Vector3(2.4, 0.2, 1.7)))
	for i in 5:
		var wide := _rng.randf_range(0.8, 1.5)
		MeshKit.lathe(_on("snow" if theme["snow"] else "plain"), [Vector2(wide, -0.1), Vector2(wide * 0.7, wide * 0.22), Vector2(0.0, wide * 0.34)], 10, _shade(Color("#4a3d31")), Vector3(-2.6 + i * 1.3, 0, _rng.randf_range(-0.6, 0.6)))
	_rubble(Vector3(-1.6, 0, 1.6), 1.4, 6)
	_ice_over(Vector3(-2.3, 0, 0.8), 4)
	_solid(Vector3(5.8, 2.6, 1.6), Vector3(0, 1.3, 0), 0.25)
	_solid(Vector3(2.0, 0.9, 2.0), Vector3(2.4, 0.45, 1.7))


## Tronco oco caído, coberto de musgo e cogumelos acesos.
func _build_hollow_log() -> void:
	var plain := _on("plain")
	const SIDES := 14
	for i in 5:
		for k in SIDES:
			if i == 2 and k in [2, 3, 4]:
				continue
			var a := TAU * k / SIDES
			var b := TAU * (k + 1) / SIDES
			var low := 1.15 + sin(i * 2.1) * 0.08
			var high := 1.15 + sin((i + 1) * 2.1) * 0.08
			var x := -3.5 + i * 1.4
			for layer: Array in [[1.0, Color("#4c3a30"), false], [0.8, Color("#2a1f1b"), true]]:
				var points := [Vector3(x, 0.95 + sin(a) * low * layer[0], cos(a) * low * layer[0]), Vector3(x + 1.4, 0.95 + sin(a) * high * layer[0], cos(a) * high * layer[0]), Vector3(x + 1.4, 0.95 + sin(b) * high * layer[0], cos(b) * high * layer[0]), Vector3(x, 0.95 + sin(b) * low * layer[0], cos(b) * low * layer[0])]
				if layer[2]:
					points.reverse()
				MeshKit.quad(plain, points[0], points[1], points[2], points[3], (layer[1] as Color).lightened(0.06 * (k % 3)))
	for i in 5:
		var root := Vector3(3.5, 0.9, 0)
		var way := Vector3(0.6, _rng.randf_range(-0.3, 0.9), _rng.randf_range(-1.0, 1.0)).normalized()
		MeshKit.tube(plain, [root, root + way * 1.0, root + way * 1.7 + Vector3.UP * 0.2], [0.35, 0.2, 0.04], 6, Color("#46352c"))
	_cover(Vector3(-1.4, 2.0, 0), 2.6, 0.9)
	for i in 11:
		var spot := Vector3(_rng.randf_range(-3.6, 3.4), 0, 1.4 * (1 if i % 2 == 0 else -1) + _rng.randf_range(-0.3, 0.3))
		var tall := _rng.randf_range(0.25, 0.75)
		MeshKit.tube(plain, [spot, spot + Vector3.UP * tall], [tall * 0.13, tall * 0.09], 6, Color("#b9c6bf"))
		MeshKit.lathe(_on("glow"), [Vector2(tall * 0.1, 0.0), Vector2(tall * 0.5, -tall * 0.08), Vector2(tall * 0.36, tall * 0.18), Vector2(0.0, tall * 0.28)], 9, Color.WHITE, spot + Vector3.UP * tall)
	_extras.append(["light", Vector3(-0.5, 1.6, 2.2), theme["glow"], 7.0, 1.5])
	_solid(Vector3(7.2, 2.0, 2.4), Vector3(0, 1.0, 0))


## Círculo de pedras com runas e um disco gravado no chão.
func _build_rune_ring() -> void:
	for i in 7:
		var angle := TAU * i / 7.0
		var spot := Vector3(cos(angle) * 4.0, 0, sin(angle) * 4.0)
		var tall := 0.8 if i == 2 else _rng.randf_range(1.8, 2.9)
		var turn := Vector3(_rng.randf_range(-0.08, 0.08), PI / 2.0 - angle, _rng.randf_range(-0.12, 0.12))
		_box("stone", spot + Vector3.UP * (tall / 2.0 - 0.1), Vector3(1.05, tall, 0.55), turn, _shade(Color.WHITE))
		_cover(spot + Vector3.UP * (tall - 0.12), 0.9, 0.45)
		if tall > 1.0:
			var face := Basis.from_euler(turn) * Vector3(0, 0, -0.29)
			for k in 3:
				_box("glow", spot + face + Vector3.UP * (0.6 + k * 0.42), Vector3(0.42 - k * 0.06, 0.07, 0.05), turn + Vector3(0, 0, 0.5 - k * 0.5))
		_solid(Vector3(1.1, maxf(tall, 1.2), 0.7), spot + Vector3.UP * maxf(tall, 1.2) / 2.0, turn.y)
	for ring: Array in [[2.3, 0.07], [1.5, 0.05]]:
		for k in 32:
			var a := TAU * k / 32.0
			_box("glow" if k % 4 != 0 else "stone", Vector3(cos(a) * ring[0], 0.03, sin(a) * ring[0]), Vector3(ring[1], 0.04, TAU * ring[0] / 34.0), Vector3(0, -a, 0))
	_extras.append(["light", Vector3(0, 1.4, 0), theme["glow"], 8.0, 1.7])


## Carroça a vapor tombada, com a carga espalhada.
func _build_wagon() -> void:
	var lean := Vector3(0, 0, 0.42)
	_box("plain", Vector3(0, 0.95, 0), Vector3(1.7, 0.16, 3.4), lean, _shade(WOOD))
	for side: float in [-1.0, 1.0]:
		_box("plain", Vector3(side * 0.78, 1.25 + side * 0.34, 0), Vector3(0.1, 0.6, 3.4), lean, _shade(WOOD, 0.4))
		for z: float in [-1.1, 1.1]:
			_gear_part("rust", 0.62, 16, 0.12, Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, 0.42 * -side), Vector3(side * 1.02, 0.7 + side * 0.3, z)))
	MeshKit.lathe(_on("copper"), [Vector2(0.4, 0.0), Vector2(0.45, 0.9), Vector2(0.2, 1.2), Vector2(0.0, 1.2)], 10, Color.WHITE, Vector3(-0.1, 1.0, -1.1))
	MeshKit.tube(_on("iron"), [Vector3(-0.1, 2.1, -1.1), Vector3(-0.3, 3.0, -1.1)], [0.11, 0.15], 8)
	for i in 6:
		var spot := Vector3(-1.7 + _rng.randf_range(-0.8, 0.6), 0.3, -1.4 + i * 0.6)
		if i % 2 == 0:
			_box("plain", spot, Vector3(0.62, 0.6, 0.62), Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, 0), _shade(WOOD.lightened(0.12)))
		else:
			MeshKit.lathe(_on("plain"), [Vector2(0.24, 0.0), Vector2(0.32, 0.35), Vector2(0.24, 0.7), Vector2(0.0, 0.7)], 9, _shade(WOOD), spot + Vector3.DOWN * 0.3)
	_cover(Vector3(0.2, 1.1, 0.7), 1.3, 1.6)
	_extras.append(["smoke", Vector3(-0.3, 3.1, -1.1), false])
	_solid(Vector3(2.3, 2.0, 3.6), Vector3(0, 1.0, 0))
	_solid(Vector3(1.4, 0.8, 3.6), Vector3(-1.8, 0.4, 0))


## Coluna tombada em três partes, ao lado da base.
func _build_column_fallen() -> void:
	MeshKit.lathe(_on("stone"), [Vector2(1.0, 0.0), Vector2(1.0, 0.4), Vector2(0.75, 0.55), Vector2(0.66, 1.5), Vector2(0.5, 1.75), Vector2(0.0, 1.6)], 12, Color.WHITE, Vector3(-2.6, 0, 0))
	for i in 3:
		var x := -0.9 + i * 1.65
		var yaw := _rng.randf_range(-0.25, 0.25)
		var way := Vector3.RIGHT.rotated(Vector3.UP, yaw)
		MeshKit.tube(_on("stone"), [Vector3(x, 0.55, 0) - way * 0.74, Vector3(x, 0.55, 0) + way * 0.74], [0.64, 0.62], 12, _shade(Color.WHITE))
		MeshKit.tube(_on("stone"), [Vector3(x, 0.55, 0) - way * 0.76, Vector3(x, 0.55, 0) - way * 0.74], [0.02, 0.64], 12, Color.WHITE.darkened(0.3))
		MeshKit.tube(_on("stone"), [Vector3(x, 0.55, 0) + way * 0.74, Vector3(x, 0.55, 0) + way * 0.76], [0.62, 0.02], 12, Color.WHITE.darkened(0.3))
		_cover(Vector3(x, 1.12, 0), 0.9, 0.5)
	_solid(Vector3(2.0, 1.8, 2.0), Vector3(-2.6, 0.9, 0))
	_solid(Vector3(5.0, 1.2, 1.5), Vector3(0.8, 0.6, 0))
	_rubble(Vector3(0.6, 0, 1.7), 1.6, 8)
	_ice_over(Vector3(-1.4, 0, 1.2), 3)


## Agulhas de gelo que brotam do chão, com um brilho por dentro.
func _build_ice_spikes() -> void:
	for i in 13:
		var angle := TAU * i / 13.0 + _rng.randf() * 0.3
		var out := _rng.randf_range(0.2, 2.4)
		var way := Vector3(cos(angle) * 0.45, 1.0, sin(angle) * 0.45).normalized()
		var tall := lerpf(5.0, 1.2, out / 2.4) * _rng.randf_range(0.8, 1.15)
		MeshKit.crystal(_on("ice"), Vector3(cos(angle) * out, -0.2, sin(angle) * out), way, tall, 0.14 + tall * 0.075, _shade(Color("#4f86b8"), 0.4))
	for i in 5:
		var angle := TAU * i / 5.0
		MeshKit.crystal(_on("glow"), Vector3(cos(angle), -0.1, sin(angle)) * 0.9, Vector3(cos(angle) * 0.3, 1.0, sin(angle) * 0.3).normalized(), 2.0, 0.16, Color.WHITE)
	_extras.append(["light", Vector3(0, 1.8, 1.8), theme["glow"], 8.0, 1.8])
	_solid(Vector3(3.6, 3.0, 3.6), Vector3(0, 1.5, 0))


# --- Cripta ----------------------------------------------------------------------------------


func _build_sarcophagi() -> void:
	for i in 2:
		var x := -1.5 + i * 3.0
		_box("stone", Vector3(x, 0.2, 0), Vector3(1.7, 0.4, 3.2), Vector3.ZERO, Color.WHITE.darkened(0.25))
		_box("stone", Vector3(x, 0.75, 0), Vector3(1.35, 0.8, 2.8))
		var moved := 0.5 if i == 0 else 0.0
		_box("stone", Vector3(x + moved, 1.27, 0), Vector3(1.5, 0.24, 3.0), Vector3(0, moved * 0.35, moved * -0.12), Color.WHITE.darkened(0.12))
		_box("brass", Vector3(x + moved, 1.42, 0), Vector3(0.12, 0.05, 1.9), Vector3(0, moved * 0.35, moved * -0.12))
		_box("brass", Vector3(x + moved, 1.42, -0.5), Vector3(0.75, 0.05, 0.12), Vector3(0, moved * 0.35, moved * -0.12))
		_solid(Vector3(1.8, 1.4, 3.2), Vector3(x, 0.7, 0))
	_candles(Vector3(0, 0, 1.4), 9)


## Gaiola de ferro pendurada em um pórtico, com ossos dentro.
func _build_cage() -> void:
	var iron := _on("iron")
	MeshKit.tube(iron, [Vector3(-1.4, 0, 0), Vector3(-1.4, 4.0, 0), Vector3(0, 4.4, 0)], [0.14, 0.12, 0.1], 7)
	MeshKit.tube(iron, [Vector3(-1.4, 2.8, 0), Vector3(-0.5, 4.2, 0)], [0.07, 0.07], 5)
	MeshKit.tube(iron, [Vector3(0, 4.4, 0), Vector3(0, 3.2, 0)], [0.04, 0.04], 5)
	for i in 10:
		var way := Vector3(cos(TAU * i / 10.0), 0, sin(TAU * i / 10.0))
		MeshKit.tube(iron, [Vector3(0, 3.2, 0), Vector3(0, 2.8, 0) + way * 0.65, Vector3(0, 1.2, 0) + way * 0.65], [0.03, 0.035, 0.035], 4)
	for y: float in [1.2, 2.0, 2.8]:
		MeshKit.lathe(_on("rust"), [Vector2(0.64, y - 0.05), Vector2(0.7, y), Vector2(0.64, y + 0.05)], 12)
	MeshKit.lathe(iron, [Vector2(0.0, 1.14), Vector2(0.66, 1.15), Vector2(0.66, 1.2), Vector2(0.0, 1.2)], 12)
	_bones(Vector3(0, 1.22, 0), 0.35, 5)
	_solid(Vector3(0.5, 3.0, 0.5), Vector3(-1.4, 1.5, 0))
	_solid(Vector3(1.4, 2.0, 1.4), Vector3(0, 1.9, 0))


func _bones(at: Vector3, spread: float, count: int) -> void:
	for i in count:
		var spot := at + Vector3(_rng.randf_range(-spread, spread), _rng.randf_range(0.03, 0.08), _rng.randf_range(-spread, spread))
		var way := Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU) * _rng.randf_range(0.18, 0.4)
		var color := _shade(Color("#cdbf9f"))
		MeshKit.tube(_on("plain"), [spot - way, spot - way * 0.8, spot + way * 0.8, spot + way], [0.07, 0.035, 0.035, 0.07], 5, color)
		if i % 4 == 0:
			MeshKit.lathe(_on("plain"), [Vector2(0.0, 0.0), Vector2(0.13, 0.05), Vector2(0.17, 0.18), Vector2(0.1, 0.3), Vector2(0.0, 0.33)], 8, color, spot)


func _build_bone_heap() -> void:
	MeshKit.lathe(_on("plain"), [Vector2(1.5, -0.05), Vector2(1.0, 0.25), Vector2(0.4, 0.5), Vector2(0.0, 0.55)], 11, Color("#5b4d44"))
	for ring in 3:
		_bones(Vector3(0, 0.4 - ring * 0.17, 0), 0.4 + ring * 0.5, 9 + ring * 4)
	for i in 3:
		var way := Vector3(_rng.randf_range(-0.5, 0.5), 1.0, _rng.randf_range(-0.5, 0.5)).normalized()
		_box("iron", way * 0.9, Vector3(0.09, 1.3, 0.03), Vector3(way.z * 0.6, _rng.randf() * TAU, -way.x * 0.6))
	_solid(Vector3(2.0, 1.2, 2.0), Vector3(0, 0.6, 0))


## Cadinho da antiga fundição despejando metal em uma calha.
func _build_foundry() -> void:
	var iron := _on("iron")
	for side: float in [-1.0, 1.0]:
		MeshKit.tube(iron, [Vector3(side * 1.7, 0, 0), Vector3(side * 1.3, 2.9, 0)], [0.2, 0.15], 7)
		MeshKit.lathe(_on("brass"), [Vector2(0.0, -0.2), Vector2(0.28, 0.0), Vector2(0.0, 0.2)], 9, Color.WHITE, Vector3(side * 1.3, 2.9, 0))
		_solid(Vector3(0.6, 3.0, 0.6), Vector3(side * 1.6, 1.5, 0))
	var lean := Basis(Vector3.RIGHT, 0.55)
	var pot := MeshKit.begin()
	MeshKit.lathe(pot, [Vector2(0.0, -0.9), Vector2(0.6, -0.8), Vector2(0.95, 0.0), Vector2(1.0, 0.7), Vector2(0.85, 0.7), Vector2(0.75, 0.4)], 14)
	_on("rust").append_from(pot.commit(), 0, Transform3D(lean, Vector3(0, 2.8, 0)))
	var metal := MeshKit.begin()
	MeshKit.lathe(metal, [Vector2(0.78, 0.45), Vector2(0.0, 0.5)], 14)
	_on("ember").append_from(metal.commit(), 0, Transform3D(lean, Vector3(0, 2.8, 0)))
	MeshKit.tube(_on("ember"), [Vector3(0, 3.0, 1.0), Vector3(0, 2.5, 1.35), Vector3(0, 0.5, 1.45)], [0.16, 0.13, 0.17], 8, Color("#ff9a3c"))
	_box("stone", Vector3(0, 0.25, 2.2), Vector3(1.3, 0.5, 2.6))
	_box("ember", Vector3(0, 0.51, 2.2), Vector3(0.8, 0.04, 2.3), Vector3.ZERO, Color("#ff8a2c"))
	_extras.append(["light", Vector3(0, 1.8, 2.6), Color("#ff7a2a"), 9.0, 2.2])
	_extras.append(["smoke", Vector3(0, 3.6, 0.4), false])
	_solid(Vector3(1.9, 2.4, 1.9), Vector3(0, 2.4, 0.2))
	_solid(Vector3(1.4, 1.2, 2.7), Vector3(0, 0.6, 2.2))
