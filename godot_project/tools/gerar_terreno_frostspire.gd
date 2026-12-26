extends "res://tools/gerar_terreno_valen.gd"
## Esculpe o terreno da Cidadela de Gelo Eterno e salva em scenes/world/frostspire_terrain/.
##
##   godot --headless --path godot_project --script res://tools/gerar_terreno_frostspire.gd
##
## ATENÇÃO: rodar de novo apaga retoques feitos à mão no editor do Terrain3D.

## x, z, raio, altura
const AREAS: Array[Vector4] = [
	Vector4(0, 112, 40, 3),       # Muralha dos Braseiros
	Vector4(-30, 38, 32, 4),      # Catedral Cristalina
	Vector4(125, -40, 56, 0),     # Lago Congelado
	Vector4(-135, -35, 26, 2),    # Caravana Soterrada
	Vector4(-110, -170, 36, 5),   # Altar do Vento
	Vector4(0, -205, 22, 6),      # Pé da escadaria
	Vector4(0, -247, 12, 11),     # Portal da Torre
	Vector4(0, 290, 12, 2),       # Portal de Sylvara
	Vector4(20, -60, 16, 3),      # Encruzilhada
]

const TRAILS: Array = [
	[Vector3(0, 290, 2), Vector3(10, 240, 2), Vector3(-6, 180, 3), Vector3(0, 120, 3)],
	[Vector3(0, 112, 3), Vector3(-4, 84, 3.5), Vector3(-28, 62, 4), Vector3(-30, 38, 4)],
	[Vector3(-4, 84, 3.5), Vector3(26, 50, 3), Vector3(30, 0, 3), Vector3(20, -60, 3)],
	[Vector3(20, -60, 3), Vector3(60, -56, 1.5), Vector3(125, -40, 0)],
	[Vector3(20, -60, 3), Vector3(8, -120, 4.5), Vector3(0, -205, 6)],
	[Vector3(0, -205, 6), Vector3(0, -222, 6.2), Vector3(0, -238, 10.8), Vector3(0, -247, 11)],
	[Vector3(20, -60, 3), Vector3(-40, -50, 2.5), Vector3(-90, -42, 2), Vector3(-135, -35, 2)],
	[Vector3(-135, -35, 2), Vector3(-142, -95, 3.5), Vector3(-110, -165, 5)],
	[Vector3(-110, -170, 5), Vector3(-55, -196, 5.5), Vector3(0, -205, 6)],
]


func _init() -> void:
	size = 640
	output = "res://scenes/world/frostspire_terrain"
	flats = AREAS
	paths = TRAILS
	plaza_radius = 0.0
	foliage_cover = 0.07


func _assets() -> Terrain3DAssets:
	return load(TEXTURES + "/terrain_assets.tres")


## Calçamento antigo na muralha, na catedral, no altar e na escadaria.
func _is_stone(point: Vector2) -> bool:
	var wobble := _wobble.get_noise_2dv(point) * 5.0
	for place: Vector3 in [Vector3(0, 114, 22), Vector3(-30, 38, 22), Vector3(-110, -170, 14), Vector3(0, -212, 15), Vector3(0, -240, 13)]:
		if point.distance_to(Vector2(place.x, place.y)) < place.z + wobble:
			return true
	return false


## O lago é um espelho: chão liso logo abaixo do gelo, sem ervas.
func _carve(point: Vector2, height: float) -> float:
	return lerpf(-0.02, height, smoothstep(43.0, 48.0, point.distance_to(Vector2(125, -40))))


func _sample(point: Vector2) -> Vector2:
	var result := super(point)
	if point.distance_to(Vector2(125, -40)) < 37.0:
		result.y = 1.0
	return result
