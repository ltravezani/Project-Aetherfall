extends SceneTree
## Monta as construções do Bastião de Valen com as peças de assets/environment/village/ e salva
## cada uma em scenes/world/buildings/. As peças viram uma malha só, com uma superfície por
## material, para a placa de vídeo desenhar cada casa em poucas chamadas.
##
##   godot --headless --path godot_project --script res://tools/gerar_construcoes_valen.gd
##
## A frente das construções olha para +Z. Cada letra de uma parede é um trecho de 2 m:
##   .  parede lisa     b  parede com base de tijolo     g  treliça de madeira
##   w  janela larga    t  janela estreita               d  porta
##   a  arco aberto     (espaço)  vão livre

const OUTPUT := "res://scenes/world/buildings"
const PIECES := "res://assets/environment/%s.gltf"
const FLOOR_HEIGHT := 3.0
const WORLD_LAYER := 1

var _tools: Dictionary[Material, SurfaceTool] = {}
## Formas de colisão da construção atual: [forma, posição].
var _shapes: Array[Array] = []
var _cache: Dictionary[String, Array] = {}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)

	_shell(4, 6, 0, "unevenbrick", ["dw", "w.t", ".w", ".w."])
	_roof(4, 6, 1)
	_piece("village/prop_chimney2", Vector3(-1.1, 2.8, -1.4))
	_vine(1, Vector3(1.0, 2.6, 3.05), 0.0)
	_save("house_small")

	_shell(6, 6, 0, "unevenbrick", ["wdw", ".w.", "...", "w.w"])
	_shell(6, 6, 1, "plaster", ["wgw", ".w.", "w.w", ".w."])
	_roof(6, 6, 2)
	_piece("village/prop_chimney", Vector3(1.7, 6.2, -1.4))
	_save("house_medium")

	_shell(6, 8, 0, "plaster", ["wdw", "w..w", ".w.", "w.w."])
	_roof(6, 8, 1)
	_piece("village/prop_chimney2", Vector3(-1.7, 3.2, -2.0))
	_vine(2, Vector3(-3.05, 2.4, 1.0), -PI / 2.0)
	_save("house_long")

	_shell(4, 4, 0, "unevenbrick", ["dt", ".t", "t.", ".."])
	_shell(4, 4, 1, "plaster", ["ww", "t.", "ww", ".t"])
	_roof(4, 4, 2)
	_save("house_tall")

	_shell(8, 10, 0, "unevenbrick", ["wddw", "w.w.w", ".w.w", "w.w.w"])
	_shell(8, 10, 1, "plaster", ["wggw", "w.g.w", "w..w", "w.g.w"])
	_roof(8, 10, 2)
	_piece("village/prop_chimney", Vector3(2.2, 6.6, -3.0))
	_piece("props/banner_1", Vector3(-3.0, 5.4, 5.1), -PI / 2.0)
	_piece("props/banner_1", Vector3(3.0, 5.4, 5.1), -PI / 2.0)
	_save("inn")

	# Forja: frente aberta, fornalha ao fundo.
	_shell(6, 8, 0, "unevenbrick", ["aaa", "aw..", "...", "..wa"], false)
	_roof(6, 8, 1)
	_floor("village/floor_unevenbrick", 6, 8)
	_piece("village/prop_chimney", Vector3(0.0, 0.0, -3.1), 0.0, 1.25)
	_piece("village/prop_chimney", Vector3(0.0, 3.9, -3.1), 0.0, 1.25)
	_box(Vector3(1.4, 4.0, 1.4), Vector3(0.0, 2.0, -3.1))
	_save("forge")

	# Biblioteca Aberta: pavilhão com arcos em três lados.
	_shell(6, 6, 0, "plaster", ["aaa", "aaa", "wgw", "aaa"], false)
	_roof(6, 6, 1)
	_floor("village/floor_wooddark", 6, 6)
	_save("library")

	# Estábulo: baias abertas para +X.
	_shell(6, 10, 0, "plaster", ["bbb", "aaaaa", "bbb", "bwbwb"], false)
	_roof(6, 10, 1)
	for z: float in [-3.0, -1.0, 1.0, 3.0]:
		_piece("village/prop_woodenfence_single", Vector3(-1.4, 0.0, z))
	_save("stable")

	_gatehouse()
	_save("north_gate")

	_ruined_tower()
	_save("ruined_tower")

	# Telhado da torre, caído ao lado dela.
	_piece("village/roof_tower_roundtiles", Vector3.ZERO)
	_box(Vector3(4.6, 3.6, 4.6), Vector3(0.0, 1.4, 0.0))
	_save("fallen_roof")

	_piece("village/corner_exterior_wood", Vector3.ZERO, 0.0, 1.0)
	_piece("props/lantern_wall", Vector3(0.0, 1.55, 0.06))
	_glow(Vector3(0.0, 1.88, 0.87), Vector3(0.2, 0.28, 0.2))
	_save("lamp_post")

	_piece("village/corner_exterior_wood", Vector3(-1.1, -0.6, 0.0))
	_piece("village/corner_exterior_wood", Vector3(1.1, -0.6, 0.0))
	_board(Vector3(0.0, 1.55, 0.05), Vector2(2.2, 1.2))
	_piece("village/roof_wooden_2x1", Vector3(0.0, 2.1, 0.0), 0.0, 0.75)
	_piece("village/roof_wooden_2x1", Vector3(0.0, 2.1, 0.0), PI, 0.75)
	_box(Vector3(2.4, 2.4, 0.4), Vector3(0.0, 1.2, 0.0))
	_save("quest_board")

	for color: int in [1, 2]:
		_piece("village/corner_exterior_wood", Vector3.ZERO, 0.0, 1.15)
		_piece("props/banner_%d" % color, Vector3(0.05, 2.5, 0.0))
		_save("banner_post_red" if color == 1 else "banner_post_blue")

	_piece("village/corner_exterior_wood", Vector3(0.0, -0.5, 0.0))
	_board(Vector3(0.0, 2.0, 0.09), Vector2(1.7, 0.42))
	_save("signpost")
	quit()


