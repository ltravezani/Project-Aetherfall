class_name ElfKit
extends RefCounted
## Materiais e formas dos elfos de Ysmerel, montados por código: casca prateada, pedra clara, prata, folhas, flores e
## lanternas em botão. Servem à cidade, ao castelo, aos portais e aos passatempos.

const DEW := Color("#8cf5d2")
const DAWN := Color("#ffd28a")
const MOON := Color("#a9c4ff")
const NIGHT := Color("#7a5cff")
const LEAF := Color("#6fae5c")
const ROSE := Color("#f0a6c0")

static var _made: Dictionary[String, StandardMaterial3D] = {}


## Casca prateada das árvores de cima; com "dark", a madeira encharcada de seiva do lado da noite.
static func bark(dark := false) -> Material:
	return Surface.wood(Color("#4a3a4e") if dark else Color("#c4b8a6"), 0.7)


static func stone(dark := false) -> Material:
	return Surface.stone(Color("#6c6684") if dark else Color("#cfd2c6"), 0.8)


static func silver() -> Material:
	return Surface.polished(Color("#c4d4d8"))


static func gold() -> Material:
	return Surface.polished(Color("#dcb264"))


## Folha, pétala ou tecido: opaco, com a cor de cada vértice.
static func leaf() -> Material:
	return _matte("leaf", Color.WHITE, 0.0)


static func glow(color: Color, strength := 1.2) -> Material:
	return _matte("%s %.1f" % [color.to_html(), strength], color, strength)


static func _matte(key: String, color: Color, strength: float) -> StandardMaterial3D:
	if not _made.has(key):
		_made[key] = MeshKit.matte(color, strength)
	return _made[key]


## Lua crescente com as pontas para cima. "depth" é o raio do recorte.
static func crescent(radius: float, depth: float) -> PackedVector2Array:
	const HORN := PI / 3.0
	var hollow := Vector2(0.0, radius * sin(HORN) - sqrt(maxf(0.0, depth * depth - radius * radius * 0.25)))
	var outline := PackedVector2Array()
	for i in 19:
		outline.append(Vector2.from_angle(lerpf(HORN, HORN - TAU * 5.0 / 6.0 + TAU / 6.0 * 0.0, i / 18.0)) * radius)
	var from := (outline[18] - hollow).angle()
	var to := (outline[0] - hollow).angle() + TAU
	if from < 0.0:
		from += TAU
	for i in range(1, 14):
		outline.append(hollow + Vector2.from_angle(lerpf(from, to, i / 14.0)) * depth)
	return outline


## Folha dobrada ao meio, visível dos dois lados. "up" é para onde a face olha.
static func blade(tool: SurfaceTool, foot: Vector3, along: Vector3, up: Vector3, length: float, width: float, color := Color.WHITE, droop := 0.18) -> void:
	var side := along.cross(up).normalized() * width / 2.0
	var lift := up.normalized()
	var middle := foot + along * length * 0.45 + lift * length * 0.06
	var tip := foot + along * length - lift * length * droop
	var left := middle - side + lift * width * 0.18
	var right := middle + side + lift * width * 0.18
	var shade := color.darkened(0.14)
	for face: Array in [[foot, left, middle, color], [left, tip, middle, color], [foot, middle, right, shade], [middle, tip, right, shade]]:
		MeshKit.triangle(tool, face[0], face[1], face[2], face[3])
		MeshKit.triangle(tool, face[0], face[2], face[1], (face[3] as Color).darkened(0.1))


## Flor aberta para "up".
static func flower(tool: SurfaceTool, at: Vector3, up: Vector3, size: float, color: Color, petals := 5, heart := Color("#ffe9a8")) -> void:
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	for i in petals:
		var way := side.rotated(up.normalized(), TAU * i / petals)
		blade(tool, at + way * size * 0.08, (way + up * 0.55).normalized(), up, size * 0.55, size * 0.36, color, 0.1)
	MeshKit.crystal(tool, at, up.normalized(), size * 0.24, size * 0.09, heart)


