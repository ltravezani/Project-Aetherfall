extends Node
## Fotografa o modelo de cada item e salva em assets/icons/itens/<item>.webp, com fundo transparente.
## Rode de novo sempre que um modelo mudar ou um item novo entrar. Precisa de tela, sem "--headless":
##
##   godot --path godot_project res://tools/gerar_icones.tscn
##
## Para alguns itens só: acrescente "-- hlm_valen glv_valen".

const FOLDER := "res://assets/icons/itens/"
const RENDER := 512
const PIXELS := 128
## Espaço livre em volta do desenho, em pontos do ícone.
const MARGIN := 5
const OUTLINE := Color("#0e0a09")
const OTHERS: PackedStringArray = ["mat_aether_dust", "gem_bless", "gem_soul", "gem_chaos", "mat_star_crystal", "mat_cinder_core", "mat_protection", "mat_hour_shard", "mat_dew_drop", "gold", "potion"]
## Partes do traje que servem de base para cada peça.
const OUTFIT_PARTS := {"helmet": [], "armor": ["Body"], "gloves": ["Arms"], "pants": ["Legs"], "boots": ["Feet"]}
## Como o modelo fica virado para a foto, em radianos.
const POSES := {
	"weapon": Vector3(0.0, 0.35, 0.0), "helmet": Vector3(0.4, PI - 0.55, 0.0), "armor": Vector3(0.1, PI - 0.35, 0.0), "gloves": Vector3(0.0, 0.0, 0.0),
	"hlm_astral": Vector3(0.2, PI - 0.55, 0.0), "hlm_moon": Vector3(0.2, PI - 0.55, 0.0),
	"hlm_moonsilk": Vector3(0.2, PI - 0.55, 0.0), "hlm_whitestag": Vector3(0.15, PI - 0.45, 0.0), "hlm_dawn": Vector3(0.15, PI - 0.45, 0.0), "hlm_heartwood": Vector3(0.15, PI - 0.5, 0.0), "hlm_thaw": Vector3(0.2, PI - 0.55, 0.0), "hlm_thirteen": Vector3(0.1, PI - 0.45, 0.0), "hlm_glass": Vector3(0.1, PI - 0.45, 0.0), "hlm_diver": Vector3(0.12, PI - 0.5, 0.0),
	"pants": Vector3(0.05, PI - 0.4, 0.0), "boots": Vector3(0.3, PI - 0.75, 0.0), "wings": Vector3(0.0, 0.12, 0.0), "pet": Vector3(0.2, PI - 0.6, 0.0),
	"ring": Vector3(0.35, 0.0, 0.0), "pendant": Vector3.ZERO, "earrings": Vector3.ZERO, "material": Vector3(0.3, 0.35, 0.0),
}

var _view: SubViewport
var _camera: Camera3D


func _ready() -> void:
	# Sem interpolação, a câmera pula de um item para o outro na hora.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	GraphicsQuality.settings_path = "user://gerar_icones.cfg"
	SaveGame.active = false
	DirAccess.make_dir_recursive_absolute(FOLDER)
	_build_studio()
	var wanted := OS.get_cmdline_user_args()
	for item: Dictionary in GameDatabase.equipment:
		if wanted.is_empty() or item["id"] in wanted:
			await _photograph(item["id"], item["slot"], await _model(item))
	for id in OTHERS:
		if wanted.is_empty() or id in wanted:
			await _photograph(id, "material", ItemShape.build(id))
	DirAccess.remove_absolute(GraphicsQuality.settings_path)
	get_tree().quit()


func _build_studio() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i.ONE * RENDER
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#b9b4c8")
	world.environment.ambient_light_energy = 0.75
	_view.add_child(world)
	# Luz quente de cima à esquerda e um fio frio por trás, à direita. A mesma para todos os itens.
	for light: Array in [[Vector3(-0.75, -0.6, 0.0), Color("#ffe3bd"), 1.7], [Vector3(-0.35, 2.5, 0.0), Color("#8fb4ff"), 1.3]]:
		var sun := DirectionalLight3D.new()
		sun.rotation = light[0]
		sun.light_color = light[1]
		sun.light_energy = light[2]
		_view.add_child(sun)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.05
	_camera.far = 40.0
	_view.add_child(_camera)