## Paredes de um andar: [frente, direita, fundo, esquerda].
func _shell(width: int, depth: int, level: int, style: String, sides: Array, closed := true) -> void:
	var y := level * FLOOR_HEIGHT
	var angles: Array[float] = [0.0, PI / 2.0, PI, -PI / 2.0]
	for side in 4:
		var turn := Transform3D(Basis(Vector3.UP, angles[side]), Vector3(0.0, y, 0.0))
		var length := width if side % 2 == 0 else depth
		var distance := (depth if side % 2 == 0 else width) / 2.0
		var pattern: String = sides[side]
		for i in pattern.length():
			var at := turn * Transform3D(Basis.IDENTITY, Vector3(i * 2.0 + 1.0 - length / 2.0, 0.0, distance))
			_wall(pattern[i], style, at)
			if not closed and not pattern[i] in "a ":
				_box_at(Vector3(2.0, FLOOR_HEIGHT, 0.4), at * Transform3D(Basis.IDENTITY, Vector3(0.0, FLOOR_HEIGHT / 2.0, -0.1)))
		var corner := turn * Transform3D(Basis.IDENTITY, Vector3(length / 2.0, 0.0, distance))
		if style == "unevenbrick" and level == 0:
			# O canto de pedra abraça as duas paredes; a peça aponta para -X e +Z.
			_add("village/corner_exteriorwide_brick", corner * Transform3D(Basis(Vector3.UP, -PI / 2.0 + PI), Vector3.ZERO))
		else:
			_add("village/corner_exterior_wood", corner)
		if not closed:
			_box_at(Vector3(0.4, FLOOR_HEIGHT, 0.4), corner * Transform3D(Basis.IDENTITY, Vector3(-0.1, FLOOR_HEIGHT / 2.0, -0.1)))
	if closed:
		_box(Vector3(width + 0.3, FLOOR_HEIGHT, depth + 0.3), Vector3(0.0, y + FLOOR_HEIGHT / 2.0, 0.0))


func _wall(code: String, style: String, at: Transform3D) -> void:
	var prefix := "village/wall_%s_" % style
	match code:
		".":
			_add(prefix + "straight", at)
		"b":
			_add("village/wall_plaster_straight_base", at)
		"g":
			_add("village/wall_plaster_woodgrid", at)
		"w":
			_add(prefix + "window_wide_flat", at)
			_add("village/window_wide_flat1", at)
			_add("village/windowshutters_wide_flat_open", at)
		"t":
			_add(prefix + "window_thin_round", at)
			_add("village/window_thin_round1", at)
		"d":
			_add(prefix + "door_flat", at)
			_add("village/doorframe_flat_wooddark", at)
			_add("village/door_1_flat", at * Transform3D(Basis.IDENTITY, Vector3(-0.53, 0.0, -0.05)))
		"a":
			_add("village/wall_arch", at)


