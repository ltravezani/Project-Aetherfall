class_name DungeonBuilder
extends RefCounted
## Ergue o chão, as paredes e as colisões a partir de retângulos e círculos em uma grade de 2 m.
## A câmera olha sempre para o norte: por isso as paredes do sul são baixas e nunca escondem o jogador.

## Camada das paredes e dos selos, além da de objetos: é o que tapa a visão da mira automática. Colunas e barris não tapam.
const WALL_LAYER := 32
const CELL := 2
const CHUNK := 24
const DEPTH := -5.0
const THICKNESS := 1.0
const NORTH_HEIGHT := 5.0
const SIDE_HEIGHT := 4.0
const SOUTH_HEIGHT := 1.1
## Alta o bastante para ninguém saltar por cima, mesmo onde a parede visível é baixa.
const COLLISION_HEIGHT := 9.0

const STONE_FLOOR := preload("res://assets/environment/materials/uneven_brick.tres")
const STONE_WALL := preload("res://assets/environment/materials/brick.tres")
## Tom da pedra das masmorras. As vilas tingem estes materiais; aqui se usam cópias, sempre com a mesma cor.
const STONE_TONE := Color(0.88, 0.87, 0.9)

## Cor das paredes, na frente e nas costas.
var wall_tint := Color(0.62, 0.54, 0.74)
var wall_back := Color(0.4, 0.22, 0.42)
## Pedra polida em lajes com junta e losangos embutidos, em vez do calçamento bruto.
var is_polished := false
var inlay: Material
## Trechos de parede: lado ("n", "s", "w", "e"), começo, fim e normal para dentro da sala.
var walls: Array[Dictionary] = []

var _cells: Dictionary[Vector2i, Color] = {}
## Células sem piso: as paredes em volta continuam, e lá embaixo se vê o vazio.
var _pits: Dictionary[Vector2i, bool] = {}


func add_room(from: Vector2, to: Vector2, tint: Color) -> void:
	for x in range(roundi(from.x) / CELL, roundi(to.x) / CELL):
		for z in range(roundi(from.y) / CELL, roundi(to.y) / CELL):
			_cells[Vector2i(x, z)] = tint


## Abre um fosso em um trecho que já é sala.
func dig(from: Vector2, to: Vector2) -> void:
	for x in range(roundi(from.x) / CELL, roundi(to.x) / CELL):
		for z in range(roundi(from.y) / CELL, roundi(to.y) / CELL):
			_pits[Vector2i(x, z)] = true


func add_circle(center: Vector2, radius: float, tint: Color) -> void:
	var reach := ceili(radius / CELL) + 1
	var middle := Vector2i(roundi(center.x / CELL), roundi(center.y / CELL))
	for x in range(-reach, reach):
		for z in range(-reach, reach):
			if (Vector2(x + 0.5, z + 0.5) * CELL).length() < radius:
				_cells[middle + Vector2i(x, z)] = tint


func is_floor(point: Vector3, margin := 0.0) -> bool:
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		if not _cells.has(_cell_of(point.x + corner.x * margin, point.z + corner.y * margin)):
			return false
	return true


func cell_count() -> int:
	return _cells.size()


func build(parent: Node3D) -> void:
	_find_walls()
	var chunks: Dictionary[Vector2i, SurfaceTool] = {}
	for cell in _cells:
		if _pits.has(cell):
			_add_brink(chunks, cell)
			continue
		var tool := _chunk(chunks, Vector2(cell) * CELL)
		var shade := 0.86 + 0.14 * _noise(cell)
		if is_polished:
			_add_tile(tool, cell, _cells[cell] * (shade * (0.8 if (cell.x + cell.y) % 2 == 0 else 1.0)))
			continue
		_quad(tool, Vector3(cell.x, 0, cell.y) * CELL, Vector3(CELL, 0, 0), Vector3(0, 0, CELL), Vector3.UP, _cells[cell] * shade, 0.25)
	_commit(chunks, parent, _marble() if is_polished else _stone(STONE_FLOOR), "Chao")
	if is_polished:
		_add_inlays(parent)
	chunks = {}
	var body := StaticBody3D.new()
	body.name = "Paredes"
	body.collision_layer = 16 | WALL_LAYER
	body.collision_mask = 0
	parent.add_child(body)
	for wall in walls:
		_add_wall(chunks, body, wall)
	_commit(chunks, parent, _marble() if is_polished else _stone(STONE_WALL), "Muros")
	var ground := StaticBody3D.new()
	ground.name = "Piso"
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	parent.add_child(ground)


