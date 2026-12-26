extends SceneTree
## Esculpe o terreno do Bastião de Valen e salva em scenes/world/valen_terrain/.
## Vales planos ligam os pontos de interesse; longe deles o terreno vira montanha,
## para que não sobre área vazia por onde andar.
##
##   godot --headless --path godot_project --script res://tools/gerar_terreno_valen.gd
##
## ATENÇÃO: rodar de novo apaga retoques feitos à mão no editor do Terrain3D.

const OUTPUT := "res://scenes/world/valen_terrain"
const TEXTURES := "res://assets/terrain"
const SIZE := 512
const TEXTURE_SIZE := 512

enum Tex { GRASS, DIRT, STONE, ROCK }

## Vegetação rasteira espalhada pelo instanciador do Terrain3D.
const FLOWER_COLORS: Array[Color] = [Color("#ffd166"), Color("#f7f3ff"), Color("#ff8fa3")]
const FOLIAGE_SPACING := 1.5

## x, z, raio, altura
const FLATS: Array[Vector4] = [
	Vector4(0, 0, 34, 0),        # Praça do Obelisco
	Vector4(24, -18, 20, 0),     # Forja do Dragão
	Vector4(-18, 10, 24, 0),     # Mercado dos Artesãos
	Vector4(-28, -14, 12, 0),    # Jardim da Fonte
	Vector4(-34, 26, 12, 0),     # Biblioteca Aberta
	Vector4(42, 16, 14, 0),      # Estábulo Leste
	Vector4(60, -40, 20, 1.5),   # Pátio de Treino
	Vector4(95, -110, 38, 4),    # Pomar Invadido
	Vector4(-115, -90, 24, 9),   # Torre de Vigia Caída
	Vector4(0, -145, 12, 3),     # Portão Norte
	Vector4(0, -230, 12, 5),     # Portal de Sylvara
	Vector4(155, -155, 14, -3),  # Fenda Selada (Cripta das Brasas)
]

## Cada caminho é uma lista de pontos x, z, altura.
const PATHS: Array = [
	[Vector3(0, 0, 0), Vector3(3, -50, 0), Vector3(-5, -98, 1.5), Vector3(0, -145, 3), Vector3(4, -188, 4), Vector3(0, -230, 5)],
	[Vector3(0, 0, 0), Vector3(24, -18, 0), Vector3(60, -40, 1.5), Vector3(72, -76, 2.5), Vector3(95, -110, 4), Vector3(128, -128, 1), Vector3(155, -155, -3)],
	[Vector3(0, 0, 0), Vector3(-18, 10, 0), Vector3(-34, 26, 0)],
	[Vector3(0, 0, 0), Vector3(-28, -14, 0), Vector3(-66, -40, 3), Vector3(-88, -74, 6), Vector3(-115, -90, 9)],
	[Vector3(0, 0, 0), Vector3(42, 16, 0)],
]

const PATH_HALF_WIDTH := 2.6
const PLAZA_RADIUS := 15.0
const MOUNTAIN_START := 20.0
const MOUNTAIN_END := 44.0

## O que muda de um mapa para outro; os geradores que estendem este trocam os valores em _init.
var size := SIZE
var output := OUTPUT
var flats: Array[Vector4] = FLATS
var paths: Array = PATHS
var plaza_radius := PLAZA_RADIUS
## Quanto das áreas abertas a vegetação rasteira cobre.
var foliage_cover := 0.72

## Distância do último ponto avaliado por _sample até a área ou caminho mais próximo.
var _nearest := INF

var _hills := _noise(11, 0.011, 4)
var _peaks := _noise(23, 0.03, 4)
var _wobble := _noise(37, 0.12, 2)


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var assets := _assets()

	var terrain := Terrain3D.new()
	terrain.free_editor_textures = false
	root.add_child(terrain)
	terrain.region_size = Terrain3D.SIZE_256
	terrain.assets = assets
	terrain.data.import_images(_build_maps(), Vector3(-size / 2.0, 0, -size / 2.0), 0.0, 1.0)

	_scatter_foliage(terrain)

	DirAccess.make_dir_recursive_absolute(output)
	terrain.data.save_directory(output)
	print("Terreno salvo: %d regiões." % terrain.data.get_region_count())
	quit()


