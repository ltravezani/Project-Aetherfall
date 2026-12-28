class_name NatureProp
extends Node3D
## Peça de cenário montada por código: cogumelos que brilham, cristais, teias, tendas, ruínas...
## Os geradores de tools/ espalham estas cenas; "kind" escolhe a forma.

const OBJECT_LAYER := 16
const TEAL := Color("#3fe0c8")
const VIOLET := Color("#b07cff")
const RED := Color("#ff4a3c")
const ICE := Color("#9fe4ff")

@export_enum("mushrooms", "crystal", "web", "eggs", "tent", "rune_stone", "theater", "bridge", "machine", "brazier", "ice_pillar", "rampart", "snow_drift", "crystal_small") var kind := "mushrooms"
@export var color := TEAL
## Só os maiores têm luz própria, para poupar a placa de vídeo.
@export var lit := false

## Formas já montadas: o cenário repete as mesmas centenas de vezes.
static var _meshes: Dictionary[String, Array] = {}

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	# Quatro variações de cada peça, escolhidas pela posição.
	var variation := posmod(int(position.x * 3.0 + position.z * 7.0), 4)
	_rng.seed = variation + 1
	var key := "%s|%d|%s" % [kind, variation, color.to_html()]
	if not _meshes.has(key):
		call("_build_" + kind)
		var parts: Array = []
		for part in find_children("*", "MeshInstance3D", false, false):
			parts.append([part.mesh, part.material_override])
		_meshes[key] = parts
	else:
		for part: Array in _meshes[key]:
			var node := MeshInstance3D.new()
			node.mesh = part[0]
			node.material_override = part[1]
			add_child(node)
	var is_small := kind in ["mushrooms", "eggs", "crystal_small", "snow_drift"]
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", false, false):
		part.visibility_range_end = 45.0 if is_small else 80.0
		if is_small or kind == "web":
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_collisions()
	if lit:
		var light := OmniLight3D.new()
		light.light_color = color
		light.light_energy = 1.7
		light.light_specular = 0.2
		light.omni_range = 7.0
		light.position = Vector3(0, 1.3, 0.8)
		light.distance_fade_enabled = true
		light.distance_fade_begin = 24.0
		light.distance_fade_length = 8.0
		add_child(light)


func _add_collisions() -> void:
	match kind:
		"crystal":
			_collide(Vector3(1.0, 2.0, 1.0), Vector3(0, 1, 0))
		"ice_pillar":
			_collide(Vector3(1.5, 4.0, 1.5), Vector3(0, 2, 0))
		"rampart":
			_collide(Vector3(6.0, 4.0, 1.5), Vector3(0, 2, 0))
		"tent":
			_collide(Vector3(3.4, 2.6, 4.2), Vector3(0, 1.3, 0))
		"rune_stone", "brazier":
			_collide(Vector3(1.1, 2.0, 0.9), Vector3(0, 1, 0))
		"machine":
			_collide(Vector3(2.2, 2.6, 1.8), Vector3(0, 1.3, 0))
		"bridge":
			for side: float in [-1.0, 1.0]:
				_collide(Vector3(17.0, 1.6, 0.3), Vector3(0, 0.8, side * 2.75))
		"theater":
			for tier in 4:
				for i in 12:
					var angle := PI + PI * (i + 0.5) / 12.0
					var radius := 15.0 + tier * 2.2
					_collide(Vector3(radius * PI / 12.0, (tier + 1) * 0.6, 2.2), Vector3(cos(angle) * radius, (tier + 1) * 0.3, sin(angle) * radius), PI / 2.0 - angle)


func _collide(size: Vector3, at: Vector3, yaw := 0.0) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = OBJECT_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.position = at
	body.rotation.y = yaw
	body.add_child(shape)
	add_child(body)


