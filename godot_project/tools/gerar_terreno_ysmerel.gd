extends "res://tools/gerar_terreno_valen.gd"
## Esculpe o terreno de Ysmerel e salva em scenes/world/ysmerel_terrain/. O sul é baixo e escuro; um rio corta o mapa de
## oeste a leste, com uma passagem só, e o norte sobe em terraços verdes até a Árvore-Coroa.
##
##   godot --headless --path godot_project --script res://tools/gerar_terreno_ysmerel.gd
##
## ATENÇÃO: rodar de novo apaga retoques feitos à mão no editor do Terrain3D.

const PLACES := preload("res://scripts/world/ysmerel_layout.gd")
## x, z, raio, altura
const AREAS: Array[Vector4] = [
	Vector4(0, 336, 20, 1.5),       # Arco do Orvalho
	Vector4(0, 150, 32, 2.6),       # Posto da Raiz
	Vector4(-190, 215, 64, 1.0),    # Acampamento sem Estrelas
	Vector4(190, 220, 64, 0.6),     # Bosque de Breu
	Vector4(120, 100, 40, 0.0),     # Charco das Luzes Fujonas
	Vector4(285, 95, 38, 3.0),      # Clareira Oca
	Vector4(-110, 108, 26, 3.4),    # Vigia da Lua
	Vector4(-285, 92, 34, 5.0),     # Portão de Ithravel
	Vector4(-232, 146, 26, 3.2),    # Subida do portão
	Vector4(248, 164, 24, 1.8),     # Beira da clareira
	Vector4(58, 276, 28, 0.8),      # Campo dos cães
	Vector4(-62, 262, 28, 0.8),     # Campo dos desertores
	Vector4(0, 52, 15, 2.0),        # Cabeceira sul da ponte
	Vector4(0, -8, 17, 3.0),        # Cabeceira norte
	Vector4(0, -168, 64, 9.0),      # Altacopa
	Vector4(-150, -150, 42, 8.0),   # Jardins do Orvalho
	Vector4(150, -150, 42, 9.6),    # Terraço dos Artesãos
	Vector4(-150, -285, 42, 11.0),  # Prado dos Cervos
	Vector4(150, -285, 44, 8.6),    # Lago das Lanternas
	Vector4(-70, -300, 20, 11.0),   # Bosque claro
	Vector4(80, -110, 16, 8.0),     # Clareira da corça
	Vector4(-104, -120, 14, 7.6),   # Clareira dos coelhos
	Vector4(104, -198, 14, 9.2),    # Horta de cima
	Vector4(-58, -44, 16, 4.0),     # Mirante do rio, oeste
	Vector4(60, -46, 16, 4.0),      # Mirante do rio, leste
]

