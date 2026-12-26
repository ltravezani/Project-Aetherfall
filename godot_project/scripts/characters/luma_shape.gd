class_name LumaShape
extends RefCounted
## Peças da Luma, em metros, de frente para -Z. PetLuma junta e anima. Cada peça sai pronta, com pelo em tufos.

const BACK := Color("#1d2a5e")
const FLANK := Color("#3f63ad")
const LIGHT := Color("#c3d3ea")
const SNOW := Color("#e2ecf8")
const SOCK := Color("#1a2148")
const SPARK := Color("#7fe6ff")
const INNER_EAR := Color("#9fc4ee")

static var _fur: ShaderMaterial


static func fur() -> ShaderMaterial:
	if _fur == null:
		_fur = ShaderMaterial.new()
		_fur.shader = preload("res://assets/shaders/luma_fur.gdshader")
	return _fur


## Cor sem brilho; as pontas acesas usam o alfa.
static func _plain(color: Color) -> Color:
	return Color(color, 0.0)


## Casca lisa que passa por anéis [centro, meia largura, meia altura]. "paint" recebe o anel, a volta (0 a 1) e a altura (-1 a 1).
static func _shell(rings: Array, sides: int, paint: Callable) -> SurfaceTool:
	var tool := MeshKit.begin()
	var points: Array[PackedVector3Array] = []
	for i in rings.size():
		var along: Vector3 = (rings[mini(i + 1, rings.size() - 1)][0] - rings[maxi(i - 1, 0)][0]).normalized()
		var up := along.cross(Vector3.RIGHT)
		var ring := PackedVector3Array()
		for k in sides:
			var angle := TAU * k / sides
			ring.append(rings[i][0] + Vector3.RIGHT * cos(angle) * rings[i][1] + up * sin(angle) * rings[i][2])
		points.append(ring)
	for i in rings.size() - 1:
		for k in sides:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)]:
				var side := (k + corner.y) % sides
				tool.set_color(paint.call(i + corner.x, float(side) / sides, sin(TAU * side / sides)))
				tool.add_vertex(points[i + corner.x][side])
	tool.generate_normals()
	return tool


## Mecha pontuda. A luz segue a pele em volta, para o pelo não parecer espinho.
static func _tuft(tool: SurfaceTool, foot: Vector3, way: Vector3, outward: Vector3, length: float, width: float, root: Color, tip: Color) -> void:
	var side := way.cross(outward).normalized()
	var lift := side.cross(way).normalized()
	var end := foot + way.normalized() * length
	var ring := [foot + side * width, foot + lift * width * 0.55, foot - side * width, foot - lift * width * 0.55]
	tool.set_normal(outward.normalized())
	for i in 4:
		for vertex: Array in [[ring[i], root], [ring[(i + 1) % 4], root], [end, tip]]:
			tool.set_color(vertex[1])
			tool.add_vertex(vertex[0])


static func _finish(shell: SurfaceTool, tufts: SurfaceTool = null) -> ArrayMesh:
	var mesh := shell.commit()
	if tufts != null:
		tufts.commit(mesh)
	return mesh


static func piece(parent: Node3D, mesh: Mesh, at := Vector3.ZERO) -> Node3D:
	var joint := Node3D.new()
	joint.position = at
	parent.add_child(joint)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = fur()
	joint.add_child(node)
	return joint