## Os outros mapas usam as texturas e a vegetação criadas aqui.
func _assets() -> Terrain3DAssets:
	var assets := _build_textures()
	_build_foliage_meshes(assets)
	ResourceSaver.save(assets, TEXTURES + "/terrain_assets.tres")
	return assets


func _build_maps() -> Array[Image]:
	var heights := PackedFloat32Array()
	var paved := PackedFloat32Array()
	heights.resize(size * size)
	paved.resize(size * size)
	for iz in size:
		for ix in size:
			var sample := _sample(Vector2(ix - size / 2.0, iz - size / 2.0))
			heights[iz * size + ix] = sample.x
			paved[iz * size + ix] = sample.y

	var control := PackedFloat32Array()
	control.resize(size * size)
	for iz in size:
		for ix in size:
			var i := iz * size + ix
			var dx := heights[iz * size + mini(ix + 1, size - 1)] - heights[iz * size + maxi(ix - 1, 0)]
			var dz := heights[mini(iz + 1, size - 1) * size + ix] - heights[maxi(iz - 1, 0) * size + ix]
			var slope := Vector2(dx, dz).length() / 2.0
			var point := Vector2(ix - size / 2.0, iz - size / 2.0)
			var overlay := Tex.ROCK
			var blend := smoothstep(0.55, 0.95, slope + _wobble.get_noise_2dv(point) * 0.25)
			if paved[i] > blend:
				# Pedra dentro da cidade, terra batida fora dela.
				overlay = Tex.STONE if _is_stone(point) else Tex.DIRT
				blend = paved[i]
			control[i] = Terrain3DUtil.as_float(Terrain3DUtil.enc_base(Tex.GRASS)
				| Terrain3DUtil.enc_overlay(overlay) | Terrain3DUtil.enc_blend(int(blend * 255.0)))

	var height_map := Image.create_from_data(size, size, false, Image.FORMAT_RF, heights.to_byte_array())
	var control_map := Image.create_from_data(size, size, false, Image.FORMAT_RF, control.to_byte_array())
	return [height_map, control_map, null]


func _is_stone(point: Vector2) -> bool:
	return point.length() < 62.0 + _wobble.get_noise_2dv(point) * 6.0


## Rios e lagos: escava o leito em volta da altura já calculada.
func _carve(_point: Vector2, height: float) -> float:
	return height


## Devolve a altura (x) e o quanto o ponto é calçado (y, de 0 a 1).
func _sample(point: Vector2) -> Vector2:
	var weight_sum := 0.0
	var height_sum := 0.0
	_nearest = INF
	var flatness := 0.0
	var paved := 1.0 - smoothstep(plaza_radius - 1.0, plaza_radius + 1.0, point.length() + _wobble.get_noise_2dv(point) * 1.5)

	for flat in flats:
		var distance := point.distance_to(Vector2(flat.x, flat.y)) - flat.z
		_nearest = minf(_nearest, distance)
		var weight := 1.0 - smoothstep(0.0, 18.0, distance)
		flatness = maxf(flatness, weight)
		weight_sum += weight * weight
		height_sum += weight * weight * flat.w

	for path: Array in paths:
		for i in path.size() - 1:
			var from: Vector3 = path[i]
			var to: Vector3 = path[i + 1]
			var a := Vector2(from.x, from.y)
			var b := Vector2(to.x, to.y)
			var t := clampf((point - a).dot(b - a) / a.distance_squared_to(b), 0.0, 1.0)
			var distance := point.distance_to(a.lerp(b, t))
			_nearest = minf(_nearest, distance - PATH_HALF_WIDTH)
			var weight := 1.0 - smoothstep(PATH_HALF_WIDTH + 1.0, 16.0, distance)
			flatness = maxf(flatness, weight)
			weight_sum += weight * weight
			height_sum += weight * weight * lerpf(from.z, to.z, t)
			var edge := distance + _wobble.get_noise_2dv(point) * 1.2
			paved = maxf(paved, 1.0 - smoothstep(PATH_HALF_WIDTH - 0.6, PATH_HALF_WIDTH + 0.8, edge))

	var height := 2.0 + _hills.get_noise_2dv(point) * 7.0
	if weight_sum > 0.0:
		height = lerpf(height, height_sum / weight_sum, flatness)
	# Ondulação leve para o chão não parecer uma mesa.
	height += _hills.get_noise_2dv(point * 4.0) * 0.35 * smoothstep(8.0, 24.0, point.length())
	var mountain := smoothstep(MOUNTAIN_START, MOUNTAIN_END, _nearest + _hills.get_noise_2dv(point * 2.0) * 6.0)
	# A borda do mapa é sempre fechada, mesmo atrás dos portais.
	var to_edge := size / 2.0 - maxf(absf(point.x), absf(point.y))
	mountain = maxf(mountain, 1.0 - smoothstep(3.0, 13.0, to_edge))
	height += mountain * (34.0 + _peaks.get_noise_2dv(point) * 14.0)
	return Vector2(_carve(point, height), paved)


