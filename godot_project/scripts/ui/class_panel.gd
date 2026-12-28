class_name ClassPanel
extends SteamFrame
## Criação do personagem: classe, nome, modelo girando e resumo das skills.

signal chosen(class_id: String)
signal canceled

var selected := ""
var start_button: Button

var _buttons: Dictionary[String, Button] = {}
var name_edit: LineEdit
var _view: HeroView
var _name_label: Label
var _role_label: Label
var _text_label: Label
var _skills: GridContainer


func _ready() -> void:
	emblem = "character"
	var body := UiStyle.column(self, 12)
	UiStyle.label(body, "Escolha sua classe", UiStyle.GOLD, 26).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var choices := UiStyle.grid(body, 4)
	for entry: Dictionary in GameDatabase.classes:
		var button := UiStyle.button(choices, entry["name"], select.bind(entry["id"]))
		button.toggle_mode = true
		button.add_theme_color_override("font_pressed_color", UiStyle.GOLD)
		button.custom_minimum_size = Vector2(212, 40)
		UiStyle.add_icon(button, entry["id"])
		_buttons[entry["id"]] = button
	var row := UiStyle.row(body, 18)
	_view = HeroView.create(Vector2(230, 310))
	row.add_child(_view)
	var side := UiStyle.column(row, 5)
	side.custom_minimum_size = Vector2(616, 310)
	_name_label = UiStyle.label(side, "", UiStyle.GOLD, 21)
	_role_label = UiStyle.label(side, "", UiStyle.GOOD, 15)
	_text_label = UiStyle.label(side, "", UiStyle.TEXT, 15, true)
	_skills = UiStyle.grid(side, 2)
	var naming := UiStyle.row(body, 12)
	naming.alignment = BoxContainer.ALIGNMENT_CENTER
	UiStyle.label(naming, "Nome", UiStyle.TEXT, 16)
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Opcional"
	name_edit.max_length = 16
	name_edit.custom_minimum_size.x = 260.0
	name_edit.text_submitted.connect(func(_text: String) -> void: chosen.emit(selected))
	naming.add_child(name_edit)
	var actions := UiStyle.row(body, 12)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	start_button = UiStyle.button(actions, "Começar", func() -> void: chosen.emit(selected))
	start_button.custom_minimum_size.x = 220.0
	UiStyle.button(actions, "Voltar", func() -> void: canceled.emit()).custom_minimum_size.x = 140.0
	select(GameDatabase.classes[0]["id"])


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		canceled.emit()


func select(class_id: String) -> void:
	selected = class_id
	for id in _buttons:
		_buttons[id].set_pressed_no_signal(id == class_id)
	var entry := GameDatabase.get_class_by_id(class_id)
	_name_label.text = entry["name"]
	_role_label.text = "%s. Recurso: %s" % [entry["role"], entry["resource"]]
	_text_label.text = entry["description"]
	UiStyle.clear(_skills)
	var index := 0
	for skill: Dictionary in GameDatabase.skills:
		if skill["class_id"] != class_id:
			continue
		var row := UiStyle.row(_skills, 10)
		row.custom_minimum_size.x = 305.0
		row.add_child(HotbarSlot.create(skill["kind"], str(index + 1), HotbarSlot.SKILL_COLORS[index], skill["note"]))
		var words := UiStyle.column(row, 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiStyle.label(words, skill["name"], UiStyle.TEXT, 15)
		UiStyle.label(words, skill["note"], UiStyle.DIM, 13, true)
		index += 1
	var passive := ClassPassive.of_class(class_id)
	var line := UiStyle.row(_skills, 10)
	line.add_child(HotbarSlot.create(passive["kind"], "", PassiveBadge.COLOR, passive["notes"][0]))
	var about := UiStyle.column(line, 0)
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyle.label(about, "%s (passiva, nível %d)" % [passive["name"], int(passive["levels"][0])], UiStyle.TEXT, 15)
	UiStyle.label(about, passive["notes"][0], UiStyle.DIM, 13, true)
	_view.show_hero(class_id, {"weapon": {"item_id": entry["starting_weapon"], "level": 0}})