func _roof(width: int, depth: int, levels: int) -> void:
	var y := levels * FLOOR_HEIGHT
	_piece("village/roof_roundtiles_%dx%d" % [width, depth], Vector3(0.0, y, 0.0))
	_piece("village/roof_front_brick%d" % width, Vector3(0.0, y, depth / 2.0))
	_piece("village/roof_front_brick%d" % width, Vector3(0.0, y, -depth / 2.0), PI)
	# Prisma com o beiral incluído, para a câmera desviar do telhado em vez de atravessá-lo.
	var eave := width / 2.0 + 1.0
	var gable := depth / 2.0 + 0.9
	var points := PackedVector3Array()
	for z: float in [-gable, gable]:
		points.append_array([Vector3(-eave, y - 0.5, z), Vector3(eave, y - 0.5, z), Vector3(0.0, y + width * 0.55 + 1.4, z)])
	var prism := ConvexPolygonShape3D.new()
	prism.points = points
	_shapes.append([prism, Transform3D.IDENTITY])


func _floor(model: String, width: int, depth: int) -> void:
	for ix in width / 2:
		for iz in depth / 2:
			_piece(model, Vector3(ix * 2.0 + 1.0 - width / 2.0, 0.04, iz * 2.0 + 1.0 - depth / 2.0))


## Portão Norte: duas torres ligadas por uma passarela, com muros até as montanhas.
func _gatehouse() -> void:
	for side: float in [-1.0, 1.0]:
		var x := side * 6.0
		for level in 3:
			for i in 4:
				var turn := Transform3D(Basis(Vector3.UP, i * PI / 2.0), Vector3(x, level * FLOOR_HEIGHT - 0.5, 0.0))
				for j: float in [-1.0, 1.0]:
					var at := turn * Transform3D(Basis.IDENTITY, Vector3(j, 0.0, 2.0))
					_wall("t" if level > 0 and i % 2 == 0 and j == side else ".", "unevenbrick", at)
				var corner := turn * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(2.0, 0.0, 2.0))
				_add("village/corner_exteriorwide_brick" if level == 0 else "village/corner_exterior_wood", corner)
		_piece("village/roof_tower_roundtiles", Vector3(x, 8.5, 0.0))
		_box(Vector3(4.4, 9.0, 4.4), Vector3(x, 4.0, 0.0))
		_piece("props/banner_1", Vector3(x, 6.6, 2.15), -PI / 2.0, 1.3)
		_piece("props/torch_metal", Vector3(side * 4.4, 2.1, 2.15), 0.0, 1.5)
		# Muro lateral com cerca de 10 m, enterrado para acompanhar o relevo.
		for i in 5:
			for face in 2:
				for y: float in [-2.2, 0.8]:
					_piece("village/wall_unevenbrick_straight", Vector3(x + side * (3.0 + i * 2.0), y, 0.4 - face * 0.8), face * PI)
			_piece("village/floor_unevenbrick", Vector3(x + side * (3.0 + i * 2.0), 3.86, 0.0), 0.0, 1.0)
		_box(Vector3(10.0, 6.2, 1.0), Vector3(x + side * 7.0, 0.8, 0.0))
	for i in 4:
		for face in 2:
			var at := Vector3(i * 2.0 - 3.0, 4.6, 1.2 - face * 2.4)
			_piece("village/wall_unevenbrick_straight", at, face * PI)
		_piece("village/floor_wooddark", Vector3(i * 2.0 - 3.0, 4.62, 0.0))
		_piece("village/floor_unevenbrick", Vector3(i * 2.0 - 3.0, 7.55, 0.0))
	_box(Vector3(8.0, 3.0, 2.8), Vector3(0.0, 6.1, 0.0))


