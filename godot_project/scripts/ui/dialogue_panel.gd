class_name DialoguePanel
extends CanvasLayer
## Conversa com NPCs, lida de lore_and_dialogues.json.
## Escolha com o mouse, com as teclas 1 a 9 ou com as setas e Enter. Esc encerra.

signal closed
## O jogador pediu um serviço do NPC, um dos valores de SERVICES. O mapa abre o menu certo.
signal service_requested(service: String)
## Cada fala vai também para o chat.
signal line_said(who: String, text: String, is_hero: bool)

const UNAVAILABLE_TEXT := "(Este serviço ainda não está disponível.)"
const BACK_TEXT := "Voltar"
const ACCEPT_TEXT := "Aceitar missão"
const REWARD_TEXT := "Receber recompensa"
## Opções das falas que abrem um menu.
const POTION_PRICE := 40
const POTION_CHOICES: PackedStringArray = ["Abrir loja", "Comprar poções"]
const BUY_TEXT := "Comprar 1 poção (%d de ouro)" % POTION_PRICE
const BUY_MANY := 5
const BUY_MANY_TEXT := "Comprar %d poções (%d de ouro)" % [BUY_MANY, POTION_PRICE * BUY_MANY]
const HEAL_CHOICE := "Curar e salvar checkpoint"
const BLESSING_CHOICE := "Receber bênção"
const SERVICES := {"Forjar / Refinar (+0 a +15)": "forge", "Vender itens da mochila": "sell", "Ver montarias e pets": "mounts", "Trocar Fragmentos de Hora": "hours", "Trocar Gotas do Orvalho": "dew", "Abrir baú": "stash", "Consultar bestiário": "bestiary"}
## Mural de caçadas do Kael, da Sylph e da Valerie.
const HUNT_CHOICE := "Ver mural de caçadas"
const HUNT_ACCEPT := "Aceitar contrato"
## Opção das falas que dá lugar à missão do momento, ou some se não houver nenhuma.
const QUEST_CHOICE := "Aceitar missão principal"

var _dialogue: Dictionary = {}
## Nas vilas, encher os frascos é de graça.
var free_potions := true

var _npc_id := ""
## Missão que o NPC tem a tratar nesta conversa, e a opção que leva a ela.
var _quest := {}
var _quest_choice := ""

@onready var _name_label: Label = %NameLabel
@onready var _text_label: Label = %TextLabel
@onready var _choices_box: VBoxContainer = %Choices


func _ready() -> void:
	hide()


func is_open() -> bool:
	return visible


func open(npc_id: String) -> bool:
	_dialogue = GameDatabase.get_dialogue(npc_id)
	if _dialogue.is_empty():
		push_warning("NPC sem diálogo: %s" % npc_id)
		return false
	_npc_id = npc_id
	_name_label.text = _dialogue["npc_name"]
	show()
	_show_greeting()
	return true


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


## Deixa livres "margins.x" pontos à esquerda e "margins.y" à direita.
func fit(margins: Vector2) -> void:
	var box: MarginContainer = $Margin
	box.add_theme_constant_override("margin_left", roundi(margins.x))
	box.add_theme_constant_override("margin_right", roundi(margins.y))
	var free := get_viewport().get_visible_rect().size.x - margins.x - margins.y - 60.0
	($Margin/Panel/Content as Control).custom_minimum_size.x = clampf(free, 380.0, 760.0)


func choose(choice: String) -> void:
	line_said.emit("Você", choice, true)
	if choice == BACK_TEXT:
		_show_greeting()
	elif choice == ACCEPT_TEXT:
		QuestLog.accept(_quest)
		_show_page(_quest.get("progress", ""), [BACK_TEXT])
	elif choice == REWARD_TEXT:
		if QuestLog.turn_in(_quest):
			_show_page("Você recebeu: %s." % QuestLog.rewards_text(_quest), [BACK_TEXT])
	elif choice == _quest_choice:
		_show_quest()
	elif choice in POTION_CHOICES:
		if free_potions:
			Inventory.refill_potions()
			_show_shop("Os %d frascos do cinto são por nossa conta, dentro da vila. Quer levar mais?" % Inventory.BELT)
		else:
			_show_shop("Cada poção recupera %d%% da vida." % roundi(PlayerCombat.POTION_HEAL_RATIO * 100.0))
	elif choice in [BUY_TEXT, BUY_MANY_TEXT]:
		var bought := 0
		for i in BUY_MANY if choice == BUY_MANY_TEXT else 1:
			bought += int(Inventory.buy_potion(POTION_PRICE))
		if bought > 0:
			_show_shop("Aqui está. Mais uma?" if bought == 1 else "Aqui estão, %d poções. Mais alguma?" % bought)
		else:
			_show_shop("Não cabe mais nenhuma na sua bolsa." if Inventory.potions >= Inventory.MAX_POTIONS else "Falta ouro para mais uma poção.")
	elif choice == HUNT_CHOICE:
		_show_hunt()
	elif choice == HUNT_ACCEPT:
		HeroProgress.accept_contract()
		_show_page("Boa caçada. O pagamento sai assim que o último cair.", [BACK_TEXT])
	elif choice == HEAL_CHOICE:
		service_requested.emit("heal")
		_show_page("Pronto, suas feridas fecharam. Se você cair aqui dentro, é para cá que vai voltar.", [BACK_TEXT])
	elif choice == BLESSING_CHOICE:
		service_requested.emit("bless")
		_show_page("Uma luz calma envolve suas mãos. Por %d minutos, seus golpes são %d%% mais fortes." % [roundi(PlayerCombat.BLESSING_TIME / 60.0), roundi(PlayerCombat.BLESSING_ATTACK * 100.0)], [BACK_TEXT])
	elif SERVICES.has(choice):
		service_requested.emit(SERVICES[choice])
	elif choice in _dialogue.get("closing_choices", []):
		close()
	else:
		_show_page(_dialogue.get("responses", {}).get(choice, UNAVAILABLE_TEXT), [BACK_TEXT])


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
	elif GameMap.quest_key(event) >= 0:
		# Alt+número não é uma escolha: encerra a conversa e parte para a missão.
		get_viewport().set_input_as_handled()
		close()
		get_tree().call_group("maps", "quest_shortcut", GameMap.quest_key(event))
	elif event is InputEventKey and event.pressed and not event.echo and not event.alt_pressed:
		var index: int = event.keycode - KEY_1
		if index >= 0 and index < _choices_box.get_child_count():
			get_viewport().set_input_as_handled()
			(_choices_box.get_child(index) as Button).pressed.emit()


