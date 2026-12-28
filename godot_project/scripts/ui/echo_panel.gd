class_name EchoPanel
extends MenuPanel
## Escolha da visita aos ecos de uma masmorra: três pares de um efeito bom e um ruim.

const CARD_WIDTH := 232.0

var _combat: PlayerCombat
var _map_id := ""
var _note: Label
var _cards: HBoxContainer
var buttons: Array[Button] = []


func setup(combat: PlayerCombat, map_id: String) -> void:
	_combat = combat
	_map_id = map_id


func open() -> void:
	var place: Dictionary = Echoes.places()[_map_id]
	_title.text = place["name"]
	_frame.emblem = "echo"
	for old in _cards.get_children():
		old.queue_free()
	buttons.clear()
	var problem := Echoes.problem(_combat.level, _map_id)
	_note.text = problem if problem != "" else "%s Os monstros vêm no nível %d, e o selo só abre depois de %d derrotas." % [place["memory"], maxi(_combat.level, int(place["min_level"])), place["kills"]]
	if problem == "":
		var offers := Echoes.offers(_map_id)
		for i in offers.size():
			_add_card(i, offers[i])
	_show_menu()


func _build() -> void:
	_note = UiStyle.label(_content, "", UiStyle.TEXT, 15, true)
	_note.custom_minimum_size.x = CARD_WIDTH * 3.0 + 60.0
	_cards = UiStyle.row(_content, 14)


func _add_card(index: int, offer: Dictionary) -> void:
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UiStyle.box(Color(0.105, 0.072, 0.2), SteamFrame.BRASS_DARK, 3, 12.0))
	_cards.add_child(sheet)
	var box := UiStyle.column(sheet, 6)
	box.custom_minimum_size.x = CARD_WIDTH
	for side: String in ["good", "bad"]:
		var effect: Dictionary = offer[side]
		var color := UiStyle.GOOD if side == "good" else UiStyle.BAD
		ItemIcon.labeled(box, effect["icon"], effect["name"], color, 18)
		var text := UiStyle.label(box, effect["text"], UiStyle.TEXT, 15, true)
		text.custom_minimum_size = Vector2(CARD_WIDTH, 62.0)
	buttons.append(UiStyle.button(box, "Entrar neste eco", _enter.bind(index)))


func _enter(index: int) -> void:
	close()
	Sfx.play_ui("roar", self, -12.0)
	Echoes.enter(index, _combat.level, _map_id)
