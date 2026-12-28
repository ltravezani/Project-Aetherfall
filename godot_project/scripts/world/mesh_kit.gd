class_name MeshKit
extends RefCounted
## Formas montadas por código, usadas pelas plantas, ruínas e criaturas que não vêm de modelos prontos.

## Malhas prontas, por espécie. As espécies com corpo de personagem as guardam aqui: uma variável estática no
## arquivo delas prende todos os scripts na memória, e o Godot enche o terminal de avisos ao fechar.
static var _shelves: Dictionary[String, Dictionary] = {}


static func shelf(id: String) -> Dictionary:
	return _shelves.get_or_add(id, {})


static func begin() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool


## Tubo que passa pelos pontos, com um raio para cada um. Serve a troncos, raízes, galhos, pernas e cordas.
static func tube(tool: SurfaceTool, points: PackedVector3Array, radii: PackedFloat32Array, sides := 8, color := Color.WHITE) -> void:
	var rings: Array[PackedVector3Array] = []
	var normals: Array[PackedVector3Array] = []
	var along := (points[1] - points[0]).normalized()
	var right := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	for i in points.size():
		var ahead := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		# Leva o anel anterior para a nova direção, sem torcer.
		right = (right - ahead * right.dot(ahead)).normalized()
		var up := right.cross(ahead)
		var ring := PackedVector3Array()
		var ring_normals := PackedVector3Array()
		for k in sides + 1:
			var angle := TAU * k / sides
			var normal := right * cos(angle) + up * sin(angle)
			ring.append(points[i] + normal * radii[i])
			ring_normals.append(normal)
		rings.append(ring)
		normals.append(ring_normals)
	tool.set_color(color)
	var travelled := 0.0
	for i in points.size() - 1:
		var next := travelled + points[i].distance_to(points[i + 1])
		for k in sides:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				tool.set_normal(normals[i + corner.x][k + corner.y])
				tool.set_uv(Vector2((k + corner.y) / float(sides), (next if corner.x == 1 else travelled) * 0.5))
				tool.add_vertex(rings[i + corner.x][k + corner.y])
		travelled = next


## Sólido de revolução: cada ponto é (raio, altura), de baixo para cima.
static func lathe(tool: SurfaceTool, profile: PackedVector2Array, sides := 12, color := Color.WHITE, at := Vector3.ZERO) -> void:
	tool.set_color(color)
	for i in profile.size() - 1:
		var slope := profile[i + 1] - profile[i]
		var outward := Vector2(slope.y, -slope.x).normalized()
		for k in sides:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				var angle := TAU * (k + corner.y) / sides
				var ring := profile[i + corner.x]
				tool.set_normal(Vector3(cos(angle) * outward.x, outward.y, sin(angle) * outward.x))
				tool.set_uv(Vector2((k + corner.y) / float(sides), ring.y))
				tool.add_vertex(at + Vector3(cos(angle) * ring.x, ring.y, sin(angle) * ring.x))


## Faces planas, com os vértices no sentido horário vistos de fora.
static func quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color := Color.WHITE) -> void:
	tool.set_color(color)
	tool.set_normal((c - a).cross(b - a).normalized())
	tool.set_uv(Vector2.ZERO)
	for vertex: Vector3 in [a, b, c, a, c, d]:
		tool.add_vertex(vertex)


static func triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color := Color.WHITE) -> void:
	tool.set_color(color)
	tool.set_normal((c - a).cross(b - a).normalized())
	tool.set_uv(Vector2.ZERO)
	for vertex: Vector3 in [a, b, c]:
		tool.add_vertex(vertex)


static func box(tool: SurfaceTool, place: Transform3D, size: Vector3, color := Color.WHITE) -> void:
	var h := size / 2.0
	for side: Basis in [Basis(), Basis(Vector3.UP, PI / 2.0), Basis(Vector3.UP, PI), Basis(Vector3.UP, -PI / 2.0), Basis(Vector3.RIGHT, PI / 2.0), Basis(Vector3.RIGHT, -PI / 2.0)]:
		var corners: Array[Vector3] = []
		for corner: Vector3 in [Vector3(-1, 1, 1), Vector3(1, 1, 1), Vector3(1, -1, 1), Vector3(-1, -1, 1)]:
			corners.append(place * ((side * corner).round() * h))
		quad(tool, corners[0], corners[1], corners[2], corners[3], color)


