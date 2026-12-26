class_name MountPanel
extends MenuPanel
## Estábulo do Toren: as montarias em três quadros, com preço, nível e velocidade.

const VIEW := Vector2(236, 196)

var _combat: PlayerCombat
var _cards: HBoxContainer
var _gold: Label
var _how: Label
var _turntables: Array[Node3D] = []
## Montaria -> {"button", "note", "sheet"}
var _parts: Dictionary[String, Dictionary] = {}


func setup(combat: PlayerCombat) -> void:
	_combat = combat


func open() -> void:
	_title.text = "Estábulo do Toren"
	_frame.emblem = "mount"
	if _parts.is_empty():
		for entry: Dictionary in GameDatabase.economy["mounts"]:
			_add_card(entry)
	_refresh()
	_show_menu()


func _build() -> void:
	_gold = ItemIcon.labeled(_content, "gold", "", UiStyle.GOLD, 16)
	_cards = UiStyle.row(_content, 14)
	_how = UiStyle.label(_content, "", UiStyle.GOLD, 17, true)
	UiStyle.label(_content, "Nas viagens longas, o herói monta sozinho. Lutar, esquivar ou levar um golpe o põe no chão, e nas masmorras não dá para montar.", UiStyle.DIM, 14, true)


func _process(delta: float) -> void:
	if visible:
		for table in _turntables:
			table.rotation.y += delta * 0.6


func _add_card(entry: Dictionary) -> void:
	var sheet := PanelContainer.new()
	_cards.add_child(sheet)
	var box := UiStyle.column(sheet, 4)
	box.custom_minimum_size.x = VIEW.x
	var title := UiStyle.label(box, entry["name"], UiStyle.TEXT, 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_view(entry["id"]))
	ItemIcon.labeled(box, "speed", "+%d%% de velocidade" % roundi(entry["speed"] * 100.0), UiStyle.TEXT, 15)
	var note := UiStyle.label(box, entry["text"], UiStyle.DIM, 14, true)
	note.custom_minimum_size.y = 84.0
	note.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var button := UiStyle.button(box, "", _act.bind(entry["id"]))
	_parts[entry["id"]] = {"button": button, "note": note, "sheet": sheet}


func _view(id: String) -> SubViewportContainer:
	var holder := SubViewportContainer.new()
	holder.custom_minimum_size = VIEW
	holder.stretch = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	holder.add_child(viewport)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color.TRANSPARENT
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.55, 0.55, 0.68)
	world.environment.ambient_light_energy = 0.9
	viewport.add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(-0.7, 0.7, 0.0)
	light.light_color = Color(1.0, 0.86, 0.66)
	light.light_energy = 1.5
	viewport.add_child(light)
	var camera := Camera3D.new()
	camera.fov = 30.0
	camera.position = Vector3(0.0, 1.55, 4.6)
	camera.rotation.x = -0.11
	viewport.add_child(camera)
	var table := Node3D.new()
	table.rotation.y = 0.9
	viewport.add_child(table)
	table.add_child(Mount.create(id))
	_turntables.append(table)
	return holder


func _act(id: String) -> void:
	if id in Inventory.mounts:
		Inventory.choose_mount(id)
		Sfx.play_ui("swing", self, -14.0)
	elif Inventory.buy_mount(id, _combat.level):
		Inventory.choose_mount(id)
		Sfx.play_ui("level_up", self, -8.0)
	_refresh()


func _refresh() -> void:
	_gold.text = "Ouro: %d" % Inventory.gold
	_how.text = "Escolha uma montaria e compre-a aqui mesmo." if Inventory.mounts.is_empty() else "Para montar: feche esta janela e aperte X, ou clique no cavalo da barra. X de novo desce."
	for id in _parts:
		var button: Button = _parts[id]["button"]
		var known: bool = id in Inventory.mounts
		var chosen := Inventory.mount == id
		var problem := "" if known else Inventory.mount_problem(id, _combat.level)
		button.text = "Em uso" if chosen else "Usar esta" if known else problem if problem != "" and problem != "Falta ouro" else "Comprar por %d" % Mount.data(id)["price"]
		button.disabled = chosen or problem != ""
		(_parts[id]["sheet"] as PanelContainer).add_theme_stylebox_override("panel", UiStyle.box(Color(0.13, 0.1, 0.085), UiStyle.GOLD if chosen else SteamFrame.BRASS_DARK, 3, 10.0))
