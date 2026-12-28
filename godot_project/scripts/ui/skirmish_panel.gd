class_name SkirmishPanel
extends MenuPanel
## Escolha da dificuldade no farol: quatro quadros com o que muda na luta e o que o baú rende.

signal chosen(index: int)

const CARD_WIDTH := 196.0

var buttons: Array[Button] = []
## Farol que abriu o painel.
var site: Node3D

var _combat: PlayerCombat
var _note: Label
var _cards: GridContainer


func setup(combat: PlayerCombat) -> void:
	_combat = combat


func open(data: Dictionary) -> void:
	_title.text = data["name"]
	_frame.emblem = "event"
	_note.text = {
		"waves": "Vença as ondas de inimigos que vêm apagar o farol.",
		"hold": "Fique no círculo de luz até o farol carregar. Os inimigos não param de vir.",
		"hunt": "Derrube todos os invasores antes que o tempo acabe.",
	}[data["kind"]] + " Cada dificuldade se abre quando você vence a anterior, em qualquer farol."
	_cards.columns = 4 if get_viewport().get_visible_rect().size.x > 1000.0 else 2
	for old in _cards.get_children():
		old.queue_free()
	buttons.clear()
	for i in Skirmishes.grades().size():
		_add_card(i)
	_show_menu()


func _build() -> void:
	_note = UiStyle.label(_content, "", UiStyle.TEXT, 15, true)
	_note.custom_minimum_size.x = CARD_WIDTH * 2.0 + 60.0
	_cards = UiStyle.grid(_content, 4)


func _add_card(index: int) -> void:
	var grade: Dictionary = Skirmishes.grades()[index]
	var problem := Skirmishes.problem(index, _combat.level)
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UiStyle.box(Color(0.105, 0.072, 0.2), SteamFrame.BRASS_DARK if problem != "" else UiStyle.GOLD, 3, 12.0))
	_cards.add_child(sheet)
	var box := UiStyle.column(sheet, 5)
	box.custom_minimum_size.x = CARD_WIDTH
	UiStyle.label(box, "%s  %s" % [HeroPanel.ROMAN[index + 1], grade["name"]], UiStyle.GOLD if problem == "" else UiStyle.DIM, 19)
	var text := UiStyle.label(box, grade["text"], UiStyle.TEXT, 14, true)
	text.custom_minimum_size = Vector2(CARD_WIDTH, 62.0)
	ItemIcon.labeled(box, "attack", "Inimigos do nível %d" % (_combat.level + int(grade["level"])), UiStyle.TEXT, 14)
	ItemIcon.labeled(box, "mat_hour_shard", "%d Fragmentos de Hora" % grade["shards"], UiStyle.TEXT, 14)
	ItemIcon.labeled(box, "chest", "%d equipamentos" % grade["equipment"], UiStyle.TEXT, 14)
	var button := UiStyle.button(box, "Começar" if problem == "" else problem, func() -> void:
		close()
		chosen.emit(index))
	button.disabled = problem != ""
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	buttons.append(button)
