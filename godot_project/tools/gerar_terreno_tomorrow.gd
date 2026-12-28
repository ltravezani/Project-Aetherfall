extends "res://tools/gerar_terreno_valen.gd"
## Esculpe o terreno das Ruínas do Amanhã e salva em scenes/world/tomorrow_terrain/. É o maior mapa do jogo: a cidade
## murada ao sul, a praça no meio e três biomas (fornalha a oeste, jardim a leste, arquivo ao norte).
##
##   godot --headless --path godot_project --script res://tools/gerar_terreno_tomorrow.gd
##
## ATENÇÃO: rodar de novo apaga retoques feitos à mão no editor do Terrain3D.

const CITY := Vector2(0, 205)
const PLAZA := Vector2(0, 15)
const FOUNDRY := Vector2(-265, 60)
const FURNACE := Vector2(-335, -50)
const GARDEN := Vector2(265, 60)
const GREENHOUSE := Vector2(330, -50)
const ARCHIVE := Vector2(0, -200)
const SHELVES := Vector2(130, -285)
const CRATER := Vector2(0, -372)

## x, z, raio, altura
const AREAS: Array[Vector4] = [
	Vector4(0, 372, 18, 2),        # Porta do Amanhã
	Vector4(0, 205, 76, 4),        # Vésper
	Vector4(0, 106, 24, 3.5),      # Farol do Portão Norte
	Vector4(0, 15, 34, 3),         # Praça das Três Horas
	Vector4(-196, 92, 14, 2.5),    # Posto do Baltazar
	Vector4(196, 92, 14, 4),       # Posto da Olívia
	Vector4(-212, 62, 26, 2),      # Farol da Fundição
	Vector4(-268, 62, 52, 1.5),    # Fornalha Negra
	Vector4(-335, -50, 32, -1),    # Boca da Fornalha
	Vector4(212, 62, 28, 4.5),     # Farol do Jardim
	Vector4(268, 62, 52, 5),       # Jardim de Vidro
	Vector4(330, -50, 32, 7),      # Estufa-Mãe
	Vector4(0, -106, 24, 4.5),     # Farol do Arquivo
	Vector4(0, -200, 48, 6),       # Arquivo das Horas
	Vector4(130, -285, 32, 8),     # Estantes Paradas
	Vector4(0, -372, 38, 2),       # Cratera do Meio-Dia
	Vector4(-215, -150, 22, 3),    # Desvio do oeste
	Vector4(245, -165, 22, 8),     # Desvio do leste
]

const TRAILS: Array = [
	[Vector3(0, 372, 2), Vector3(6, 330, 3), Vector3(0, 280, 4), Vector3(0, 205, 4)],
	[Vector3(0, 205, 4), Vector3(0, 139, 4), Vector3(0, 106, 3.5), Vector3(-3, 60, 3.2), Vector3(0, 15, 3)],
	[Vector3(0, 205, 4), Vector3(-66, 205, 4), Vector3(-108, 186, 3.4), Vector3(-160, 132, 3), Vector3(-196, 92, 2.5), Vector3(-212, 62, 2)],
	[Vector3(0, 205, 4), Vector3(66, 205, 4), Vector3(108, 186, 4), Vector3(160, 132, 4), Vector3(196, 92, 4), Vector3(212, 62, 4.5)],
	[Vector3(0, 15, 3), Vector3(-60, 22, 2.8), Vector3(-130, 40, 2.4), Vector3(-212, 62, 2), Vector3(-268, 62, 1.5)],
	[Vector3(0, 15, 3), Vector3(60, 22, 3.4), Vector3(130, 40, 4), Vector3(212, 62, 4.5), Vector3(268, 62, 5)],
	[Vector3(-268, 62, 1.5), Vector3(-296, 10, 0.4), Vector3(-335, -50, -1)],
	[Vector3(268, 62, 5), Vector3(296, 10, 6), Vector3(330, -50, 7)],
	[Vector3(0, 15, 3), Vector3(4, -50, 3.8), Vector3(0, -106, 4.5), Vector3(-4, -150, 5.2), Vector3(0, -200, 6)],
	[Vector3(0, -200, 6), Vector3(66, -236, 7), Vector3(130, -285, 8)],
	[Vector3(0, -200, 6), Vector3(-22, -262, 5), Vector3(-8, -320, 3), Vector3(0, -372, 2)],
	# Os atalhos entre os biomas.
	[Vector3(-335, -50, -1), Vector3(-290, -110, 1), Vector3(-215, -150, 3), Vector3(-120, -176, 5), Vector3(0, -200, 6)],
	[Vector3(330, -50, 7), Vector3(296, -120, 7.6), Vector3(245, -165, 8), Vector3(190, -236, 8), Vector3(130, -285, 8)],
]
## Tom do chão em volta de cada lugar: [centro, raio, cor].
const BIOMES: Array = [
	[CITY, 130.0, Color(0.9, 0.84, 0.9)],
	[PLAZA, 90.0, Color(0.86, 0.8, 0.9)],
	[FOUNDRY, 130.0, Color(0.98, 0.76, 0.7)],
	[FURNACE, 90.0, Color(0.9, 0.66, 0.6)],
	[Vector2(-215, -150), 60.0, Color(0.62, 0.5, 0.6)],
	[GARDEN, 130.0, Color(0.7, 0.98, 0.92)],
	[GREENHOUSE, 90.0, Color(0.66, 0.94, 0.94)],
	[Vector2(245, -165), 60.0, Color(0.6, 0.86, 0.98)],
	[ARCHIVE, 120.0, Color(0.74, 0.78, 1.0)],
	[SHELVES, 90.0, Color(0.7, 0.8, 1.0)],
	[CRATER, 80.0, Color(0.62, 0.5, 0.74)],
]
## Pisos calçados: x, z, raio.
const PAVED: Array[Vector3] = [
	Vector3(0, 205, 60), Vector3(0, 15, 25), Vector3(0, 372, 9), Vector3(-268, 62, 16), Vector3(-335, -50, 25), Vector3(330, -50, 25), Vector3(0, -200, 26),
	Vector3(130, -285, 25), Vector3(0, -372, 31), Vector3(0, 106, 12), Vector3(-212, 62, 10), Vector3(212, 62, 10), Vector3(0, -106, 10),
]


