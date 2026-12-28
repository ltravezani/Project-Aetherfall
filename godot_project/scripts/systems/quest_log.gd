extends Node
## Autoload "QuestLog": missões aceitas, progresso e recompensas. Os textos e metas vêm de quests.json.

signal changed
signal quest_accepted(quest: Dictionary)
signal objective_completed(quest: Dictionary, description: String)
## O mapa usa este sinal para entregar a experiência e o pet.
signal quest_completed(quest: Dictionary)

enum State { LOCKED, AVAILABLE, ACTIVE, READY, DONE }

## Vermelho para a história principal, amarelo para missões secundárias, contratos e eventos.
const MAIN_COLOR := Color("#ff4b3e")
const SIDE_COLOR := Color("#FACC15")
const MAIN_TYPES: PackedStringArray = ["main", "dungeon_main"]
## Objetivos que contam o que já está em PlayerSession.opened: tipo -> começo do id. Assim, quem se adiantou não
## fica sem o que fazer depois de aceitar a missão.
const OPENED_KINDS := {"seal": "ithravel_seal_", "rescue": "ithravel_cage_"}
## Contador de cada passatempo já aproveitado por uma missão.
const PASTIME_SEEN := "pastime_%s_%s"

## Missão ativa -> quanto já foi feito de cada objetivo.
var progress: Dictionary[String, Array] = {}
var completed: Array[String] = []


func reset() -> void:
	progress.clear()
	completed.clear()


func state(quest: Dictionary) -> State:
	var id: String = quest["id"]
	if id in completed:
		return State.DONE
	if progress.has(id):
		for i in quest["objectives"].size():
			if not is_objective_done(quest, i):
				return State.ACTIVE
		return State.READY
	return State.AVAILABLE if _is_next(quest) and PlayerSession.level >= int(quest.get("needs_level", 0)) else State.LOCKED


func _is_next(quest: Dictionary) -> bool:
	var needed: Variant = quest["prerequisite_quest_id"]
	return needed == null or needed in completed


## Missão da história que só espera o herói chegar ao nível dela, ou vazio.
func waiting_story() -> Dictionary:
	for quest: Dictionary in GameDatabase.quests:
		if is_main(quest) and PlayerSession.level < int(quest.get("needs_level", 0)) and not quest["id"] in completed and not progress.has(quest["id"]) and _is_next(quest):
			return quest
	return {}


func is_objective_done(quest: Dictionary, index: int) -> bool:
	return progress[quest["id"]][index] >= int(quest["objectives"][index]["count"])


func active_quests() -> Array:
	return GameDatabase.quests.filter(func(quest: Dictionary) -> bool: return progress.has(quest["id"]))


## Missão que o NPC tem a tratar agora: primeiro a que pode ser entregue, depois a nova, depois a em andamento.
func quest_for_npc(npc_id: String) -> Dictionary:
	var best := {}
	var best_rank := 0
	for quest: Dictionary in GameDatabase.quests:
		var rank := 0
		match state(quest):
			State.READY:
				rank = 3 if quest["turnin_npc_id"] == npc_id else 0
			State.AVAILABLE:
				rank = 2 if quest["giver_npc_id"] == npc_id else 0
			State.ACTIVE:
				rank = 1 if npc_id in [quest["giver_npc_id"], quest["turnin_npc_id"]] else 0
		if rank > best_rank:
			best_rank = rank
			best = quest
	return best


func is_main(quest: Dictionary) -> bool:
	return quest.get("type", "") in MAIN_TYPES


## Cor da missão nos mapas, na lista e sobre os personagens. O que não é missão da história é amarelo.
func color_of(quest: Dictionary) -> Color:
	return MAIN_COLOR if is_main(quest) else SIDE_COLOR


## Verdadeiro se esta missão ativa pede uma conversa com este NPC.
func _asks_talk(quest: Dictionary, npc_id: String) -> bool:
	for i in quest["objectives"].size():
		var objective: Dictionary = quest["objectives"][i]
		if objective["kind"] == "talk" and objective["target_id"] == npc_id and not is_objective_done(quest, i):
			return true
	return false


## Verdadeiro se o NPC tem um mural de caçadas e o herói está sem contrato.
func has_contract(npc_id: String) -> bool:
	return HeroProgress.contract.is_empty() and DialoguePanel.HUNT_CHOICE in GameDatabase.get_dialogue(npc_id).get("choices", [])


## Sinais do NPC, [texto, cor], no máximo um de cada cor: "?" para entregar, "!" para missão nova, conversa pedida
## por uma missão ou contrato de caça disponível.
func signs_for_npc(npc_id: String) -> Array[Array]:
	var found := {}
	for quest: Dictionary in GameDatabase.quests:
		var sign := ""
		match state(quest):
			State.READY:
				sign = "?" if quest["turnin_npc_id"] == npc_id else ""
			State.AVAILABLE:
				sign = "!" if quest["giver_npc_id"] == npc_id else ""
			State.ACTIVE:
				sign = "!" if _asks_talk(quest, npc_id) else ""
		var color := color_of(quest)
		if sign == "?" or sign != "" and not found.has(color):
			found[color] = sign
	if has_contract(npc_id) and not found.has(SIDE_COLOR):
		found[SIDE_COLOR] = "!"
	var signs: Array[Array] = []
	for color: Color in [MAIN_COLOR, SIDE_COLOR]:
		if found.has(color):
			signs.append([found[color], color])
	return signs