func _build_mushrooms() -> void:
	var stems := MeshKit.begin()
	var caps := MeshKit.begin()
	for i in 5:
		var spot := Vector3(_rng.randf_range(-0.7, 0.7), 0, _rng.randf_range(-0.7, 0.7)) if i > 0 else Vector3.ZERO
		var tall := _rng.randf_range(0.35, 0.8) * (1.6 if i == 0 else 1.0)
		var wide := tall * _rng.randf_range(0.42, 0.6)
		var lean := Vector3(_rng.randf_range(-0.12, 0.12), tall, _rng.randf_range(-0.12, 0.12))
		MeshKit.tube(stems, [spot + Vector3.DOWN * 0.1, spot + lean * 0.5, spot + lean], [tall * 0.12, tall * 0.08, tall * 0.09], 6)
		MeshKit.lathe(caps, [Vector2(wide * 0.2, -0.02), Vector2(wide, -tall * 0.1), Vector2(wide * 0.85, tall * 0.12), Vector2(wide * 0.45, tall * 0.28), Vector2(0.0, tall * 0.34)], 9, Color.WHITE, spot + lean)
		for k in 5:
			var way := Vector3(cos(TAU * k / 5.0 + i), 0, sin(TAU * k / 5.0 + i))
			MeshKit.lathe(caps, [Vector2(wide * 0.13, 0.0), Vector2(wide * 0.09, tall * 0.05), Vector2(0.0, tall * 0.07)], 6, Color(1.6, 1.6, 1.6), spot + lean + way * wide * 0.6 + Vector3.UP * tall * 0.2)
	MeshKit.instance(self, stems, MeshKit.matte(Color("#c9d6cf")))
	MeshKit.instance(self, caps, MeshKit.matte(color, 0.7))


func _build_crystal() -> void:
	var tool := MeshKit.begin()
	for i in 6:
		var tilt := Vector3(_rng.randf_range(-0.7, 0.7), 1.0, _rng.randf_range(-0.7, 0.7)).normalized() if i > 0 else Vector3(0.08, 1, 0.05).normalized()
		var length := _rng.randf_range(0.8, 1.6) if i > 0 else 2.6
		MeshKit.crystal(tool, Vector3(tilt.x, -0.2, tilt.z) * 0.5, tilt, length, length * 0.16, Color.WHITE)
	MeshKit.instance(self, tool, MeshKit.matte(color, 0.22))


## Teia entre dois galhos tortos, com brilho avermelhado.
func _build_web() -> void:
	var wood := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		MeshKit.tube(wood, [Vector3(side * 1.9, -0.3, 0), Vector3(side * 2.1, 1.4, 0.1), Vector3(side * 1.7, 2.7, 0), Vector3(side * 1.0, 3.5, 0.1)], [0.22, 0.16, 0.11, 0.03], 7)
	MeshKit.instance(self, wood, Surface.wood(Color("#6b5450")))
	var silk := MeshKit.begin()
	var center := Vector3(0.15, 1.7, 0.05)
	var spokes: Array[Vector3] = []
	for i in 10:
		var angle := TAU * i / 10.0
		var tip := center + Vector3(cos(angle) * 1.8, sin(angle) * 1.45, 0)
		spokes.append(tip)
		MeshKit.tube(silk, [center, tip], [0.012, 0.018], 3)
	for ring in range(1, 6):
		for i in 10:
			var part := ring / 5.5
			MeshKit.tube(silk, [center.lerp(spokes[i], part), center.lerp(spokes[(i + 1) % 10], part)], [0.012, 0.012], 3)
	MeshKit.instance(self, silk, MeshKit.matte(Color("#ffb3a8"), 0.5))


func _build_eggs() -> void:
	var tool := MeshKit.begin()
	for i in 6:
		var size := _rng.randf_range(0.18, 0.42)
		var profile := PackedVector2Array()
		for k in 7:
			var angle := -PI / 2.0 + PI * k / 6.0
			profile.append(Vector2(cos(angle) * size, sin(angle) * size * 1.25 + size))
		MeshKit.lathe(tool, profile, 9, Color.WHITE.darkened(_rng.randf() * 0.3), Vector3(_rng.randf_range(-0.7, 0.7), -0.08, _rng.randf_range(-0.6, 0.6)))
	MeshKit.instance(self, tool, MeshKit.matte(Color("#c9453a"), 0.35))


