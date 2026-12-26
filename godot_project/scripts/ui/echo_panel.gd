class_name EchoPanel
extends MenuPanel
## Escolha da visita aos ecos da Cripta: três pares de um efeito bom e um ruim.

const CARD_WIDTH := 232.0

var _combat: PlayerCombat
var _note: Label
var _cards: HBoxContainer
var buttons: Array[Button] = []


func setup(combat: PlayerCombat) -> void:
	_combat = combat


func open() -> void:
	_title.text = "Ecos da Cripta"
	_frame.emblem = "echo"
	for old in _cards.get_children():
		old.queue_free()
	buttons.clear()
	var problem := Echoes.problem(_combat.level)
	_note.text = problem if problem != "" else "A Cripta se lembra de cada batalha. Os monstros vêm no nível %d, e o selo só abre depois de %d derrotas." % [maxi(_combat.level, int(Echoes.rules()["min_level"])), Echoes.rules()["kills"]]
	if problem == "":
		var offers := Echoes.offers()
		for i in offers.size():
			_add_card(i, offers[i])
	_show_menu()


func _build() -> void:
	_note = UiStyle.label(_content, "", UiStyle.TEXT, 15, true)
	_note.custom_minimum_size.x = CARD_WIDTH * 3.0 + 60.0
	_cards = UiStyle.row(_content, 14)


func _add_card(index: int, offer: Dictionary) -> void:
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UiStyle.box(Color(0.13, 0.1, 0.085), SteamFrame.BRASS_DARK, 3, 12.0))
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
	Echoes.enter(index, _combat.level)