# --- Modelos ---------------------------------------------------------------------------------


func _model(item: Dictionary) -> Node3D:
	match item["slot"]:
		"weapon":
			var weapon := WeaponVisual.new()
			var tilt := Node3D.new()
			tilt.add_child(weapon)
			weapon.show_item({"item_id": item["id"], "level": 0})
			# Os arcos são finos vistos de frente; todas as armas ficam na diagonal.
			weapon.rotation.y = PI / 2.0 if item["class_id"] == "sylvan_ranger" else 0.0
			tilt.rotation.z = -PI / 4.0
			var holder := Node3D.new()
			holder.add_child(tilt)
			return holder
		"wings":
			var wings := WingVisual.new()
			wings.setup_alone()
			wings.show_item({"item_id": item["id"], "level": 0})
			return wings
		"pet":
			var pet := PetLuma.new()
			pet.process_mode = Node.PROCESS_MODE_DISABLED
			return pet
		"helmet", "armor", "gloves", "pants", "boots":
			return await _armor(item)
	return ItemShape.build(item["id"])


## A peça sobre a parte do traje que ela cobre, com o resto do corpo escondido.
func _armor(item: Dictionary) -> Node3D:
	var slot: String = item["slot"]
	var stand := Node3D.new()
	var model := Node3D.new()
	model.name = "Model"
	stand.add_child(model)
	var character := CharacterModel.new()
	character.name = "Character"
	character.rotation.y = PI
	character.animation_source = load("res://assets/characters/quaternius/animations_ual1.glb")
	# O traje de camponês do Artífice não tem luvas; as dele usam as do patrulheiro.
	var bare: bool = item["class_id"] == "any" or (item["class_id"] == "rune_gunblade" and slot == "gloves")
	ClassLook.apply("blade_vanguard" if bare else item["class_id"], character)
	character.outfit_tint *= 2.2 if slot == "pants" else 1.3
	var style: Dictionary = ArmorVisual.STYLES[ArmorVisual.style_of(item["id"])]
	character.outfit_tint = character.outfit_tint.lerp((style["cloth"] as Color).lightened(0.45), 0.55)
	model.add_child(character)
	_view.add_child(stand)
	for mesh: MeshInstance3D in character.skeleton.find_children("*", "MeshInstance3D", true, false):
		var used := false
		for part: String in OUTFIT_PARTS[slot]:
			used = used or mesh.name.contains("_" + part)
		mesh.visible = used and slot != "gloves"
		if used and slot == "gloves":
			_add_glove(character.skeleton, mesh)
	var armor := ArmorVisual.new()
	armor.setup_on(model)
	armor.show_items({slot: {"item_id": item["id"], "level": 0}})
	await get_tree().process_frame
	if slot == "gloves":
		for node in armor.nodes():
			node.visible = (node.get_parent() as BoneAttachment3D).bone_name.ends_with("_l")
	_view.remove_child(stand)
	return stand