func _build_tent() -> void:
	var cloth := MeshKit.begin()
	var trim := MeshKit.begin()
	var ridge_front := Vector3(0, 2.6, 2.1)
	var ridge_back := Vector3(0, 2.4, -2.1)
	for side: float in [-1.0, 1.0]:
		var foot_front := Vector3(side * 1.75, 0, 2.2)
		var foot_back := Vector3(side * 1.65, 0, -2.2)
		var points := [ridge_front, ridge_back, foot_back, foot_front]
		if side < 0.0:
			points.reverse()
		MeshKit.quad(cloth, points[0], points[1], points[2], points[3], color)
		points.reverse()
		MeshKit.quad(cloth, points[0], points[1], points[2], points[3], color.darkened(0.5))
		# Abas da entrada, meio abertas.
		var flap := [ridge_front, foot_front, Vector3(side * 0.7, 0, 2.6)]
		MeshKit.triangle(cloth, flap[0], flap[1], flap[2], color.lightened(0.1))
		MeshKit.triangle(cloth, flap[0], flap[2], flap[1], color.lightened(0.1))
		MeshKit.tube(trim, [Vector3(side * 1.95, -0.1, 2.25), Vector3(-side * 0.2, 2.95, 2.15)], [0.06, 0.05], 6)
	MeshKit.triangle(cloth, ridge_back, Vector3(1.65, 0, -2.2), Vector3(-1.65, 0, -2.2), color.darkened(0.5))
	MeshKit.triangle(cloth, ridge_back, Vector3(-1.65, 0, -2.2), Vector3(1.65, 0, -2.2), color.darkened(0.15))
	MeshKit.instance(self, cloth, MeshKit.matte(Color.WHITE))
	MeshKit.instance(self, trim, Steampunk.metal_material(Steampunk.BRASS))


## Laje inclinada com runas acesas.
func _build_rune_stone() -> void:
	var stone := MeshKit.begin()
	MeshKit.box(stone, Transform3D(Basis(Vector3.FORWARD, 0.06), Vector3(0, 0.95, 0)), Vector3(1.0, 2.2, 0.42))
	MeshKit.box(stone, Transform3D(Basis(), Vector3(0, 0.1, 0)), Vector3(1.5, 0.3, 0.95))
	MeshKit.instance(self, stone, Surface.stone(Color("#6b7280")))
	var runes := MeshKit.begin()
	for i in 4:
		var y := 0.55 + i * 0.38
		MeshKit.tube(runes, [Vector3(-0.22, y, 0.24), Vector3(_rng.randf_range(-0.1, 0.1), y + 0.14, 0.24), Vector3(0.22, y + _rng.randf_range(-0.08, 0.1), 0.24)], [0.03, 0.03, 0.03], 4)
	MeshKit.instance(self, runes, MeshKit.matte(color, 1.8))


## Arquibancada em meia-lua, aberta para o sul.
func _build_theater() -> void:
	var stone := MeshKit.begin()
	for tier in 4:
		for i in 12:
			if _rng.randf() < 0.08:
				continue
			var angle := PI + PI * (i + 0.5) / 12.0
			var radius := 15.0 + tier * 2.2
			var height := (tier + 1) * 0.6
			MeshKit.box(stone, Transform3D(Basis(Vector3.UP, PI / 2.0 - angle), Vector3(cos(angle) * radius, height / 2.0 - 0.1, sin(angle) * radius)),
				Vector3(radius * PI / 12.0 - 0.12, height + _rng.randf_range(-0.08, 0.04), 2.1), Color.WHITE.darkened(_rng.randf() * 0.25))
	MeshKit.instance(self, stone, Surface.stone(Color("#707783")))