## Laje com os cantos cortados sobre uma junta escura.
func _add_tile(tool: SurfaceTool, cell: Vector2i, color: Color) -> void:
	const GAP := 0.035
	var corner := Vector3(cell.x, 0, cell.y) * CELL
	_quad(tool, corner + Vector3.DOWN * 0.02, Vector3(CELL, 0, 0), Vector3(0, 0, CELL), Vector3.UP, color * 0.35, 0.25)
	_quad(tool, corner + Vector3(GAP, 0, GAP), Vector3(CELL - GAP * 2.0, 0, 0), Vector3(0, 0, CELL - GAP * 2.0), Vector3.UP, color, 0.25)


## Um losango de metal em cada encontro de quatro lajes, uma fileira sim e outra não.
func _add_inlays(parent: Node3D) -> void:
	var tool := MeshKit.begin()
	for cell in _cells:
		if _pits.has(cell) or (cell.x + cell.y) % 2 != 0 or not [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)].all(func(way: Vector2i) -> bool: return _cells.has(cell + way) and not _pits.has(cell + way)):
			continue
		var at := Vector3(cell.x, 0, cell.y) * CELL + Vector3.UP * 0.012
		var reach := 0.3 if cell.x % 2 == 0 else 0.17
		MeshKit.quad(tool, at + Vector3(0, 0, -reach), at + Vector3(reach, 0, 0), at + Vector3(0, 0, reach), at + Vector3(-reach, 0, 0))
	var node := MeshKit.instance(parent, tool, inlay)
	node.name = "Losangos"
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _marble() -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.albedo_texture = preload("res://assets/textures/superficies/polido.jpg")
	look.normal_enabled = true
	look.normal_texture = preload("res://assets/textures/superficies/polido_relevo.jpg")
	look.normal_scale = 0.8
	look.vertex_color_use_as_albedo = true
	look.roughness = 0.45
	look.metallic_specular = 0.6
	return look


## A face de pedra do piso vizinho, vista de dentro do fosso.
func _add_brink(chunks: Dictionary[Vector2i, SurfaceTool], cell: Vector2i) -> void:
	for out: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		if _pits.has(cell + out) or not _cells.has(cell + out):
			continue
		var corner := Vector3(cell.x + maxi(out.x, 0), 0, cell.y + maxi(out.y, 0)) * CELL
		var along := Vector3(absi(out.y), 0, absi(out.x)) * CELL
		_quad(_chunk(chunks, Vector2(cell) * CELL), corner + Vector3.UP * DEPTH, along, Vector3.DOWN * DEPTH, Vector3(-out.x, 0, -out.y), _cells[cell + out] * 0.5, 0.25)


static func _stone(shared: StandardMaterial3D) -> StandardMaterial3D:
	var copy: StandardMaterial3D = shared.duplicate()
	copy.albedo_color = STONE_TONE
	return copy


func _cell_of(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / CELL), floori(z / CELL))


func _noise(cell: Vector2i) -> float:
	return fposmod(sin(cell.x * 12.9898 + cell.y * 78.233) * 43758.5453, 1.0)


## Junta as bordas vizinhas em trechos longos.
func _find_walls() -> void:
	const SIDES := {
		"n": [Vector2i(0, -1), Vector2i(1, 0)], "s": [Vector2i(0, 1), Vector2i(1, 0)],
		"w": [Vector2i(-1, 0), Vector2i(0, 1)], "e": [Vector2i(1, 0), Vector2i(0, 1)],
	}
	for side: String in SIDES:
		var out: Vector2i = SIDES[side][0]
		var along: Vector2i = SIDES[side][1]
		for cell in _cells:
			if not _is_edge(cell, out) or _is_edge(cell - along, out):
				continue
			var last := cell
			while _is_edge(last + along, out):
				last += along
			var outer := Vector2(maxi(out.x, 0), maxi(out.y, 0))
			var from := (Vector2(cell) + outer) * CELL
			var to := (Vector2(last + along) + outer) * CELL
			walls.append({"side": side, "from": Vector3(from.x, 0, from.y), "to": Vector3(to.x, 0, to.y), "inward": Vector3(-out.x, 0, -out.y)})