## Lanterna em botão de flor, pendurada em "at": a luz vai em "light", e as sépalas, em "metal".
static func lantern(light: SurfaceTool, metal: SurfaceTool, at: Vector3, size := 0.3) -> void:
	MeshKit.lathe(light, [Vector2(0.0, -size * 1.5), Vector2(size * 0.55, -size * 1.05), Vector2(size * 0.62, -size * 0.6), Vector2(size * 0.26, -size * 0.12), Vector2(0.0, -size * 0.08)], 8, Color.WHITE, at)
	for i in 5:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 5.0)
		blade(metal, at + Vector3.DOWN * size * 0.02 + way * size * 0.1, (way * 0.75 + Vector3.DOWN * 0.8).normalized(), (way + Vector3.UP * 0.6).normalized(), size * 1.1, size * 0.5)
	MeshKit.tube(metal, [at, at + Vector3.UP * size * 0.7], [size * 0.05, size * 0.05], 4)


## Raiz ou galho torcido por uma linha de pontos: "strands" fios enrolados uns nos outros.
static func braid(tool: SurfaceTool, line: PackedVector3Array, radius: float, strands := 3, twist := 5.0, taper := 0.5, phase := 0.0) -> void:
	var count := line.size()
	for strand in strands:
		var points := PackedVector3Array()
		var radii := PackedFloat32Array()
		for i in count:
			var t := float(i) / (count - 1)
			var ahead := (line[mini(i + 1, count - 1)] - line[maxi(i - 1, 0)]).normalized()
			var side := ahead.cross(Vector3.BACK if absf(ahead.z) < 0.9 else Vector3.UP).normalized()
			var width := radius * lerpf(1.0, taper, t)
			points.append(line[i] + side.rotated(ahead, phase + TAU * strand / strands + t * twist) * width * 0.62)
			radii.append(width * 0.62)
		MeshKit.tube(tool, points, radii, 7, Color.WHITE.darkened(0.08 * strand))


## Pontos de uma curva suave que passa por todos os de "corners".
static func curve(corners: PackedVector3Array, steps := 6) -> PackedVector3Array:
	var line := PackedVector3Array()
	for i in corners.size() - 1:
		var before := corners[maxi(i - 1, 0)]
		var after := corners[mini(i + 2, corners.size() - 1)]
		for k in steps:
			line.append(corners[i].cubic_interpolate(corners[i + 1], before, after, float(k) / steps))
	line.append(corners[corners.size() - 1])
	return line


## Gota ou pedra de luar: um losango facetado que brilha.
static func gem(tool: SurfaceTool, at: Vector3, height: float, radius: float, color := Color.WHITE) -> void:
	MeshKit.crystal(tool, at, Vector3.UP, height * 0.55, radius, color)
	MeshKit.crystal(tool, at, Vector3.DOWN, height * 0.45, radius, color)


## Pétalas que caem devagar em volta de um ponto.
static func petals(parent: Node3D, at: Vector3, reach: float, color: Color, amount := 14, speed := 1.0) -> CPUParticles3D:
	var shelf := MeshKit.shelf("elf")
	if not shelf.has("petal"):
		var tool := MeshKit.begin()
		blade(tool, Vector3.ZERO, Vector3.RIGHT, Vector3.UP, 0.16, 0.1)
		shelf["petal"] = tool.commit()
	var particles := CPUParticles3D.new()
	particles.mesh = shelf["petal"]
	particles.material_override = _matte("petal %s" % color.to_html(), color, 0.25)
	particles.amount = amount
	particles.lifetime = 5.0
	particles.preprocess = 5.0
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(reach, 0.4, reach)
	particles.direction = Vector3(0.6, -1.0, 0.2)
	particles.spread = 25.0
	particles.gravity = Vector3(0.0, -0.12, 0.0)
	particles.initial_velocity_min = 0.45 * speed
	particles.initial_velocity_max = 0.95 * speed
	particles.angular_velocity_min = -120.0
	particles.angular_velocity_max = 120.0
	particles.particle_flag_rotate_y = true
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.position = at
	parent.add_child(particles)
	return particles