const TRAILS: Array = [
	# A estrada do meio, da chegada até a praça.
	[Vector3(0, 346, 1.5), Vector3(2, 302, 1.2), Vector3(-6, 276, 0.9), Vector3(6, 246, 0.9), Vector3(2, 214, 1.4), Vector3(-2, 186, 2.0), Vector3(0, 150, 2.6)],
	[Vector3(0, 150, 2.6), Vector3(0, 104, 2.2), Vector3(0, 52, 2.0), Vector3(0, 24, 3.0), Vector3(0, -8, 3.0), Vector3(-3, -44, 4.6), Vector3(0, -84, 7.2), Vector3(0, -112, 9.0), Vector3(0, -168, 9.0)],
	# O sul, em dois braços que se encontram no caminho do castelo e no da clareira.
	[Vector3(2, 214, 1.4), Vector3(-60, 226, 1.0), Vector3(-124, 220, 1.0), Vector3(-190, 215, 1.0)],
	[Vector3(-6, 276, 0.9), Vector3(-62, 262, 0.8), Vector3(-124, 248, 0.9), Vector3(-190, 215, 1.0)],
	[Vector3(-190, 215, 1.0), Vector3(-224, 184, 2.0), Vector3(-232, 146, 3.2), Vector3(-262, 118, 4.4), Vector3(-285, 92, 5.0)],
	[Vector3(0, 150, 2.6), Vector3(-50, 134, 2.8), Vector3(-110, 108, 3.4), Vector3(-176, 114, 3.4), Vector3(-232, 146, 3.2)],
	[Vector3(6, 246, 0.9), Vector3(62, 254, 0.8), Vector3(124, 236, 0.6), Vector3(190, 220, 0.6)],
	[Vector3(-6, 276, 0.9), Vector3(58, 276, 0.8), Vector3(120, 262, 0.6), Vector3(190, 220, 0.6)],
	[Vector3(0, 150, 2.6), Vector3(56, 130, 1.2), Vector3(120, 100, 0.0), Vector3(196, 112, 1.0), Vector3(248, 164, 1.8), Vector3(285, 95, 3.0)],
	[Vector3(190, 220, 0.6), Vector3(230, 190, 1.2), Vector3(248, 164, 1.8)],
	# O norte: uma volta inteira pelos quatro terraços.
	[Vector3(0, -8, 3.0), Vector3(-58, -44, 4.0), Vector3(-104, -92, 6.4), Vector3(-150, -150, 8.0)],
	[Vector3(0, -8, 3.0), Vector3(60, -46, 4.0), Vector3(84, -110, 8.0), Vector3(150, -150, 9.6)],
	[Vector3(0, -168, 9.0), Vector3(-72, -160, 8.6), Vector3(-150, -150, 8.0)],
	[Vector3(0, -168, 9.0), Vector3(72, -160, 9.2), Vector3(150, -150, 9.6)],
	[Vector3(-150, -150, 8.0), Vector3(-162, -214, 9.4), Vector3(-150, -285, 11.0)],
	[Vector3(150, -150, 9.6), Vector3(166, -212, 9.2), Vector3(150, -252, 8.6)],
	[Vector3(-150, -285, 11.0), Vector3(-70, -300, 11.0), Vector3(0, -296, 10.6), Vector3(70, -300, 9.6), Vector3(122, -278, 8.6)],
	[Vector3(-44, -204, 9.4), Vector3(-62, -250, 10.4), Vector3(-70, -300, 11.0)],
	[Vector3(44, -204, 9.2), Vector3(64, -250, 9.4), Vector3(70, -300, 9.6)],
]
## Tom do chão em volta de cada lugar: [centro, raio, cor]. Ao norte do rio, o verde.
const BIOMES: Array = [
	[PLACES.ARRIVAL, 80.0, Color(0.74, 0.7, 0.84)],
	[PLACES.OUTPOST, 80.0, Color(0.62, 0.7, 0.78)],
	[PLACES.CAMP, 120.0, Color(0.7, 0.6, 0.78)],
	[PLACES.PITCH, 120.0, Color(0.38, 0.42, 0.62)],
	[PLACES.BOG, 80.0, Color(0.4, 0.62, 0.7)],
	[PLACES.GLADE, 80.0, Color(0.72, 0.66, 0.88)],
	[PLACES.WATCH, 60.0, Color(0.72, 0.72, 0.92)],
	[PLACES.GATE, 80.0, Color(0.76, 0.68, 0.84)],
	[PLACES.CITY, 130.0, Color(0.96, 1.02, 0.96)],
	[PLACES.GARDENS, 90.0, Color(0.88, 1.1, 0.74)],
	[PLACES.TERRACE, 90.0, Color(1.02, 1.0, 0.9)],
	[PLACES.MEADOW, 100.0, Color(0.96, 1.12, 0.66)],
	[PLACES.LAKE, 90.0, Color(0.8, 1.06, 0.88)],
	[Vector2(0, -44), 70.0, Color(0.86, 1.04, 0.8)],
]
## Pisos calçados: x, z, raio.
const PAVED: Array[Vector3] = [
	Vector3(0, -168, 23), Vector3(0, -112, 9), Vector3(0, -8, 8), Vector3(0, 52, 8), Vector3(-150, -150, 9), Vector3(150, -150, 12), Vector3(0, -210, 13), Vector3(37, -160, 6),
	Vector3(-37, -184, 6), Vector3(38, -192, 6), Vector3(0, 334, 9), Vector3(-285, 90, 13), Vector3(0, 150, 9), Vector3(146, -258, 7),
]