static func body() -> ArrayMesh:
	var rings := [
		[Vector3(0, 0.555, -0.3), 0.055, 0.06], [Vector3(0, 0.5, -0.275), 0.078, 0.09], [Vector3(0, 0.42, -0.2), 0.1, 0.13], [Vector3(0, 0.375, -0.09), 0.102, 0.122],
		[Vector3(0, 0.37, 0.04), 0.09, 0.1], [Vector3(0, 0.385, 0.15), 0.1, 0.108], [Vector3(0, 0.385, 0.24), 0.088, 0.095], [Vector3(0, 0.38, 0.31), 0.05, 0.055], [Vector3(0, 0.38, 0.33), 0.0, 0.0],
	]
	var shell := _shell(rings, 20, func(ring: int, _turn: float, height: float) -> Color:
		if height < (-0.05 if ring < 3 else -0.62):
			return _plain(LIGHT)
		return _plain(FLANK.lerp(BACK, smoothstep(0.2, 0.9, height))))
	var tufts := MeshKit.begin()
	# Peito fofo, em três camadas.
	for row in 3:
		for i in 7:
			var angle := (i - 3) * 0.36
			var foot := Vector3(sin(angle) * (0.075 + row * 0.012), 0.47 - row * 0.06, -0.27 + row * 0.025 - cos(angle) * 0.055)
			var out := Vector3(sin(angle), -0.1, -cos(angle))
			_tuft(tufts, foot, out * 0.5 + Vector3(0, -1.0, 0.1), out, 0.12, 0.03, _plain(LIGHT.darkened(0.08 * (2 - row))), _plain(SNOW))
	# Crina da nuca até a garupa, com as pontas acesas.
	for i in 15:
		var part := i / 14.0
		var z := lerpf(-0.23, 0.26, part)
		var top := lerpf(0.575, 0.485, smoothstep(0.0, 0.3, part)) - 0.012
		for side: float in [-1.0, 0.0, 1.0]:
			_tuft(tufts, Vector3(side * 0.03, top - absf(side) * 0.01, z), Vector3(side * 0.3, 0.2 - part * 0.12, 1.0), Vector3(side * 0.4, 1, 0), 0.09 - part * 0.02, 0.022, _plain(BACK), Color(FLANK.lerp(SPARK, 0.5), 0.12) if side == 0.0 else _plain(FLANK))
	# Coxas e barriga.
	for side: float in [-1.0, 1.0]:
		for i in 6:
			var z := 0.12 + i * 0.03
			_tuft(tufts, Vector3(side * 0.088, 0.4 - i * 0.018, z), Vector3(side * 0.25, -0.35, 1.0), Vector3(side, 0.2, 0), 0.06, 0.022, _plain(FLANK), _plain(FLANK.lightened(0.18)))
		for i in 5:
			_tuft(tufts, Vector3(side * 0.05, 0.3, -0.08 + i * 0.055), Vector3(side * 0.15, -0.55, 0.9), Vector3(side * 0.5, -0.6, 0), 0.075, 0.022, _plain(LIGHT), _plain(LIGHT))
	return _finish(shell, tufts)


static func head() -> ArrayMesh:
	var rings := [
		[Vector3(0, -0.05, -0.235), 0.0, 0.0], [Vector3(0, -0.047, -0.228), 0.018, 0.016], [Vector3(0, -0.043, -0.18), 0.03, 0.028], [Vector3(0, -0.028, -0.12), 0.045, 0.045],
		[Vector3(0, 0.0, -0.075), 0.088, 0.078], [Vector3(0, 0.012, -0.015), 0.118, 0.1], [Vector3(0, 0.012, 0.045), 0.105, 0.098], [Vector3(0, 0.0, 0.095), 0.06, 0.065], [Vector3(0, -0.005, 0.115), 0.0, 0.0],
	]
	var shell := _shell(rings, 22, func(ring: int, _turn: float, height: float) -> Color:
		if height < (0.05 if ring < 4 else -0.15) and ring < 7:
			return _plain(LIGHT)
		return _plain(FLANK.lerp(BACK, smoothstep(0.55, 1.0, height) * (0.4 if ring < 4 else 0.85))))
	var tufts := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		# Bochechas em leque.
		for i in 5:
			_tuft(tufts, Vector3(side * 0.095, 0.0 - i * 0.017, -0.02 + i * 0.006), Vector3(side * 1.0, 0.15 - i * 0.28, 0.75), Vector3(side, 0, -0.5), 0.1 - i * 0.008, 0.024, _plain(LIGHT), _plain(SNOW))
		# Sobrancelhas claras.
		_tuft(tufts, Vector3(side * 0.04, 0.066, -0.085), Vector3(side * 0.7, 0.6, 0.6), Vector3(side * 0.3, 0.6, -1), 0.05, 0.012, _plain(LIGHT), _plain(LIGHT))
	for i in 3:
		_tuft(tufts, Vector3((i - 1) * 0.022, 0.1, -0.02), Vector3((i - 1) * 0.35, 0.9, 0.75), Vector3(0, 1, -0.3), 0.075, 0.016, _plain(BACK), Color(SPARK, 0.4))
	return _finish(shell, tufts)


static func ear() -> ArrayMesh:
	var rings := [[Vector3(0, -0.02, 0), 0.05, 0.03], [Vector3(0, 0.05, 0.004), 0.052, 0.026], [Vector3(0, 0.12, 0.012), 0.032, 0.016], [Vector3(0, 0.17, 0.02), 0.013, 0.008], [Vector3(0, 0.2, 0.026), 0.0, 0.0]]
	var shell := _shell(rings, 12, func(ring: int, _turn: float, height: float) -> Color:
		if ring >= 3:
			return Color(SPARK, 0.5) if ring == 4 else _plain(SOCK)
		return _plain(INNER_EAR) if height > 0.45 else _plain(FLANK.lerp(SOCK, ring * 0.35)))
	var tufts := MeshKit.begin()
	for i in 3:
		_tuft(tufts, Vector3((i - 1) * 0.02, 0.0, -0.024), Vector3((i - 1) * 0.25, 1.0, -0.12), Vector3(0, 0, -1), 0.075, 0.011, _plain(LIGHT), _plain(SNOW))
	return _finish(shell, tufts)