## Ponte ao longo do eixo X: tábuas, guarda-corpos e lanternas.
func _build_bridge() -> void:
	var wood := MeshKit.begin()
	var brass := MeshKit.begin()
	var glow := MeshKit.begin()
	for i in 34:
		MeshKit.box(wood, Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.02, 0.02)), Vector3(-8.25 + i * 0.5, 0.06, 0)), Vector3(0.46, 0.1, 5.4 + _rng.randf_range(-0.2, 0.2)), Color("#8a6242").darkened(_rng.randf() * 0.35))
	for side: float in [-1.0, 1.0]:
		var rail := PackedVector3Array()
		var radii := PackedFloat32Array()
		for i in 9:
			var x := -8.4 + i * 2.1
			rail.append(Vector3(x, 1.15 + 0.35 * sin(PI * i / 8.0), side * 2.75))
			radii.append(0.09)
			MeshKit.box(wood, Transform3D(Basis(), Vector3(x, 0.55, side * 2.75)), Vector3(0.18, 1.2 + 0.5 * sin(PI * i / 8.0), 0.18), Color("#6e4a32"))
			if i % 2 == 0:
				var top := Vector3(x, 1.9 + 0.35 * sin(PI * i / 8.0), side * 2.75)
				MeshKit.tube(brass, [top + Vector3.DOWN * 0.7, top + Vector3.UP * 0.3], [0.05, 0.05], 6)
				MeshKit.box(brass, Transform3D(Basis(), top + Vector3.UP * 0.32), Vector3(0.4, 0.08, 0.4))
				MeshKit.box(brass, Transform3D(Basis(), top + Vector3.DOWN * 0.2), Vector3(0.36, 0.06, 0.36))
				MeshKit.box(glow, Transform3D(Basis(), top + Vector3.UP * 0.05), Vector3(0.26, 0.42, 0.26))
		MeshKit.tube(wood, rail, radii, 7, Color("#7d573a"))
	MeshKit.instance(self, wood, Surface.wood(Color.WHITE))
	MeshKit.instance(self, brass, Steampunk.metal_material(Steampunk.BRASS))
	MeshKit.instance(self, glow, MeshKit.matte(color, 2.0))


## Bomba a vapor meio enterrada, esquecida pelo Culto.
func _build_machine() -> void:
	var iron := MeshKit.begin()
	MeshKit.box(iron, Transform3D(Basis(Vector3.FORWARD, 0.1), Vector3(0, 0.6, 0)), Vector3(2.0, 1.5, 1.5))
	MeshKit.tube(iron, [Vector3(0.5, 1.0, 0), Vector3(0.6, 2.2, 0), Vector3(0.65, 2.7, 0)], [0.28, 0.24, 0.32], 9)
	MeshKit.tube(iron, [Vector3(-0.9, 0.9, 0.3), Vector3(-1.7, 1.1, 0.5), Vector3(-2.1, 0.4, 0.7), Vector3(-2.2, -0.3, 0.8)], [0.16, 0.16, 0.16, 0.16], 8)
	MeshKit.instance(self, iron, Steampunk.metal_material(Steampunk.IRON))
	var gear := MeshInstance3D.new()
	gear.mesh = Steampunk.gear_mesh(0.6, 12, 0.16)
	gear.material_override = Steampunk.metal_material(Steampunk.BRASS)
	var holder := MeshKit.begin()
	holder.append_from(gear.mesh, 0, Transform3D(Basis(Vector3.FORWARD, 0.1), Vector3(-0.3, 0.9, 0.85)))
	gear.free()
	MeshKit.instance(self, holder, Steampunk.metal_material(Steampunk.BRASS))
	var glow := MeshKit.begin()
	MeshKit.box(glow, Transform3D(Basis(Vector3.FORWARD, 0.1), Vector3(0.6, 0.55, 0.76)), Vector3(0.5, 0.3, 0.06))
	MeshKit.instance(self, glow, MeshKit.matte(color, 1.8))


## Braseiro alto de ferro com brasas.
func _build_brazier() -> void:
	var iron := MeshKit.begin()
	for i in 3:
		var angle := TAU * i / 3.0
		MeshKit.tube(iron, [Vector3(cos(angle) * 0.6, 0, sin(angle) * 0.6), Vector3(cos(angle) * 0.25, 0.9, sin(angle) * 0.25), Vector3(cos(angle) * 0.5, 1.4, sin(angle) * 0.5)], [0.06, 0.05, 0.05], 5)
	MeshKit.lathe(iron, [Vector2(0.0, 0.95), Vector2(0.4, 1.0), Vector2(0.65, 1.4), Vector2(0.55, 1.4), Vector2(0.3, 1.15)], 10)
	MeshKit.instance(self, iron, Steampunk.metal_material(Steampunk.IRON))
	var coals := MeshKit.begin()
	MeshKit.lathe(coals, [Vector2(0.52, 1.3), Vector2(0.4, 1.42), Vector2(0.0, 1.5)], 7)
	MeshKit.instance(self, coals, MeshKit.matte(color, 2.0))