func _init() -> void:
	size = 768
	output = "res://scenes/world/ysmerel_terrain"
	flats = AREAS
	paths = TRAILS
	plaza_radius = 0.0


func _assets() -> Terrain3DAssets:
	return load(TEXTURES + "/terrain_assets.tres")


func _cover(point: Vector2) -> float:
	if PLACES.is_north(point):
		return 0.86 if point.distance_to(PLACES.CITY) > 56.0 else 0.55
	return 0.62 if point.distance_to(PLACES.CAMP) > 60.0 else 0.2


func _is_stone(point: Vector2) -> bool:
	return PLACES.is_north(point) or _paved_at(point) > 0.0


func _base(point: Vector2) -> int:
	var at := point + Vector2.ONE * _wobble.get_noise_2dv(point * 0.5) * 14.0
	if PLACES.is_north(point):
		return Tex.GRASS
	if at.distance_to(PLACES.CAMP) < 52.0 or at.distance_to(PLACES.BOG) < 40.0:
		return Tex.DIRT
	return Tex.ROCK if at.distance_to(PLACES.GATE) < 40.0 else Tex.GRASS


func _paved_at(point: Vector2) -> float:
	var wobble := _wobble.get_noise_2dv(point) * 1.6
	var paved := 0.0
	for place in PAVED:
		paved = maxf(paved, 1.0 - smoothstep(place.z - 1.2, place.z, point.distance_to(Vector2(place.x, place.y)) + wobble))
	return paved


func _sample(point: Vector2) -> Vector2:
	var result := super(point)
	result.y = maxf(result.y, _paved_at(point))
	if PLACES.river_distance(point) < PLACES.RIVER_HALF_WIDTH + 1.0 and absf(point.x) > PLACES.BRIDGE_HALF.x:
		result.y = 0.0
	return result


func _carve(point: Vector2, height: float) -> float:
	# A escada da Árvore-Coroa.
	var stair := 1.0 - smoothstep(17.0, 30.0, absf(point.x))
	height += 3.4 * smoothstep(-197.0, -213.0, point.y) * smoothstep(-262.0, -246.0, point.y) * stair
	var wobble := _wobble.get_noise_2dv(point) * 1.4
	var river := PLACES.river_distance(point) + wobble
	var on_bridge := (point - PLACES.BRIDGE).abs()
	if on_bridge.x < PLACES.BRIDGE_HALF.x and on_bridge.y < PLACES.BRIDGE_HALF.y:
		# O arco do tabuleiro.
		return maxf(height, 2.2 + 2.0 * cos(PI / 2.0 * on_bridge.y / PLACES.BRIDGE_HALF.y))
	var bank := 1.0 - smoothstep(PLACES.RIVER_HALF_WIDTH + 1.0, PLACES.RIVER_HALF_WIDTH + 15.0, river)
	height = lerpf(height, minf(height, PLACES.RIVER_LEVEL + 0.9), bank)
	height = lerpf(height, PLACES.RIVER_LEVEL - PLACES.BED, 1.0 - smoothstep(PLACES.RIVER_HALF_WIDTH - 2.4, PLACES.RIVER_HALF_WIDTH + 1.4, river))
	for pool in PLACES.POOLS:
		var distance := point.distance_to(Vector2(pool.x, pool.y)) - pool.z + wobble * 0.8
		height = lerpf(height, minf(height, pool.w + 0.45), 1.0 - smoothstep(1.0, 7.0, distance))
		height = lerpf(height, pool.w - 0.8, 1.0 - smoothstep(-2.4, 0.8, distance))
	# Um aterro estreito sustenta quem anda sobre o cais.
	var pier := point.distance_to(Geometry2D.get_closest_point_to_segment(point, PLACES.PIER[0], PLACES.PIER[1]))
	var wide := 2.3 if point.distance_to(PLACES.PIER[1]) < 2.4 else 1.3
	return lerpf(height, maxf(height, PLACES.PIER_TOP - 0.05), 1.0 - smoothstep(wide - 0.5, wide + 0.5, pier))