func _show_greeting() -> void:
	_quest = QuestLog.quest_for_npc(_npc_id)
	_quest_choice = ""
	var choices: Array = _dialogue["choices"].duplicate()
	var index := choices.find(QUEST_CHOICE)
	if index >= 0:
		choices.remove_at(index)
	if not _quest.is_empty():
		match QuestLog.state(_quest):
			QuestLog.State.AVAILABLE:
				_quest_choice = "Nova missão: %s" % _quest["title"]
			QuestLog.State.READY:
				_quest_choice = "Concluir missão: %s" % _quest["title"]
			_:
				_quest_choice = "Sobre a missão: %s" % _quest["title"]
		choices.insert(maxi(index, 0), _quest_choice)
	# Com um modelo de IA ligado aos agentes, há mais de uma saudação.
	var later := later_greeting(_dialogue)
	_show_page(later if later != "" else ([_dialogue["greeting"]] + _dialogue.get("greeting_variants", [])).pick_random(), choices)


## Saudação que mudou com a história: a da última missão concluída da lista, ou vazio.
static func later_greeting(dialogue: Dictionary) -> String:
	var text := ""
	for entry: Dictionary in dialogue.get("later_greetings", []):
		if entry["quest"] in QuestLog.completed:
			text = entry["text"]
	return text


func _show_shop(text: String) -> void:
	_show_page("%s\nVocê tem %d de ouro e %d de %d poções." % [text, Inventory.gold, Inventory.potions, Inventory.MAX_POTIONS], [BUY_TEXT, BUY_MANY_TEXT, BACK_TEXT])


func _show_hunt() -> void:
	var current := HeroProgress.contract
	if not current.is_empty():
		_show_page("Você já tem um contrato: %s. Faltam %d." % [HeroProgress.contract_text(current), current["count"] - current["done"]], [BACK_TEXT])
		return
	var offer := HeroProgress.offer_contract(PlayerSession.level)
	var monster := GameDatabase.get_monster_by_id(offer["monster_id"])
	var xp := HeroProgress.contract_experience(PlayerSession.level)
	_show_page("%s (nível %d), em %s.\nPeça típica: %s.\nRecompensa: %d de ouro%s." % [
		HeroProgress.contract_text(offer), monster["level"], GameDatabase.get_map_by_id(monster["map_id"])["name"], ItemStats.SLOT_NAMES[monster["typical_slot"]].to_lower(), offer["gold"],
		" e %d de experiência" % xp if xp > 0 else ""], [HUNT_ACCEPT, BACK_TEXT])


func _show_quest() -> void:
	var summary := "%s\nRecompensa: %s" % [QuestLog.objectives_text(_quest), QuestLog.rewards_text(_quest)]
	match QuestLog.state(_quest):
		QuestLog.State.AVAILABLE:
			_show_page("%s\n\n%s" % [_quest.get("briefing", _quest["title"]), summary], [ACCEPT_TEXT, BACK_TEXT])
		QuestLog.State.READY:
			_show_page(_quest.get("completion", _quest["title"]), [REWARD_TEXT, BACK_TEXT])
		_:
			_show_page("%s\n\n%s" % [_quest.get("progress", _quest["title"]), summary], [BACK_TEXT])


func _show_page(text: String, choices: Array) -> void:
	_text_label.text = text
	line_said.emit(_dialogue["npc_name"], text, false)
	for button in _choices_box.get_children():
		_choices_box.remove_child(button)
		button.queue_free()
	for i in choices.size():
		var button := Button.new()
		button.text = "%d. %s" % [i + 1, choices[i]]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UiStyle.add_icon(button, _choice_icon(choices[i]))
		button.pressed.connect(choose.bind(choices[i]))
		_choices_box.add_child(button)
	(_choices_box.get_child(0) as Button).grab_focus()


func _choice_icon(choice: String) -> String:
	if choice == _quest_choice and choice != "":
		return "quest_ready" if QuestLog.state(_quest) == QuestLog.State.READY else "quest_new"
	if choice in POTION_CHOICES:
		return "potion"
	if choice in _dialogue.get("closing_choices", []) or choice == BACK_TEXT:
		return "exit"
	return {"forge": "forge", "sell": "gold", "mounts": "mount", "hours": "mat_hour_shard", "dew": "mat_dew_drop"}.get(SERVICES.get(choice, ""), {
		ACCEPT_TEXT: "quest_ready", HUNT_CHOICE: "attack", HUNT_ACCEPT: "quest_ready", REWARD_TEXT: "gold", BUY_TEXT: "potion", BUY_MANY_TEXT: "potion", HEAL_CHOICE: "heal", BLESSING_CHOICE: "bless",
	}.get(choice, "talk"))
