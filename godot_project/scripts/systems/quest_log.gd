extends Node
## Autoload "QuestLog": missões aceitas, progresso e recompensas. Os textos e metas vêm de quests.json.

signal changed
signal quest_accepted(quest: Dictionary)
signal objective_completed(quest: Dictionary, description: String)
## O mapa usa este sinal para entregar a experiência e o pet.
signal quest_completed(quest: Dictionary)

enum State { LOCKED, AVAILABLE, ACTIVE, READY, DONE }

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
	var needed: Variant = quest["prerequisite_quest_id"]
	return State.AVAILABLE if needed == null or needed in completed else State.LOCKED


func is_objective_done(quest: Dictionary, index: int) -> bool:
	return progress[quest["id"]][index] >= int(quest["objectives"][index]["count"])


func active_quests() -> Array:
	return GameDatabase.quests.filter(func(quest: Dictionary) -> bool: return progress.has(quest["id"]))


func available_quests(map_id: String) -> Array:
	return GameDatabase.quests.filter(func(quest: Dictionary) -> bool:
		return quest["map_id"] == map_id and state(quest) == State.AVAILABLE)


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


## Verdadeiro se alguma missão ativa pede uma conversa com este NPC.
func wants_talk(npc_id: String) -> bool:
	for quest: Dictionary in active_quests():
		for i in quest["objectives"].size():
			var objective: Dictionary = quest["objectives"][i]
			if objective["kind"] == "talk" and objective["target_id"] == npc_id and not is_objective_done(quest, i):
				return true
	return false


func accept(quest: Dictionary) -> bool:
	if state(quest) != State.AVAILABLE:
		return false
	var counts: Array[int] = []
	counts.resize(quest["objectives"].size())
	progress[quest["id"]] = counts
	quest_accepted.emit(quest)
	changed.emit()
	# Quem já tem uma arma refinada não precisa refinar outra.
	var weapons: Array = Inventory.items + Inventory.equipped.values()
	if weapons.any(func(item: Dictionary) -> bool: return item["level"] > 0 and Inventory.slot_of(item) == "weapon"):
		notify("upgrade_item", "any_weapon")
	return true


## Conta um acontecimento ("kill", "talk", "upgrade_item") nas missões ativas.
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
	quest_completed.emit(quest)
	changed.emit()
	return true


func npc_name(npc_id: String) -> String:
	return GameDatabase.get_dialogue(npc_id).get("npc_name", npc_id)


func rewards_text(quest: Dictionary) -> String:
	var parts: Array[String] = ["%d de experiência" % quest["rewards"]["xp"], "%d de ouro" % quest["rewards"]["gold"]]
	for item_id: String in quest["rewards"]["items"]:
		parts.append(GameDatabase.item_for_class(item_id, PlayerSession.class_id)["name"])
	return ", ".join(parts)


func objectives_text(quest: Dictionary) -> String:
	var lines: Array[String] = []
	for i in quest["objectives"].size():
		var objective: Dictionary = quest["objectives"][i]
		var done: int = progress[quest["id"]][i] if progress.has(quest["id"]) else 0
		lines.append("- %s (%d/%d)" % [objective["description"], done, objective["count"]])
	return "\n".join(lines)