## Primeira missão nova, da história ou secundária, entre as que dá para alcançar a partir deste mapa; ou vazio.
func next_offer(map_id: String, of_story: bool) -> Dictionary:
	var best := {}
	for quest: Dictionary in GameDatabase.quests:
		if is_main(quest) == of_story and state(quest) == State.AVAILABLE and (quest["map_id"] == map_id or PlayerSession.next_map(map_id, quest["map_id"]) != ""):
			if best.is_empty() or quest["recommended_level"] < best["recommended_level"]:
				best = quest
	return best


func accept(quest: Dictionary) -> bool:
	if state(quest) != State.AVAILABLE:
		return false
	var counts: Array[int] = []
	counts.resize(quest["objectives"].size())
	for i in counts.size():
		var objective: Dictionary = quest["objectives"][i]
		if OPENED_KINDS.has(objective["kind"]):
			var start: String = OPENED_KINDS[objective["kind"]]
			counts[i] = mini(int(objective["count"]), PlayerSession.opened.filter(func(id: String) -> bool: return id.begins_with(start)).size())
	progress[quest["id"]] = counts
	quest_accepted.emit(quest)
	changed.emit()
	# Quem já tem uma arma refinada não precisa refinar outra.
	var weapons: Array = Inventory.items + Inventory.equipped.values()
	if weapons.any(func(item: Dictionary) -> bool: return item["level"] > 0 and Inventory.slot_of(item) == "weapon"):
		notify("upgrade_item", "any_weapon")
	return true


## Conta um passatempo: cada missão quer passatempos diferentes, então o repetido não soma.
func enjoy(pastime_id: String) -> void:
	var updated := false
	for quest: Dictionary in active_quests():
		for i in quest["objectives"].size():
			if quest["objectives"][i]["kind"] != "pastime" or is_objective_done(quest, i) or is_enjoyed(quest, pastime_id):
				continue
			HeroProgress.counters[PASTIME_SEEN % [quest["id"], pastime_id]] = 1
			progress[quest["id"]][i] += 1
			updated = true
			if is_objective_done(quest, i):
				objective_completed.emit(quest, quest["objectives"][i]["description"])
	if updated:
		changed.emit()


func is_enjoyed(quest: Dictionary, pastime_id: String) -> bool:
	return HeroProgress.counters.has(PASTIME_SEEN % [quest["id"], pastime_id])


## Conta um acontecimento nas missões ativas: "kill", "talk", "upgrade_item", "visit_poi", "echo", "skirmish",
## "escort", "seal", "range" ou "rescue".
func notify(kind: String, target_id: String) -> void:
	var updated := false
	for quest: Dictionary in active_quests():
		for i in quest["objectives"].size():
			var objective: Dictionary = quest["objectives"][i]
			if objective["kind"] == kind and objective["target_id"] == target_id and not is_objective_done(quest, i):
				progress[quest["id"]][i] += 1
				updated = true
				if is_objective_done(quest, i):
					objective_completed.emit(quest, objective["description"])
	if updated:
		changed.emit()


func turn_in(quest: Dictionary) -> bool:
	if state(quest) != State.READY:
		return false
	progress.erase(quest["id"])
	completed.append(quest["id"])
	var rewards: Dictionary = quest["rewards"]
	Inventory.add_drop({"kind": "gold", "amount": int(rewards["gold"]), "name": "%d de ouro" % rewards["gold"], "color": LootTable.GOLD_COLOR})
	for item_id: String in rewards["items"]:
		var item := GameDatabase.item_for_class(item_id, PlayerSession.class_id)
		if item["slot"] == "pet":
			Inventory.add_pet(item)
		else:
			Inventory.add_drop(LootTable.equipment_drop(item, item["rarity"]))
	for material_id: String in rewards.get("materials", {}):
		for i in int(rewards["materials"][material_id]):
			Inventory.add_drop(LootTable.material_drop(material_id))
	quest_completed.emit(quest)
	changed.emit()
	return true


func npc_name(npc_id: String) -> String:
	return GameDatabase.get_dialogue(npc_id).get("npc_name", npc_id)


func rewards_text(quest: Dictionary) -> String:
	var parts: Array[String] = ["%d de experiência" % quest["rewards"]["xp"], "%d de ouro" % quest["rewards"]["gold"]]
	for item_id: String in quest["rewards"]["items"]:
		parts.append(GameDatabase.item_for_class(item_id, PlayerSession.class_id)["name"])
	for material_id: String in quest["rewards"].get("materials", {}):
		parts.append("%d x %s" % [quest["rewards"]["materials"][material_id], GameDatabase.get_material_by_id(material_id)["name"]])
	return ", ".join(parts)


func objectives_text(quest: Dictionary) -> String:
	var lines: Array[String] = []
	for i in quest["objectives"].size():
		var objective: Dictionary = quest["objectives"][i]
		var done: int = progress[quest["id"]][i] if progress.has(quest["id"]) else 0
		lines.append("- %s (%d/%d)" % [objective["description"], done, objective["count"]])
	return "\n".join(lines)