# --- Vegetação ----------------------------------------------------------------

func _build_foliage_meshes(assets: Terrain3DAssets) -> void:
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/foliage_wind.gdshader")
	ResourceSaver.save(material, TEXTURES + "/vegetacao.tres")
	material = load(TEXTURES + "/vegetacao.tres")
	assets.set_mesh_asset(0, _mesh_asset(0, "grama", _tuft_mesh([]), material))
	for i in FLOWER_COLORS.size():
		assets.set_mesh_asset(i + 1, _mesh_asset(i + 1, "flor_%d" % (i + 1), _tuft_mesh([FLOWER_COLORS[i]]), material))


func _mesh_asset(id: int, asset_name: String, mesh: ArrayMesh, material: Material) -> Terrain3DMeshAsset:
	mesh.surface_set_material(0, material)
	var instance := MeshInstance3D.new()
	instance.name = asset_name.to_pascal_case()
	instance.mesh = mesh
	var scene := PackedScene.new()
	scene.pack(instance)
	instance.free()
	var path := "%s/%s.scn" % [TEXTURES, asset_name]
	ResourceSaver.save(scene, path)

	var asset := Terrain3DMeshAsset.new()
	asset.id = id
	asset.name = asset_name
	asset.scene_file = load(path)
	asset.cast_shadows = RenderingServer.SHADOW_CASTING_SETTING_OFF
	asset.lod0_range = 45.0
	asset.fade_margin = 6.0
	return asset


## Tufo de lâminas triangulares. Com cores em petals, acrescenta flores sobre hastes.
func _tuft_mesh(petals: Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blades := 7 if petals.is_empty() else 4
	for i in blades:
		var angle := TAU * i / blades + randf_range(-0.3, 0.3)
		var out := Vector3(cos(angle), 0, sin(angle))
		var side := out.cross(Vector3.UP) * randf_range(0.03, 0.05)
		var base := out * randf_range(0.02, 0.16)
		var tip := base + out * randf_range(0.06, 0.18) + Vector3.UP * randf_range(0.22, 0.42)
		_triangle(tool, [base - side, base + side, tip], Color("#4f9c45"), Color("#a5dc78"))
	for petal: Color in petals:
		for i in 3:
			var angle := TAU * i / 3.0 + 0.4
			var base := Vector3(cos(angle), 0, sin(angle)) * 0.13
			var top := base * 1.4 + Vector3.UP * randf_range(0.28, 0.4)
			_triangle(tool, [base - Vector3(0.012, 0, 0), base + Vector3(0.012, 0, 0), top], Color("#4f9c45"), Color("#4f9c45"))
			for k in 5:
				var a := TAU * k / 5.0
				var b := a + TAU / 7.0
				_triangle(tool, [top + Vector3(cos(a), 0.25, sin(a)) * 0.075, top + Vector3(cos(b), 0.25, sin(b)) * 0.075, top],
					petal, petal.darkened(0.25))
	return tool.commit()


func _triangle(tool: SurfaceTool, points: Array, base_color: Color, tip_color: Color) -> void:
	for i in 3:
		var is_tip := i == 2
		# As cores de vértice chegam ao shader sem conversão, então já vão em espaço linear.
		tool.set_color((tip_color if is_tip else base_color).srgb_to_linear())
		tool.set_uv(Vector2(0.5, 1.0 - clampf(points[i].y / 0.4, 0.0, 1.0)))
		tool.set_normal(Vector3.UP)
		tool.add_vertex(points[i])


func _scatter_foliage(terrain: Terrain3D) -> void:
	var patches := _noise(71, 0.05, 2)
	var groups: Array[Array] = []
	for i in FLOWER_COLORS.size() + 1:
		groups.append([])
	var steps := int(size / FOLIAGE_SPACING)
	for iz in steps:
		for ix in steps:
			var point := (Vector2(ix, iz) + Vector2(randf(), randf())) * FOLIAGE_SPACING - Vector2.ONE * (size / 2.0)
			if point.abs().x > size / 2.0 - 4.0 or point.abs().y > size / 2.0 - 4.0:
				continue
			var paved := _sample(point).y
			var density := patches.get_noise_2dv(point)
			if _nearest > MOUNTAIN_START + 8.0 or paved > 0.08 or randf() > foliage_cover + density * 0.6:
				continue
			var position := Vector3(point.x, 0, point.y)
			position.y = terrain.data.get_height(position)
			if terrain.data.get_normal(position).y < 0.88:
				continue
			var basis := Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.85, 1.6))
			# As flores nascem em manchas de uma cor só.
			var kind := 0
			if density > 0.12 and randf() < 0.45:
				kind = 1 + int(absf(patches.get_noise_2dv(point * 0.3 + Vector2(900, 0))) * 9.0) % FLOWER_COLORS.size()
			groups[kind].append(Transform3D(basis, position))
	for kind in groups.size():
		var transforms: Array[Transform3D] = []
		transforms.assign(groups[kind])
		terrain.instancer.add_transforms(kind, transforms)
		print("Vegetação %d: %d" % [kind, transforms.size()])


