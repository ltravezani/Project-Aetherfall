class_name Forge
extends RefCounted
## Regras do refino do Garin: custos de economy_and_balance.json e sorteio de UpgradeSystem.

const PROTECTION := "mat_protection"
## Parte do ouro que as peças menores pagam. São muitas, e cada uma soma pouco.
const SMALL_GOLD := 0.3


static func max_level(item: Dictionary) -> int:
	return int(GameDatabase.get_item_by_id(item["item_id"])["upgrade_max"])


## Linha da tabela para o próximo refino, ou vazio se o item já está no máximo.
static func next_step(item: Dictionary) -> Dictionary:
	var table: Array = GameDatabase.economy["upgrade_table"]
	if item["level"] >= max_level(item):
		return {}
	var step: Dictionary = table[item["level"]]
	if Inventory.slot_of(item) in ItemStats.SMALL_SLOTS:
		step = step.duplicate()
		step["gold_cost"] = roundi(step["gold_cost"] * SMALL_GOLD)
	# Quem domina a arma gasta menos ouro com ela.
	var mastery: Dictionary = GameDatabase.progression["masteries"]["weapon"]
	if Inventory.slot_of(item) == "weapon" and HeroProgress.weapon_level() >= int(mastery["forge_level"]):
		step = step.duplicate()
		step["gold_cost"] = roundi(step["gold_cost"] * (1.0 - mastery["forge_discount"]))
	return step


## Um material por exigência: o primeiro que o jogador tem ou, se não tiver nenhum, o primeiro da lista.
static func materials_for(step: Dictionary) -> Array[String]:
	var chosen: Array[String] = []
	for options: Array in step["material_options"]:
		var pick: String = options[0]
		for id: String in options:
			if Inventory.material_count(id) > 0:
				pick = id
				break
		chosen.append(pick)
	return chosen


## Quantos níveis se perdem se falhar.
static func levels_at_risk(step: Dictionary) -> int:
	var penalty: String = step["fail_penalty"]
	return 2 if penalty.contains("reduz 2") else 1 if penalty.contains("reduz 1") else 0


## Motivo para não poder refinar agora, ou texto vazio.
static func problem(item: Dictionary) -> String:
	var step := next_step(item)
	if step.is_empty():
		return "Refino máximo alcançado"
	for id in materials_for(step):
		if Inventory.material_count(id) < 1:
			return "Falta: %s" % GameDatabase.get_material_by_id(id)["name"]
	if Inventory.gold < int(step["gold_cost"]):
		return "Faltam %d de ouro" % (int(step["gold_cost"]) - Inventory.gold)
	return ""


## Cobra o custo e sorteia. Devolve {"success", "old_level", "new_level", "protected"} ou vazio se não puder.
static func upgrade(item: Dictionary, protect := false, rng: RandomNumberGenerator = null) -> Dictionary:
	if problem(item) != "":
		return {}
	var step := next_step(item)
	Inventory.gold -= int(step["gold_cost"])
	for id in materials_for(step):
		Inventory.materials[id] -= 1
	var old_level: int = item["level"]
	var result := UpgradeSystem.try_upgrade(old_level, GameDatabase.economy["upgrade_table"], rng)
	var new_level: int = result["new_level"]
	# O amuleto só é gasto quando evita a perda.
	var protected: bool = protect and new_level < old_level and Inventory.material_count(PROTECTION) > 0
	if protected:
		Inventory.materials[PROTECTION] -= 1
		new_level = old_level
	item["level"] = new_level
	Inventory.notify_item_changed(item)
	if result["success"] and Inventory.slot_of(item) == "weapon":
		QuestLog.notify("upgrade_item", "any_weapon")
		HeroProgress.record_refine(new_level)
	return {"success": result["success"], "old_level": old_level, "new_level": new_level, "protected": protected}
