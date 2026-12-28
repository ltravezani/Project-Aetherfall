extends Node
## Fotografa cada mapa visto de cima e salva em assets/maps/<mapa>.webp, para o minimapa e o mapa grande.
## Rode de novo sempre que o cenário mudar. Precisa de tela, sem "--headless":
##
##   godot --path godot_project res://tools/gerar_mapas.tscn
##
## Para um mapa só: acrescente "-- sylvara_canopy".

const FOLDER := "res://assets/maps/"
## Metros e pontos de cada pedaço fotografado.
const TILE := 64.0
const TILE_PIXELS := 384
const PIXELS_PER_METER := 2.5
const HEIGHT := 70.0
const OUTSIDE := Color("#0d0918")
## Cada mapa tem a sua luz; aqui todos ficam legíveis.
const BRIGHTNESS := {"valen_bastion": 0.92, "sylvara_canopy": 1.15, "frostspire_citadel": 0.72, "crypt_of_embers": 1.35, "lost_tower": 1.2, "tomorrow_ruins": 1.05, "ysmerel_realm": 0.86, "ithravel_castle": 0.95}
## Vãos menores que isto, em células, são casas e pedras cercadas de chão, e não o lado de fora.
const SMALL_GAP := 220


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GraphicsQuality.settings_path = "user://gerar_mapas.cfg"
	SaveGame.active = false
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var wanted := OS.get_cmdline_user_args()
	for id: String in PlayerSession.MAPS:
		if wanted.is_empty() or id in wanted:
			await _photograph(id)
	DirAccess.remove_absolute(GraphicsQuality.settings_path)
	get_tree().quit()


func _photograph(id: String) -> void:
	PlayerSession.reset()
	var map: GameMap = load(PlayerSession.MAPS[id]).instantiate()
	get_tree().root.add_child.call_deferred(map)
	await map.ready
	SaveGame.active = false
	for i in 20:
		await get_tree().process_frame
	_clear_view(map)
	var viewport := SubViewport.new()
	viewport.size = Vector2i.ONE * TILE_PIXELS
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.world_3d = map.get_world_3d()
	add_child(viewport)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = TILE
	camera.near = 0.1
	camera.far = 400.0
	camera.rotation.x = -PI / 2.0
	camera.environment = _daylight()
	viewport.add_child(camera)
	camera.make_current()
	var extent := maxf(map.map["size_meters"]["width"], map.map["size_meters"]["depth"]) / 2.0
	var side := int(extent * 2.0 * PIXELS_PER_METER)
	var picture := Image.create(side, side, false, Image.FORMAT_RGB8)
	var tiles := ceili(extent * 2.0 / TILE)
	var tile_side := int(TILE * PIXELS_PER_METER)
	for row in tiles:
		for column in tiles:
			var center := Vector2(column + 0.5, row + 0.5) * TILE - Vector2.ONE * extent
			camera.position = Vector3(center.x, HEIGHT, center.y)
			if map.terrain != null:
				map.terrain.set_camera(camera)
			for i in 3:
				await RenderingServer.frame_post_draw
			var tile := viewport.get_texture().get_image()
			tile.convert(Image.FORMAT_RGB8)
			tile.resize(tile_side, tile_side, Image.INTERPOLATE_LANCZOS)
			picture.blit_rect(tile, Rect2i(0, 0, tile_side, tile_side), Vector2i(column, row) * tile_side)
	picture = await _finish(map, picture, extent)
	picture.save_webp(FOLDER + id + ".webp", true, 0.9)
	print("Mapa salvo: ", FOLDER + id + ".webp ", picture.get_size())
	viewport.queue_free()
	map.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


## Fora da foto: gente, monstros, textos, fumaça e luzes de efeito. As peças pequenas aparecem de qualquer distância.
func _clear_view(map: GameMap) -> void:
	map.weather.hide()
	map.life.hide()
	map.player.hide()
	for node: Node in map.find_children("*", "", true, false):
		if node is Npc or node is Monster or node is PatrolGuard or node is Label3D or node is GPUParticles3D or node is CPUParticles3D or node is LootDrop:
			node.hide()
		elif node is GeometryInstance3D:
			node.visibility_range_begin = 0.0
			node.visibility_range_end = 0.0
		elif node is DirectionalLight3D:
			node.light_color = Color("#fff0d8")
			node.light_energy = 1.1
			node.rotation = Vector3(deg_to_rad(-52.0), deg_to_rad(38.0), 0.0)
			node.directional_shadow_max_distance = 200.0
		elif node is OmniLight3D or node is SpotLight3D:
			node.distance_fade_enabled = false


func _daylight() -> Environment:
	var result := Environment.new()
	result.background_mode = Environment.BG_COLOR
	result.background_color = OUTSIDE
	result.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	result.ambient_light_color = Color("#d8dcea")
	result.ambient_light_energy = 0.85
	return result


## Escurece o que fica fora da área do jogo e contorna a borda em latão, como em um mapa de expedição.
func _finish(map: GameMap, picture: Image, extent: float) -> Image:
	var cells := int(extent * 2.0 / MapDetail.CELL)
	var area := Image.create(cells, cells, false, Image.FORMAT_L8)
	if map.terrain == null:
		# Na Cripta, tudo o que tem piso; o resto é lava.
		for x in cells:
			for y in cells:
				if map.has_floor((Vector2(x, y) - Vector2.ONE * cells / 2.0) * MapDetail.CELL):
					area.set_pixel(x, y, Color.WHITE)
	for cell: Vector2i in map.detail.reached():
		var pixel := cell + Vector2i.ONE * cells / 2
		if Rect2i(0, 0, cells, cells).has_point(pixel):
			area.set_pixelv(pixel, Color.WHITE)
	for x in cells:
		for y in cells:
			if map.is_water((Vector2(x, y) - Vector2.ONE * cells / 2.0) * MapDetail.CELL):
				area.set_pixel(x, y, Color.WHITE)
	_fill_gaps(area)
	var viewport := SubViewport.new()
	viewport.size = picture.get_size()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var rect := TextureRect.new()
	rect.texture = ImageTexture.create_from_image(picture)
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/map_print.gdshader")
	material.set_shader_parameter("area", ImageTexture.create_from_image(area))
	material.set_shader_parameter("brightness", BRIGHTNESS[map.map_id])
	rect.material = material
	viewport.add_child(rect)
	for i in 3:
		await RenderingServer.frame_post_draw
	var result := viewport.get_texture().get_image()
	result.convert(Image.FORMAT_RGB8)
	viewport.queue_free()
	return result


func _fill_gaps(area: Image) -> void:
	var seen: Dictionary[Vector2i, bool] = {}
	for y in area.get_height():
		for x in area.get_width():
			var start := Vector2i(x, y)
			if seen.has(start) or area.get_pixelv(start).r > 0.5:
				continue
			var gap: Array[Vector2i] = [start]
			seen[start] = true
			var next := 0
			while next < gap.size():
				for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
					var other := gap[next] + step
					if Rect2i(Vector2i.ZERO, area.get_size()).has_point(other) and not seen.has(other) and area.get_pixelv(other).r < 0.5:
						seen[other] = true
						gap.append(other)
				next += 1
			if gap.size() < SMALL_GAP:
				for cell in gap:
					area.set_pixelv(cell, Color.WHITE)