# --- Texturas -----------------------------------------------------------------

func _build_textures() -> Terrain3DAssets:
	seed(7)
	var assets := Terrain3DAssets.new()
	assets.set_texture_asset(Tex.GRASS, _texture_asset("grama", _paint_grass(), 0.9, 0.2, 0.6))
	assets.set_texture_asset(Tex.DIRT, _texture_asset("terra", _paint_dirt(), 0.95, 0.12, 2.0))
	assets.set_texture_asset(Tex.STONE, _texture_asset("calcamento", _paint_cobbles(), 0.8, 0.26, 2.0))
	assets.set_texture_asset(Tex.ROCK, _texture_asset("rocha", _paint_rock(), 0.85, 0.06, 4.0))
	return assets


## A imagem de entrada traz a cor em RGB e a altura em A, como o Terrain3D espera.
func _texture_asset(texture_name: String, image: Image, roughness: float, uv_scale: float, bump: float) -> Terrain3DTextureAsset:
	var normal := Image.create_empty(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	for y in TEXTURE_SIZE:
		for x in TEXTURE_SIZE:
			var left := image.get_pixel(posmod(x - 1, TEXTURE_SIZE), y).a
			var right := image.get_pixel((x + 1) % TEXTURE_SIZE, y).a
			var up := image.get_pixel(x, posmod(y - 1, TEXTURE_SIZE)).a
			var down := image.get_pixel(x, (y + 1) % TEXTURE_SIZE).a
			var n := Vector3((left - right) * bump, (down - up) * bump, 1.0).normalized()
			normal.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, roughness))

	var asset := Terrain3DTextureAsset.new()
	asset.name = texture_name
	asset.albedo_texture = _save_texture(image, texture_name + "_cor")
	asset.normal_texture = _save_texture(normal, texture_name + "_normal")
	asset.uv_scale = uv_scale
	asset.detiling_rotation = 0.0 if texture_name == "calcamento" else 0.2
	return asset


func _save_texture(image: Image, file_name: String) -> Texture2D:
	image.generate_mipmaps()
	var path := "%s/%s.res" % [TEXTURES, file_name]
	ResourceSaver.save(ImageTexture.create_from_image(image), path, ResourceSaver.FLAG_COMPRESS)
	return load(path)