## Cristal de seis faces com ponta, crescendo na direção dada.
static func crystal(tool: SurfaceTool, foot: Vector3, along: Vector3, length: float, radius: float, color: Color) -> void:
	var right := along.cross(Vector3.FORWARD if absf(along.z) < 0.9 else Vector3.RIGHT).normalized()
	var up := right.cross(along).normalized()
	var tip := foot + along * length
	for k in 6:
		var a := right * cos(TAU * k / 6.0) + up * sin(TAU * k / 6.0)
		var b := right * cos(TAU * (k + 1) / 6.0) + up * sin(TAU * (k + 1) / 6.0)
		var shade := color.darkened(0.12 * (k % 3))
		var shoulder := foot + along * length * 0.72
		_facet(tool, [foot + a * radius * 0.8, foot + b * radius * 0.8, shoulder + b * radius, shoulder + a * radius], along * length * 0.4 + foot, shade)
		_facet(tool, [shoulder + a * radius, shoulder + b * radius, tip], along * length * 0.4 + foot, shade.lightened(0.25))


## Polígono plano com a frente virada para longe de "inside".
static func _facet(tool: SurfaceTool, points: Array, inside: Vector3, color: Color) -> void:
	var normal: Vector3 = (points[2] - points[0]).cross(points[1] - points[0]).normalized()
	if normal.dot(points[0] - inside) < 0.0:
		points.reverse()
		normal = -normal
	tool.set_color(color)
	tool.set_normal(normal)
	tool.set_uv(Vector2.ZERO)
	for i in range(1, points.size() - 1):
		for vertex: Vector3 in [points[0], points[i], points[i + 1]]:
			tool.add_vertex(vertex)


## Chapa recortada no plano XY, com o fio chanfrado: lâminas, folhas, luas e placas.
static func plate(tool: SurfaceTool, outline: PackedVector2Array, thickness: float, bevel := 0.015, place := Transform3D.IDENTITY, color := Color.WHITE) -> void:
	var area := 0.0
	for i in outline.size():
		area += outline[i].cross(outline[(i + 1) % outline.size()])
	if area > 0.0:
		outline.reverse()
	var count := outline.size()
	# O miolo da chapa: cada canto recuado para dentro.
	var inner := PackedVector2Array()
	for i in count:
		var before := (outline[i] - outline[(i + count - 1) % count]).normalized()
		var after := (outline[(i + 1) % count] - outline[i]).normalized()
		var way := (Vector2(before.y, -before.x) + Vector2(after.y, -after.x)).normalized()
		inner.append(outline[i] + way * bevel)
	var faces := Geometry2D.triangulate_polygon(outline)
	for side: float in [1.0, -1.0]:
		var depth := Vector3(0, 0, side * thickness / 2.0)
		for i in range(0, faces.size(), 3):
			var a := inner[faces[i]]
			var b := inner[faces[i + 1]]
			var c := inner[faces[i + 2]]
			if ((b - a).cross(c - a) > 0.0) == (side > 0.0):
				var swap := b
				b = c
				c = swap
			triangle(tool, place * (Vector3(a.x, a.y, 0) + depth), place * (Vector3(b.x, b.y, 0) + depth), place * (Vector3(c.x, c.y, 0) + depth), color)
		for i in count:
			var next := (i + 1) % count
			var edge := [Vector3(outline[i].x, outline[i].y, 0), Vector3(outline[next].x, outline[next].y, 0), Vector3(inner[next].x, inner[next].y, 0) + depth, Vector3(inner[i].x, inner[i].y, 0) + depth]
			if side < 0.0:
				edge.reverse()
			quad(tool, place * edge[0], place * edge[1], place * edge[2], place * edge[3], color)


## Argola no plano XY.
static func hoop(tool: SurfaceTool, center: Vector3, radius: float, thickness: float, from := 0.0, to := TAU, basis := Basis.IDENTITY, sides := 8) -> void:
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	var steps := maxi(4, roundi(24.0 * (to - from) / TAU))
	for i in steps + 1:
		var angle := lerpf(from, to, float(i) / steps)
		points.append(center + basis * Vector3(cos(angle) * radius, sin(angle) * radius, 0))
		radii.append(thickness)
	tube(tool, points, radii, sides)


static func instance(parent: Node, tool: SurfaceTool, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = material
	parent.add_child(node)
	return node


## Material opaco com cor por vértice e iluminação em faixas; "glow" acende a própria cor.
static func matte(color: Color, glow := 0.0, texture: Texture2D = null) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.albedo_texture = texture
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if glow > 0.0:
		material.emission_enabled = true
		# Pouca cor de base: assim o brilho não estoura para o branco sob as luzes.
		material.albedo_color = color.darkened(0.45)
		material.emission = color
		material.emission_energy_multiplier = glow * 0.55
	return material