static func thigh(is_back: bool) -> ArrayMesh:
	var rings := [[Vector3(0, 0.1, 0), 0.0, 0.0], [Vector3(0, 0.07, 0), 0.036, 0.05], [Vector3(0, 0.01, 0), 0.046, 0.062], [Vector3(0, -0.06, 0), 0.034, 0.042], [Vector3(0, -0.13, 0), 0.025, 0.029], [Vector3(0, -0.15, 0), 0.0, 0.0]]
	if is_back:
		rings = [[Vector3(0, 0.12, -0.01), 0.0, 0.0], [Vector3(0, 0.085, -0.01), 0.04, 0.066], [Vector3(0, 0.01, -0.005), 0.054, 0.088], [Vector3(0, -0.07, 0.0), 0.038, 0.054], [Vector3(0, -0.13, 0.0), 0.026, 0.032], [Vector3(0, -0.152, 0.0), 0.0, 0.0]]
	return _finish(_shell(rings, 14, func(ring: int, _turn: float, _height: float) -> Color:
		return _plain(FLANK.lerp(SOCK, smoothstep(2.4, 5.0, ring)))))


static func shin() -> ArrayMesh:
	var rings := [[Vector3(0, 0.022, 0), 0.0, 0.0], [Vector3(0, 0.004, 0), 0.026, 0.03], [Vector3(0, -0.06, 0.004), 0.02, 0.022], [Vector3(0, -0.108, 0.002), 0.021, 0.025], [Vector3(0, -0.13, -0.014), 0.031, 0.044], [Vector3(0, -0.148, -0.018), 0.029, 0.042], [Vector3(0, -0.152, -0.018), 0.0, 0.0]]
	var shell := _shell(rings, 12, func(ring: int, _turn: float, _height: float) -> Color:
		return Color(SPARK.darkened(0.1), 0.35) if ring == 3 else _plain(SOCK if ring < 4 else SOCK.lightened(0.12)))
	var tufts := MeshKit.begin()
	for i in 3:
		_tuft(tufts, Vector3((i - 1) * 0.01, -0.01, 0.018), Vector3((i - 1) * 0.3, -0.8, 0.8), Vector3(0, 0, 1), 0.055, 0.012, _plain(SOCK), _plain(FLANK))
	return _finish(shell, tufts)


## Gomos do rabo, do corpo para a ponta. O último termina em uma chama de éter.
const TAIL := [[0.034, 0.066, 0.13], [0.066, 0.1, 0.13], [0.1, 0.096, 0.13], [0.096, 0.0, 0.2]]


static func tail(index: int) -> ArrayMesh:
	var from: float = TAIL[index][0]
	var to: float = TAIL[index][1]
	var long: float = TAIL[index][2]
	var tones := [FLANK, FLANK.lerp(SPARK, 0.12), FLANK.lerp(SPARK, 0.4), Color("#8fdcf5"), Color("#c4f3ff")]
	var lights := [0.0, 0.0, 0.05, 0.13, 0.24]
	var root := Color(tones[index], lights[index])
	var tip := Color(tones[index + 1], lights[index + 1])
	var middle := (from + to) / 2.0 + (0.012 if index < 3 else 0.02)
	var rings := [[Vector3(0, 0, -from * 0.7), 0.0, 0.0], [Vector3(0, 0, -from * 0.35), from * 0.8, from * 0.8], [Vector3.ZERO, from, from], [Vector3(0, 0, long * 0.5), middle, middle], [Vector3(0, 0, long), to, to], [Vector3(0, 0, long + to * 0.6), 0.0, 0.0]]
	var shell := _shell(rings, 16, func(ring: int, _turn: float, height: float) -> Color:
		var tone := root.lerp(tip, clampf((ring - 2) / 2.0, 0.0, 1.0))
		return Color(tone.lerp(BACK, smoothstep(0.4, 1.0, height) * (0.75 if index == 0 else 0.45 if index == 1 else 0.0)), tone.a))
	var tufts := MeshKit.begin()
	for row in 3:
		var part := (row + 0.3) / 3.0
		var radius := lerpf(from, to, part) * 0.9
		for i in 9:
			var angle := TAU * (i + row * 0.5) / 9.0
			var out := Vector3(cos(angle), sin(angle), 0)
			var tone := root.lerp(tip, part)
			_tuft(tufts, out * radius + Vector3(0, 0, long * part), out * (0.42 if index < 3 else 0.12) + Vector3(0, 0, 1), out, 0.1 if index < 3 else 0.13, 0.026, tone, Color(tone.lerp(tip, 0.7).lightened(0.15), minf(1.0, tone.a + 0.12)))
	return _finish(shell, tufts)