func _init() -> void:
	size = 896
	output = "res://scenes/world/tomorrow_terrain"
	flats = AREAS
	paths = TRAILS
	plaza_radius = 0.0


func _assets() -> Terrain3DAssets:
	return load(TEXTURES + "/terrain_assets.tres")


## O jardim é o único lugar onde ainda cresce alguma coisa.
func _cover(point: Vector2) -> float:
	var near := minf(point.distance_to(GARDEN), point.distance_to(GREENHOUSE) + 20.0)
	return lerpf(0.75, 0.05, smoothstep(70.0, 130.0, near))


## Na terra queimada da fornalha as trilhas são calçadas, para se verem.
func _is_stone(point: Vector2) -> bool:
	return _paved_at(point) > 0.0 or _base(point) == Tex.DIRT


## Terra nua na cidade e na fornalha, pedra em volta do Arquivo e da cratera, e relva escura no resto.
func _base(point: Vector2) -> int:
	var at := point + Vector2.ONE * _wobble.get_noise_2dv(point * 0.5) * 16.0
	if at.distance_to(CITY) < 74.0 or at.distance_to(FOUNDRY) < 92.0 or at.distance_to(FURNACE) < 72.0:
		return Tex.DIRT
	if at.distance_to(ARCHIVE) < 72.0 or at.distance_to(SHELVES) < 58.0 or at.distance_to(CRATER) < 62.0:
		return Tex.ROCK
	return Tex.GRASS


func _paved_at(point: Vector2) -> float:
	var wobble := _wobble.get_noise_2dv(point) * 2.5
	var paved := 0.0
	for place in PAVED:
		paved = maxf(paved, 1.0 - smoothstep(place.z - 1.5, place.z, point.distance_to(Vector2(place.x, place.y)) + wobble))
	return paved * (1.0 - _scar_at(point))


## Em Vésper o calçamento falta em manchas, onde as bombas caíram; as ruas principais e a praça continuam inteiras.
func _scar_at(point: Vector2) -> float:
	var from_center := point - CITY
	if from_center.length() > 64.0:
		return 0.0
	var street := minf(absf(from_center.x), absf(from_center.y))
	var calm := smoothstep(4.0, 8.0, street) * smoothstep(13.0, 19.0, from_center.length())
	return smoothstep(0.1, 0.24, _wobble.get_noise_2dv(point * 0.62 + Vector2(90, 40))) * calm


func _sample(point: Vector2) -> Vector2:
	var result := super(point)
	result.y = maxf(result.y, _paved_at(point))
	return result


## O centro da cratera afunda um pouco, com um degrau redondo.
func _carve(point: Vector2, height: float) -> float:
	return height - 0.7 * (1.0 - smoothstep(12.5, 14.0, point.distance_to(CRATER)))


func _color_map() -> Image:
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	for iz in size:
		for ix in size:
			var point := Vector2(ix - size / 2.0, iz - size / 2.0)
			var turn := Vector2(_hills.get_noise_2dv(point * 2.0), _hills.get_noise_2dv(point * 2.0 + Vector2(500, 0))) * 26.0
			var total := 0.12
			var color := Color(0.7, 0.68, 0.8) * total
			for biome: Array in BIOMES:
				var weight := 1.0 - smoothstep(0.35, 1.0, (point + turn).distance_to(biome[0]) / float(biome[1]))
				color += biome[2] * weight
				total += weight
			color /= total
			# Fuligem e poeira em manchas largas, para o chão não ficar todo igual.
			color *= 1.0 + _wobble.get_noise_2dv(point * 0.45 + Vector2(300, 0)) * 0.42
			# O alfa em 0,5 deixa o brilho como está.
			image.set_pixel(ix, iz, Color(color.r, color.g, color.b, 0.5))
	image.generate_mipmaps()
	return image