## Torre de Vigia Caída: dois andares inteiros de um lado e quebrados do outro.
func _ruined_tower() -> void:
	var levels: Array = [["..", "..", ".t", ".."], [". ", "t.", "..", " ."], ["  ", " .", "t ", "  "]]
	for level in levels.size():
		_shell(4, 4, level, "unevenbrick", levels[level], false)
	_piece("village/floor_wooddark", Vector3(-1.0, 3.0, -1.0))
	_piece("village/floor_wooddark", Vector3(1.0, 3.0, -1.0))
	_piece("village/prop_support", Vector3(-0.6, 3.0, 1.0), 0.6)
	_vine(1, Vector3(1.0, 2.8, 2.1), 0.0)
	_vine(2, Vector3(2.1, 5.2, 0.6), PI / 2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 26:
		var angle := rng.randf() * TAU
		var at := Vector3(sin(angle), 0.0, cos(angle)) * rng.randf_range(2.6, 5.5) + Vector3.UP * 0.1
		_piece("village/prop_brick%d" % rng.randi_range(1, 3), at, rng.randf() * TAU, rng.randf_range(1.4, 2.6))


## Tábua na vertical, feita com a peça de piso de madeira.
func _board(center: Vector3, size: Vector2) -> void:
	var stand := Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(size.x / 2.0, 1.0, size.y / 2.0))
	_add("village/floor_wooddark", Transform3D(stand, center))


## Luz aparente das lanternas: um bloco aceso com o material das janelas.
func _glow(center: Vector3, size: Vector3) -> void:
	var glass: Material = load("res://assets/environment/materials/window_glass.tres")
	var box := BoxMesh.new()
	box.size = size
	_tools[glass] = SurfaceTool.new()
	_tools[glass].begin(Mesh.PRIMITIVE_TRIANGLES)
	_tools[glass].append_from(box, 0, Transform3D(Basis.IDENTITY, center))


func _vine(number: int, at: Vector3, yaw: float) -> void:
	_piece("village/prop_vine%d" % number, at, yaw)


func _piece(model: String, at: Vector3, yaw := 0.0, size := 1.0) -> void:
	_add(model, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at))


func _add(model: String, at: Transform3D) -> void:
	if not _cache.has(model):
		var scene: Node3D = (load(PIECES % model) as PackedScene).instantiate()
		var parts: Array = []
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			parts.append([node.mesh, node.transform])
		_cache[model] = parts
		scene.free()
	for part: Array in _cache[model]:
		var mesh: Mesh = part[0]
		for i in mesh.get_surface_count():
			var material := mesh.surface_get_material(i)
			if not _tools.has(material):
				_tools[material] = SurfaceTool.new()
				_tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
			_tools[material].append_from(mesh, i, at * (part[1] as Transform3D))


func _box(size: Vector3, center: Vector3) -> void:
	_box_at(size, Transform3D(Basis.IDENTITY, center))


func _box_at(size: Vector3, at: Transform3D) -> void:
	var box := BoxShape3D.new()
	box.size = size
	_shapes.append([box, at])


func _save(building: String) -> void:
	var importer := ImporterMesh.new()
	for material: Material in _tools:
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, _tools[material].commit_to_arrays(), [], {}, material)
	importer.generate_lods(25.0, 60.0, [])
	var mesh := importer.get_mesh()
	var mesh_path := "%s/%s_mesh.res" % [OUTPUT, building]
	ResourceSaver.save(mesh, mesh_path, ResourceSaver.FLAG_COMPRESS)
	mesh.take_over_path(mesh_path)

	var root_node := Node3D.new()
	root_node.name = building.to_pascal_case()
	var model := MeshInstance3D.new()
	model.name = "Model"
	model.mesh = mesh
	root_node.add_child(model)
	model.owner = root_node
	if not _shapes.is_empty():
		var body := StaticBody3D.new()
		body.name = "Collision"
		body.collision_layer = WORLD_LAYER
		body.collision_mask = 0
		root_node.add_child(body)
		body.owner = root_node
		for i in _shapes.size():
			var shape := CollisionShape3D.new()
			shape.name = "Shape%d" % (i + 1)
			shape.shape = _shapes[i][0]
			shape.transform = _shapes[i][1]
			body.add_child(shape)
			shape.owner = root_node
	var scene := PackedScene.new()
	scene.pack(root_node)
	ResourceSaver.save(scene, "%s/%s.tscn" % [OUTPUT, building])
	var triangles := 0
	for i in mesh.get_surface_count():
		triangles += mesh.surface_get_array_index_len(i) / 3
	print("%-14s %6d triângulos, %d superfícies, %d colisões" % [building, triangles, mesh.get_surface_count(), _shapes.size()])
	root_node.free()
	_tools.clear()
	_shapes.clear()
