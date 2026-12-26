class_name QuestJournal
extends MenuPanel
## Diário (tecla Q): missões em andamento, disponíveis neste mapa e concluídas.

var _map_id := ""
var _list: VBoxContainer


func setup(map_id: String) -> void:
	_map_id = map_id
	toggle_action = "journal"


func open() -> void:
	_title.text = "Diário de missões"
	_frame.emblem = "journal"
	UiStyle.clear(_list)
	for quest: Dictionary in QuestLog.active_quests():
		var ready: bool = QuestLog.state(quest) == QuestLog.State.READY
		var hint: String = "Pronta: fale com %s." % QuestLog.npc_name(quest["turnin_npc_id"]) if ready else quest.get("progress", "")
		_add(quest["title"], UiStyle.GOLD, "%s\nRecompensa: %s\n%s" % [QuestLog.objectives_text(quest), QuestLog.rewards_text(quest), hint], quest["rewards"].get("items", []))
	for quest: Dictionary in QuestLog.available_quests(_map_id):
		_add(quest["title"], UiStyle.TEXT, "Disponível: fale com %s. Nível recomendado: %d." % [QuestLog.npc_name(quest["giver_npc_id"]), quest["recommended_level"]])
	for id in QuestLog.completed:
		_add(GameDatabase.get_quest_by_id(id)["title"], UiStyle.DIM, "Concluída")
	if _list.get_child_count() == 0:
		UiStyle.label(_list, "Nenhuma missão por aqui.", UiStyle.DIM)
	_show_menu()


func _build() -> void:
	_list = UiStyle.column(UiStyle.scroll(_content, Vector2(620.0, 380.0)), 4)
	_list.custom_minimum_size.x = 600.0


func _add(title: String, color: Color, text: String, rewards: Array = []) -> void:
	UiStyle.label(_list, title, color, 19)
	UiStyle.label(_list, text + ("" if rewards else "\n"), UiStyle.TEXT if color != UiStyle.DIM else UiStyle.DIM, 15, true)
	if rewards.is_empty():
		return
	var row := UiStyle.row(_list, 6)
	for id: String in rewards:
		var base := GameDatabase.item_for_class(id, PlayerSession.class_id)
		var slot := ItemSlot.create(Inventory.make_item(base, base["rarity"]), "", 46.0)
		slot.player_level = PlayerSession.level
		row.add_child(slot)