func _build_ice_pillar() -> void:
	var tool := MeshKit.begin()
	for i in 7:
		var tilt := Vector3(_rng.randf_range(-0.22, 0.22), 1.0, _rng.randf_range(-0.22, 0.22)).normalized()
		var length := _rng.randf_range(2.0, 4.2) if i > 0 else 6.0
		MeshKit.crystal(tool, Vector3(_rng.randf_range(-0.7, 0.7), -0.3, _rng.randf_range(-0.7, 0.7)) if i > 0 else Vector3.ZERO, tilt, length, 0.2 + length * 0.08, Color.WHITE)
	MeshKit.instance(self, tool, MeshKit.matte(color, 0.3))


## Acende as runas em outra cor, só nesta pedra.
func awaken(new_color: Color) -> void:
	var runes := find_children("*", "MeshInstance3D", false, false)[1] as MeshInstance3D
	var material := MeshKit.matte(color, 1.8)
	runes.material_override = material
	var tween := create_tween().set_parallel()
	tween.tween_property(material, "albedo_color", new_color, 1.2)
	tween.tween_property(material, "emission", new_color, 1.2)


func _build_crystal_small() -> void:
	var tool := MeshKit.begin()
	for i in 4:
		var tilt := Vector3(_rng.randf_range(-0.8, 0.8), 1.0, _rng.randf_range(-0.8, 0.8)).normalized()
		MeshKit.crystal(tool, Vector3(tilt.x, -0.1, tilt.z) * 0.25, tilt, _rng.randf_range(0.4, 0.9), 0.09, Color.WHITE)
	MeshKit.instance(self, tool, MeshKit.matte(color, 0.25))


## Monte de neve varrida pelo vento.
func _build_snow_drift() -> void:
	var tool := MeshKit.begin()
	for i in 3:
		var wide := _rng.randf_range(0.7, 1.5)
		var tall := wide * _rng.randf_range(0.28, 0.42)
		MeshKit.lathe(tool, [Vector2(wide, -0.15), Vector2(wide * 0.86, tall * 0.45), Vector2(wide * 0.55, tall * 0.85), Vector2(wide * 0.2, tall), Vector2(0.0, tall)], 14, Color.WHITE,
			Vector3(_rng.randf_range(-0.9, 0.9), 0, _rng.randf_range(-0.6, 0.6)))
	var snow := ShaderMaterial.new()
	snow.shader = preload("res://assets/shaders/snow.gdshader")
	MeshKit.instance(self, tool, snow)


## Trecho de 6 m de muralha com ameias, neve no topo e reforços de ferro.
func _build_rampart() -> void:
	var stone := MeshKit.begin()
	var iron := MeshKit.begin()
	var snow := MeshKit.begin()
	for row in 5:
		var across := 0.0
		while across < 6.0:
			var wide := minf(_rng.randf_range(0.9, 1.7), 6.0 - across)
			MeshKit.box(stone, Transform3D(Basis(), Vector3(-3.0 + across + wide / 2.0, 0.1 + row * 0.68, 0)), Vector3(wide - 0.05, 0.64, 1.3 + _rng.randf_range(-0.1, 0.12)), Color.WHITE.darkened(_rng.randf() * 0.3))
			across += wide
	for i in 3:
		if _rng.randf() < 0.85:
			var x := -2.2 + i * 2.2
			MeshKit.box(stone, Transform3D(Basis(), Vector3(x, 3.5, 0)), Vector3(1.15, 0.85, 1.1), Color.WHITE.darkened(_rng.randf() * 0.2))
			MeshKit.box(snow, Transform3D(Basis(), Vector3(x, 3.98, 0)), Vector3(1.25, 0.16, 1.2))
	MeshKit.box(snow, Transform3D(Basis(), Vector3(0, 3.16, 0)), Vector3(6.0, 0.14, 1.36))
	for x: float in [-2.7, 2.7]:
		MeshKit.box(iron, Transform3D(Basis(), Vector3(x, 1.5, 0)), Vector3(0.24, 3.3, 1.6))
	MeshKit.tube(iron, [Vector3(-3, 1.9, 0.78), Vector3(3, 1.9, 0.78)], [0.1, 0.1], 7)
	MeshKit.instance(self, stone, Surface.create("tijolo", Color("#66738a")))
	MeshKit.instance(self, snow, MeshKit.matte(Color("#c4d5ea")))
	MeshKit.instance(self, iron, Steampunk.metal_material(Steampunk.IRON))