## Só o antebraço e a mão esquerda, cortados da malha do traje.
func _add_glove(skeleton: Skeleton3D, source: MeshInstance3D) -> void:
	var wanted := {}
	for i in source.skin.get_bind_count():
		var bone := String(source.skin.get_bind_name(i))
		if bone == "":
			bone = skeleton.get_bone_name(source.skin.get_bind_bone(i))
		var at := skeleton.find_bone(bone)
		while at >= 0:
			if skeleton.get_bone_name(at) == "lowerarm_l":
				wanted[i] = true
			at = skeleton.get_bone_parent(at)
	for surface in source.mesh.get_surface_count():
		var arrays := source.mesh.surface_get_arrays(surface)
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var per_vertex := bones.size() / (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var kept := PackedInt32Array()
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i in range(0, index.size(), 3):
			var share := 0.0
			for corner in 3:
				for k in per_vertex:
					var spot := index[i + corner] * per_vertex + k
					if wanted.has(bones[spot]):
						share += weights[spot]
			if share > 1.9:
				kept.append_array([index[i], index[i + 1], index[i + 2]])
		if kept.is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = kept
		arrays[Mesh.ARRAY_BONES] = null
		arrays[Mesh.ARRAY_WEIGHTS] = null
		var glove := MeshInstance3D.new()
		glove.mesh = ArrayMesh.new()
		(glove.mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		glove.material_override = source.get_surface_override_material(surface)
		skeleton.add_child(glove)


# --- Foto ------------------------------------------------------------------------------------


func _photograph(id: String, slot: String, model: Node3D) -> void:
	if model == null:
		push_error("Sem modelo: %s" % id)
		return
	var turn := Node3D.new()
	_view.add_child(turn)
	turn.add_child(model)
	var pose: Vector3 = POSES.get(id, POSES[slot])
	turn.basis = Basis(Vector3.RIGHT, pose.x) * Basis(Vector3.UP, pose.y) * Basis(Vector3.BACK, pose.z)
	if slot == "gloves":
		turn.basis = Basis(Vector3.BACK, 1.05) * Basis(Vector3.RIGHT, 1.1) * Basis(Vector3.UP, PI)
	for i in 3:
		await get_tree().process_frame
	var frame := _bounds(turn)
	_camera.size = maxf(frame.size.x, frame.size.y) * 1.02
	_camera.position = Vector3(frame.get_center().x, frame.get_center().y, 15.0)
	# Com a janela coberta por outra, o sistema pula quadros e a foto pode sair com a câmera do item anterior.
	# O desenho certo encosta nas bordas; enquanto isso não acontece, espera e tira outra.
	var image: Image
	for attempt in 40:
		await get_tree().process_frame
		RenderingServer.force_draw(false)
		image = _view.get_texture().get_image()
		var used := image.get_used_rect()
		if absi(maxi(used.size.x, used.size.y) - roundi(RENDER / 1.02)) <= 5 and mini(used.position.x, used.position.y) >= 2:
			break
		if attempt == 39:
			push_warning("Foto fora do quadro: %s" % id)
	_finish(image).save_webp(FOLDER + id + ".webp")
	turn.free()
	print("ícone ", id)


## Retângulo que o modelo ocupa visto de frente.
func _bounds(model: Node3D) -> Rect2:
	var low := Vector2.INF
	var high := -Vector2.INF
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		for vertex in mesh.mesh.get_faces():
			var at := mesh.global_transform * vertex
			low = low.min(Vector2(at.x, at.y))
			high = high.max(Vector2(at.x, at.y))
	return Rect2(low, high - low)


## Reduz, centra e passa um contorno escuro, para o desenho se destacar do fundo do quadro.
func _finish(image: Image) -> Image:
	image.convert(Image.FORMAT_RGBA8)
	image.fix_alpha_edges()
	var inside := PIXELS - MARGIN * 2
	image.resize(inside, inside, Image.INTERPOLATE_LANCZOS)
	var canvas := Image.create_empty(PIXELS, PIXELS, false, Image.FORMAT_RGBA8)
	canvas.blit_rect(image, Rect2i(0, 0, inside, inside), Vector2i.ONE * MARGIN)
	var result := canvas.duplicate() as Image
	for y in PIXELS:
		for x in PIXELS:
			var here := canvas.get_pixel(x, y)
			if here.a > 0.98:
				continue
			var near := 0.0
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					if x + dx >= 0 and y + dy >= 0 and x + dx < PIXELS and y + dy < PIXELS and dx * dx + dy * dy <= 5:
						near = maxf(near, canvas.get_pixel(x + dx, y + dy).a)
			var edge := near * 0.9
			var alpha := here.a + edge * (1.0 - here.a)
			if alpha > 0.0:
				var color := (here * here.a + OUTLINE * edge * (1.0 - here.a)) / alpha
				result.set_pixel(x, y, Color(color.r, color.g, color.b, alpha))
	return result