func _is_edge(cell: Vector2i, out: Vector2i) -> bool:
	return _cells.has(cell) and not _cells.has(cell + out)


static func wall_height(side: String) -> float:
	return NORTH_HEIGHT if side == "n" else SOUTH_HEIGHT if side == "s" else SIDE_HEIGHT


func _add_wall(chunks: Dictionary[Vector2i, SurfaceTool], body: StaticBody3D, wall: Dictionary) -> void:
	var from: Vector3 = wall["from"]
	var to: Vector3 = wall["to"]
	var out: Vector3 = -wall["inward"] * THICKNESS
	var height := wall_height(wall["side"])
	var direction := (to - from).normalized()
	# As pontas avançam para fechar os cantos.
	var a := from - direction * THICKNESS * 0.98
	var b := to + direction * THICKNESS * 0.98
	var up := Vector3.UP * (height - DEPTH)
	var low := Vector3.UP * DEPTH
	var tint := wall_tint
	var dark := wall_back
	var steps := maxi(1, roundi(a.distance_to(b) / CHUNK))
	for i in steps:
		var p := a.lerp(b, float(i) / steps)
		var q := a.lerp(b, float(i + 1) / steps)
		var tool := _chunk(chunks, Vector2(p.x + q.x, p.z + q.z) / 2.0)
		_quad(tool, p + low, q - p, up, wall["inward"], tint, 0.3)
		_quad(tool, p + low + out, q - p, up, -wall["inward"], dark, 0.3)
		_quad(tool, p + Vector3.UP * height, q - p, out, Vector3.UP, tint * 1.25, 0.3)
	for end: Array in [[a, -direction], [b, direction]]:
		_quad(_chunk(chunks, Vector2(end[0].x, end[0].z)), end[0] + low, out, up, end[1], tint, 0.3)
	var box := BoxShape3D.new()
	var length := a.distance_to(b)
	box.size = Vector3(length, COLLISION_HEIGHT, THICKNESS) if absf(direction.x) > 0.5 else Vector3(THICKNESS, COLLISION_HEIGHT, length)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = (a + b + out) / 2.0 + Vector3.UP * COLLISION_HEIGHT / 2.0
	body.add_child(shape)


func _chunk(chunks: Dictionary[Vector2i, SurfaceTool], at: Vector2) -> SurfaceTool:
	var key := Vector2i(floori(at.x / CHUNK), floori(at.y / CHUNK))
	if not chunks.has(key):
		chunks[key] = SurfaceTool.new()
		chunks[key].begin(Mesh.PRIMITIVE_TRIANGLES)
	return chunks[key]


func _commit(chunks: Dictionary[Vector2i, SurfaceTool], parent: Node3D, material: Material, prefix: String) -> void:
	for key in chunks:
		chunks[key].index()
		chunks[key].generate_tangents()
		var instance := MeshInstance3D.new()
		instance.name = "%s_%d_%d" % [prefix, key.x, key.y]
		instance.mesh = chunks[key].commit()
		instance.material_override = material
		parent.add_child(instance)


## Retângulo com a textura presa ao mundo, para as peças vizinhas casarem.
func _quad(tool: SurfaceTool, origin: Vector3, u: Vector3, v: Vector3, normal: Vector3, color: Color, scale: float) -> void:
	var corners: Array[Vector3] = [origin, origin + u, origin + u + v, origin + v]
	# O Godot desenha o lado em que os vértices giram no sentido horário.
	var order: Array[int] = [0, 1, 2, 0, 2, 3]
	if u.cross(v).dot(normal) > 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for i in order:
		var p := corners[i]
		tool.set_normal(normal)
		tool.set_color(Color(color, 1.0))
		tool.set_uv(Vector2(p.x, p.z) * scale if absf(normal.y) > 0.5 else Vector2(p.x + p.z, -p.y) * scale)
		tool.add_vertex(p)