func _paint_grass() -> Image:
	var image := _paint_noise(Color("#5fae4e"), Color("#7cc862"), 0.012, 0.35)
	for i in 5200:
		var color := Color("#4f9c45").lerp(Color("#a5dc78"), randf())
		var height := randf_range(0.45, 0.9)
		var point := Vector2(randf(), randf()) * TEXTURE_SIZE
		var step := Vector2.UP.rotated(randf_range(-0.6, 0.6))
		for k in randi_range(7, 15):
			_dab(image, point + step * k, color, height, 0.55)
	return image


func _paint_dirt() -> Image:
	var image := _paint_noise(Color("#b08a58"), Color("#cfa871"), 0.014, 0.3)
	for i in 420:
		var center := Vector2(randf(), randf()) * TEXTURE_SIZE
		var radius := randf_range(1.5, 5.0)
		var color := Color("#a07c50").lerp(Color("#e2c795"), randf())
		for y in range(-ceili(radius), ceili(radius) + 1):
			for x in range(-ceili(radius), ceili(radius) + 1):
				var distance := Vector2(x, y).length() / radius
				if distance <= 1.0:
					_dab(image, center + Vector2(x, y), color.lightened(0.12 * (1.0 - distance)), 0.4 + 0.5 * (1.0 - distance), 0.85)
	return image


func _paint_rock() -> Image:
	var image := _paint_noise(Color("#7d8598"), Color("#a9afbd"), 0.02, 0.9)
	var strata := _noise(5, 0.02, 3).get_seamless_image(TEXTURE_SIZE, TEXTURE_SIZE)
	for y in TEXTURE_SIZE:
		for x in TEXTURE_SIZE:
			var band := absf(strata.get_pixel(x, y).r * 6.0 - roundf(strata.get_pixel(x, y).r * 6.0))
			if band < 0.07:
				_dab(image, Vector2(x, y), Color("#5e6780"), 0.05, 0.6)
	return image


func _paint_cobbles() -> Image:
	const CELLS := 12
	var cell_size := float(TEXTURE_SIZE) / CELLS
	var centers: Array[Vector2] = []
	var tints: Array[float] = []
	for i in CELLS * CELLS:
		centers.append(Vector2(randf_range(0.2, 0.8), randf_range(0.2, 0.8)))
		tints.append(randf())
	var image := Image.create_empty(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	for y in TEXTURE_SIZE:
		for x in TEXTURE_SIZE:
			var point := Vector2(x, y) / cell_size
			var cell := Vector2i(point)
			var first := INF
			var second := INF
			var tint := 0.0
			for oy in range(-1, 2):
				for ox in range(-1, 2):
					var index := posmod(cell.y + oy, CELLS) * CELLS + posmod(cell.x + ox, CELLS)
					var distance := point.distance_to(Vector2(cell.x + ox, cell.y + oy) + centers[index])
					if distance < first:
						second = first
						first = distance
						tint = tints[index]
					elif distance < second:
						second = distance
			var stone := smoothstep(0.04, 0.2, second - first)
			var color := Color("#c9b48c").lerp(Color("#ecdcb8"), tint).lerp(Color("#b9bccb"), 0.35 * absf(tint - 0.5))
			color = Color("#8d8064").lerp(color, stone)
			color.a = stone * (0.75 + 0.25 * tint)
			image.set_pixel(x, y, color)
	return image


func _paint_noise(dark: Color, light: Color, frequency: float, relief: float) -> Image:
	var source := _noise(randi(), frequency, 4).get_seamless_image(TEXTURE_SIZE, TEXTURE_SIZE)
	var image := Image.create_empty(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	for y in TEXTURE_SIZE:
		for x in TEXTURE_SIZE:
			var value := source.get_pixel(x, y).r
			var color := dark.lerp(light, smoothstep(0.25, 0.75, value))
			color.a = value * relief
			image.set_pixel(x, y, color)
	return image


func _dab(image: Image, point: Vector2, color: Color, height: float, opacity: float) -> void:
	var x := posmod(int(point.x), TEXTURE_SIZE)
	var y := posmod(int(point.y), TEXTURE_SIZE)
	var mixed := image.get_pixel(x, y).lerp(color, opacity)
	mixed.a = height
	image.set_pixel(x, y, mixed)


func _noise(noise_seed: int, frequency: float, octaves: int) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	return noise