func _color_map() -> Image:
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	for iz in size:
		for ix in size:
			var point := Vector2(ix - size / 2.0, iz - size / 2.0)
			var turn := Vector2(_hills.get_noise_2dv(point * 2.0), _hills.get_noise_2dv(point * 2.0 + Vector2(500, 0))) * 22.0
			var total := 0.14
			# A linha da manhã: de um lado, verde e ouro; do outro, violeta.
			var dawn := smoothstep(PLACES.DAWN_LINE + 16.0, PLACES.DAWN_LINE - 16.0, point.y + turn.x * 0.4)
			var color := Color(0.46, 0.44, 0.72).lerp(Color(0.84, 1.0, 0.74), dawn) * total
			for biome: Array in BIOMES:
				var weight := 1.0 - smoothstep(0.35, 1.0, (point + turn).distance_to(biome[0]) / float(biome[1]))
				if PLACES.is_north(biome[0]) != (dawn > 0.5):
					weight *= 0.0
				color += biome[2] * weight
				total += weight
			color /= total
			color *= 1.0 + _wobble.get_noise_2dv(point * 0.45 + Vector2(300, 0)) * 0.26
			image.set_pixel(ix, iz, Color(minf(color.r, 1.0), minf(color.g, 1.0), minf(color.b, 1.0), 0.5))
	image.generate_mipmaps()
	return image


## Relva e flores: verdes no norte; no sul, azuladas, e quase sem flor.
func _scatter_foliage(terrain: Terrain3D) -> void:
	var patches := _noise(71, 0.05, 2)
	var places: Array[Array] = []
	var colors: Array[PackedColorArray] = []
	for i in FLOWER_COLORS.size() + 1:
		places.append([])
		colors.append(PackedColorArray())
	const SPACING := 1.7
	var steps := int(size / SPACING)
	for iz in steps:
		for ix in steps:
			var point := (Vector2(ix, iz) + Vector2(randf(), randf())) * SPACING - Vector2.ONE * (size / 2.0)
			if maxf(absf(point.x), absf(point.y)) > size / 2.0 - 4.0 or PLACES.river_distance(point) < PLACES.RIVER_HALF_WIDTH + 1.5:
				continue
			var paved := _sample(point).y
			var density := patches.get_noise_2dv(point)
			if _nearest > MOUNTAIN_START + 8.0 or paved > 0.08 or randf() > _cover(point) + density * 0.6:
				continue
			var at := Vector3(point.x, 0, point.y)
			at.y = terrain.data.get_height(at)
			if terrain.data.get_normal(at).y < 0.88 or PLACES.POOLS.any(func(pool: Vector4) -> bool: return point.distance_to(Vector2(pool.x, pool.y)) < pool.z + 1.0):
				continue
			var north := PLACES.is_north(point)
			var kind := 0
			if density > (0.02 if north else 0.3) and randf() < (0.5 if north else 0.12):
				kind = 1 + int(absf(patches.get_noise_2dv(point * 0.3 + Vector2(900, 0))) * 9.0) % FLOWER_COLORS.size()
			places[kind].append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.85, 1.7)), at))
			colors[kind].append(Color.WHITE.lerp(Color(1.0, 0.94, 0.7), randf()) if north else Color(0.42, 0.44, 0.86).lerp(Color(0.62, 0.42, 0.8), randf()))
	for kind in places.size():
		var transforms: Array[Transform3D] = []
		transforms.assign(places[kind])
		terrain.instancer.add_transforms(kind, transforms, colors[kind])
		print("Vegetação %d: %d" % [kind, transforms.size()])
