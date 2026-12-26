class_name TerrainFloor
extends RefCounted
## Colisão do terreno em um só relevo, montada direto das alturas gravadas.
## A que o Terrain3D cria sozinho levava 2 s para abrir os mapas grandes; esta leva poucos milésimos.

## Altura fora das regiões que existem.
const OUTSIDE := -50.0


static func create(terrain: Terrain3D) -> StaticBody3D:
	var data := terrain.data
	var places: Array[Vector2i] = data.get_region_locations()
	var first := places[0]
	var last := places[0]
	for place in places:
		first = first.min(place)
		last = last.max(place)
	var side: int = terrain.region_size
	# Um ponto a mais em cada lado fecha a borda da última região.
	var points := (last - first + Vector2i.ONE) * side + Vector2i.ONE
	var heights := Image.create_empty(points.x, points.y, false, Image.FORMAT_RF)
	heights.fill(Color(OUTSIDE, 0.0, 0.0))
	for place in places:
		heights.blit_rect(data.get_region(place).get_height_map(), Rect2i(0, 0, side, side), (place - first) * side)
	heights.blit_rect(heights, Rect2i(points.x - 2, 0, 1, points.y), Vector2i(points.x - 1, 0))
	heights.blit_rect(heights, Rect2i(0, points.y - 2, points.x, 1), Vector2i(0, points.y - 1))
	var relief := HeightMapShape3D.new()
	relief.map_width = points.x
	relief.map_depth = points.y
	relief.map_data = heights.get_data().to_float32_array()
	var shape := CollisionShape3D.new()
	shape.shape = relief
	shape.scale = Vector3(terrain.vertex_spacing, 1.0, terrain.vertex_spacing)
	var body := StaticBody3D.new()
	body.name = "TerrainFloor"
	body.collision_layer = 1
	body.collision_mask = 0
	var middle := Vector2(first + last + Vector2i.ONE) * side * terrain.vertex_spacing / 2.0
	body.position = Vector3(middle.x, 0.0, middle.y)
	body.add_child(shape)
	return body
