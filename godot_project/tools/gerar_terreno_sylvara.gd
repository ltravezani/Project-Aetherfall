extends "res://tools/gerar_terreno_valen.gd"
## Esculpe o terreno do Bosque de Sylvara e salva em scenes/world/sylvara_terrain/.
##
##   godot --headless --path godot_project --script res://tools/gerar_terreno_sylvara.gd
##
## ATENÇÃO: rodar de novo apaga retoques feitos à mão no editor do Terrain3D.

## x, z, raio, altura
const AREAS: Array[Vector4] = [
	Vector4(-40, 10, 38, 1),      # Árvore-Mãe
	Vector4(60, -25, 20, 0),      # Ponte das Lanternas, margem oeste
	Vector4(92, -34, 12, 0),      # margem leste
	Vector4(-95, -112, 30, 2),    # Santuário das Águas
	Vector4(110, 50, 44, 1),      # Covil das Teias Rubras
	Vector4(-150, 120, 40, 0),    # Anfiteatro Esquecido
	Vector4(10, 140, 28, 1),      # Acampamento dos Arqueiros
	Vector4(0, 290, 12, 3),       # Portal de Valen
	Vector4(0, -290, 12, 6),      # Portal da Cidadela
	Vector4(148, -186, 18, -2),   # Entrada do Abismo
	Vector4(24, 62, 18, 0),       # Lago
	Vector4(-10, -215, 14, 4),    # Encruzilhada do norte
]

const TRAILS: Array = [
	[Vector3(0, 290, 3), Vector3(-6, 235, 2), Vector3(8, 185, 1), Vector3(10, 140, 1)],
	[Vector3(10, 140, 1), Vector3(-14, 100, 1), Vector3(-32, 62, 1), Vector3(-40, 28, 1)],
	[Vector3(-40, 10, 1), Vector3(10, -8, 0.5), Vector3(60, -30, 0), Vector3(92, -34, 0)],
	[Vector3(92, -34, 0), Vector3(104, 0, 0.5), Vector3(110, 50, 1)],
	[Vector3(92, -34, 0), Vector3(118, -80, 0), Vector3(132, -130, -1), Vector3(148, -186, -2)],
	[Vector3(-40, 10, 1), Vector3(-66, -40, 1.5), Vector3(-95, -98, 2)],
	[Vector3(-84, -100, 2), Vector3(-50, -160, 3), Vector3(-10, -215, 4), Vector3(0, -290, 6)],
	[Vector3(-10, -215, 4), Vector3(50, -205, 2), Vector3(100, -190, 0), Vector3(148, -186, -2)],
	[Vector3(-14, 100, 1), Vector3(-70, 118, 0.5), Vector3(-150, 120, 0)],
	[Vector3(10, 140, 1), Vector3(62, 112, 1), Vector3(110, 60, 1)],
]

## O rio desce da montanha, passa sob a ponte e termina no lago. A água fica em y = -0.2.
const RIVER: PackedVector2Array = [Vector2(48, -92), Vector2(66, -66), Vector2(78, -46), Vector2(78, -18), Vector2(68, 14), Vector2(48, 40), Vector2(26, 60)]
const RIVER_HALF_WIDTH := 3.6
## x, z, raio, nível da água.
const POOLS: Array[Vector4] = [Vector4(24, 64, 13, -0.2), Vector4(-95, -128, 12, 1.8), Vector4(48, -92, 5, -0.2)]
## Trecho da estrada que cruza o rio: aqui o leito não é escavado, e a ponte cobre a passagem.
const BRIDGE := Vector2(78, -32)
const BRIDGE_HALF := Vector2(8.0, 2.6)
const BED := 0.75


func _init() -> void:
	size = 640
	output = "res://scenes/world/sylvara_terrain"
	flats = AREAS
	paths = TRAILS
	plaza_radius = 0.0
	foliage_cover = 0.8


func _assets() -> Terrain3DAssets:
	return load(TEXTURES + "/terrain_assets.tres")


## Pedra antiga só nas ruínas: Santuário e Anfiteatro.
func _is_stone(point: Vector2) -> bool:
	var wobble := _wobble.get_noise_2dv(point) * 5.0
	return point.distance_to(Vector2(-95, -112)) < 34.0 + wobble or point.distance_to(Vector2(-150, 120)) < 36.0 + wobble


func _carve(point: Vector2, height: float) -> float:
	var on_bridge := (point - BRIDGE).abs()
	if on_bridge.x < BRIDGE_HALF.x and on_bridge.y < BRIDGE_HALF.y:
		return height
	var river := INF
	for i in RIVER.size() - 1:
		river = minf(river, point.distance_to(Geometry2D.get_closest_point_to_segment(point, RIVER[i], RIVER[i + 1])))
	river += _wobble.get_noise_2dv(point) * 1.2
	# As margens descem até a água mesmo onde a montanha chega perto.
	var bank := 1.0 - smoothstep(RIVER_HALF_WIDTH + 1.0, RIVER_HALF_WIDTH + 12.0, river)
	height = lerpf(height, minf(height, 0.2), bank)
	height = lerpf(height, -0.2 - BED, 1.0 - smoothstep(RIVER_HALF_WIDTH - 1.6, RIVER_HALF_WIDTH + 1.4, river))
	for pool in POOLS:
		var distance := point.distance_to(Vector2(pool.x, pool.y)) - pool.z + _wobble.get_noise_2dv(point) * 1.2
		height = lerpf(height, minf(height, pool.w + 0.4), 1.0 - smoothstep(1.0, 8.0, distance))
		height = lerpf(height, pool.w - BED, 1.0 - smoothstep(-2.6, 1.0, distance))
	return height
