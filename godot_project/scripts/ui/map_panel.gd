class_name MapPanel
extends MenuPanel
## Mapa grande (tecla M). Um clique leva o herói até o ponto escolhido.

signal place_chosen(point: Vector2)

const SIDE := 520.0

var view: MapView

var _legend: VBoxContainer


func setup(map: GameMap) -> void:
	toggle_action = "map"
	view.setup(map)
	_title.text = map.map["name"]
	_frame.emblem = "map"
	_fill_legend(map)


func open() -> void:
	_show_menu()


func _build() -> void:
	view = MapView.new()
	view.custom_minimum_size = Vector2.ONE * SIDE
	view.place_chosen.connect(_on_place_chosen)
	var row := UiStyle.row(_content, 14)
	row.add_child(view)
	_legend = UiStyle.column(row, 7)
	_legend.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	UiStyle.label(_content, "Clique em um lugar para ir até lá", UiStyle.DIM, 14)


func _on_place_chosen(point: Vector2) -> void:
	close()
	place_chosen.emit(point)


## Só entra na legenda o que existe neste mapa.
func _fill_legend(map: GameMap) -> void:
	UiStyle.label(_legend, "Legenda", UiStyle.GOLD, 15)
	var icons: Array[String] = []
	for npc: Dictionary in map.map["npcs"]:
		var role: Array = MapView.ROLES.get(npc["role"], [])
		if not role.is_empty() and not role[0] in icons:
			icons.append(role[0])
			ItemIcon.labeled(_legend, role[0], role[1], UiStyle.TEXT, 13)
	if map.stash_spot != Vector2.INF and not "stash" in icons:
		ItemIcon.labeled(_legend, "stash", "Seu baú", UiStyle.TEXT, 13)
	if (map.map["spawn_zones"] + map.map.get("summons", [])).any(func(zone: Dictionary) -> bool: return GameDatabase.get_monster_by_id(zone["monster_id"])["tier"] == "boss"):
		ItemIcon.labeled(_legend, "boss", "Chefe", UiStyle.TEXT, 13)
	for entry: Array in [[QuestLog.MAIN_COLOR, "História principal"], [QuestLog.SIDE_COLOR, "Contratos, secundárias\ne eventos"]]:
		var row := UiStyle.row(_legend, 7)
		var sign := UiStyle.label(row, "!", entry[0], 20)
		sign.custom_minimum_size.x = 20.0
		sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UiStyle.label(row, entry[1], UiStyle.TEXT, 13)
	for entry: Array in [[MapView.PERSON, "Moradores"], [Color("#ff5a48"), "Monstros perto"], [UiStyle.GOLD, "Objetivo (losango)"]]:
		var line := UiStyle.row(_legend, 7)
		var dot := Control.new()
		dot.custom_minimum_size = Vector2(20, 20)
		dot.draw.connect(func() -> void: dot.draw_circle(Vector2(10, 10), 5.0, entry[0], true, -1.0, true))
		line.add_child(dot)
		UiStyle.label(line, entry[1], UiStyle.TEXT, 13)
