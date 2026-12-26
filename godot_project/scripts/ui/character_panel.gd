class_name CharacterPanel
extends SteamFrame
## Seleção de personagem: um por arquivo de partida, com o herói vestido como foi salvo.

signal create_requested
signal canceled

## Lugar escolhido.
var selected := -1
var play_button: Button
var delete_button: Button

var _view: HeroView
var _list: VBoxContainer
var _message: Label
var _confirming := false


func _ready() -> void:
	emblem = "character"
	var body := UiStyle.column(self, 12)
	UiStyle.label(body, "Personagens", UiStyle.GOLD, 26).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := UiStyle.row(body, 18)
	_view = HeroView.create(Vector2(230, 320))
	row.add_child(_view)
	_list = UiStyle.column(row, 8)
	_list.custom_minimum_size.x = 370.0
	_message = UiStyle.label(body, "", UiStyle.BAD, 15)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var actions := UiStyle.row(body, 10)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	play_button = UiStyle.icon_button(actions, "play", "Jogar", func() -> void: SaveGame.continue_game(selected))
	play_button.custom_minimum_size.x = 170.0
	delete_button = UiStyle.icon_button(actions, "delete", "Apagar", _on_delete_pressed)
	UiStyle.icon_button(actions, "exit", "Voltar", func() -> void: canceled.emit())
	select(SaveGame.latest_slot())


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		canceled.emit()


func show_message(text: String) -> void:
	_message.text = text


func select(slot: int) -> void:
	selected = slot
	_confirming = false
	_message.text = ""
	delete_button.text = "Apagar"
	UiStyle.clear(_list)
	for i in SaveGame.SLOTS:
		_add_entry(i)
	var data := SaveGame.read_slot(selected)
	play_button.disabled = data.is_empty()
	delete_button.disabled = selected < 0 or not FileAccess.file_exists(SaveGame.slot_path(selected))
	_view.visible = not data.is_empty()
	if not data.is_empty():
		_view.show_hero(data.get("class_id", PlayerSession.DEFAULT_CLASS), data.get("shown", data["equipped"]))


func _add_entry(slot: int) -> void:
	var data := SaveGame.read_slot(slot)
	var button: Button
	if not data.is_empty():
		var class_id: String = data.get("class_id", PlayerSession.DEFAULT_CLASS)
		var class_title: String = GameDatabase.get_class_by_id(class_id)["name"]
		var hero: String = data.get("hero_name", "")
		button = UiStyle.icon_button(_list, class_id, "%s\n%sNível %d, %s" % [hero if hero != "" else class_title, class_title + ". " if hero != "" else "", data["level"], GameDatabase.get_map_by_id(data["map_id"])["name"]], select.bind(slot))
	elif FileAccess.file_exists(SaveGame.slot_path(slot)):
		button = UiStyle.icon_button(_list, "close", "Partida que não pôde ser lida", select.bind(slot))
	else:
		button = UiStyle.icon_button(_list, "skills", "Criar personagem", func() -> void: create_requested.emit())
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 70.0
	button.toggle_mode = true
	button.set_pressed_no_signal(slot == selected)


## Apagar não tem volta, então pede um segundo clique.
func _on_delete_pressed() -> void:
	if not _confirming:
		_confirming = true
		delete_button.text = "Apagar mesmo?"
		_message.text = "Apagar um personagem não tem volta."
		return
	SaveGame.delete_slot(selected)
	select(SaveGame.latest_slot())
