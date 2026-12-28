class_name LootTable
extends RefCounted
## Sorteia drops com as chances de economy_and_balance.json.

const GOLD_COLOR := Color("#ffd257")
const POTION_COLOR := Color("#ff7a8a")
## Folga entre o nível do monstro e o nível exigido pelo equipamento.
const LEVEL_MARGIN := 5
const OWN_CLASS_CHANCE := 0.65
## Peso de cada tipo de peça. O tipo é sorteado antes do item, então nenhum deles engole os outros.
const SLOT_WEIGHTS := {
	"weapon": 16.0, "helmet": 11.0, "armor": 12.0, "gloves": 11.0, "pants": 11.0, "boots": 11.0, "ring": 11.0, "pendant": 8.0, "earrings": 9.0,
}
## Um item pode cair até tantos graus abaixo da raridade própria, com menos bônus.
const RARITY_GAP := 2
## Parte dos equipamentos de uma espécie que é da peça típica dela.
const TYPICAL_CHANCE := 0.4
## Peso extra das peças que faltam ao herói, para nenhum lugar ficar vazio por azar.
const MISSING_BOOST := 3.0


static func roll(monster: Dictionary, rng := RandomNumberGenerator.new()) -> Array[Dictionary]:
	if monster["tier"] == "boss":
		return _roll_boss(monster, rng)
	var table: Dictionary = GameDatabase.economy["drop_tables"]["elite_monster" if monster["tier"] == "elite" else "normal_monster"]
	var drops: Array[Dictionary] = []
	if rng.randf() < table["gold_chance"]:
		var amount := roundi(monster["level"] * rng.randf_range(4.0, 8.0)) + 3
		drops.append(gold_drop(amount))
	if rng.randf() < table["potion_chance"]:
		drops.append({"kind": "potion", "name": "Poção de vida", "color": POTION_COLOR})
	if rng.randf() < table["equipment_chance"]:
		drops.append(_roll_equipment(monster, table["rarity_weights"], rng))
	_roll_unique(monster, table, rng, drops)
	_roll_materials(table, rng, drops)
	_roll_coin(monster, rng, drops)
	return drops


## Os inimigos de Ysmerel deixam a moeda de lá ("coin"), conforme "coin_drops".
static func _roll_coin(monster: Dictionary, rng: RandomNumberGenerator, drops: Array[Dictionary]) -> void:
	if not monster.has("coin"):
		return
	var rule: Array = GameDatabase.economy["coin_drops"][monster["tier"]]
	if rng.randf() < rule[0]:
		drops.append(coins(monster["coin"], rng.randi_range(int(rule[1]), int(rule[2]))))


## Itens únicos caem à parte, sempre da classe do herói, com preferência pelos que ele ainda não tem.
static func _roll_unique(monster: Dictionary, table: Dictionary, rng: RandomNumberGenerator, drops: Array[Dictionary]) -> void:
	if rng.randf() >= table.get("unique_chance", 0.0):
		return
	var owned := {}
	for item: Dictionary in Inventory.items + Inventory.stash + Inventory.equipped.values():
		owned[item["item_id"]] = true
	var chances := {}
	for i in GameDatabase.equipment.size():
		var item: Dictionary = GameDatabase.equipment[i]
		# Os do Sineiro só caem dele, dos combates difíceis e da troca do Otto.
		if item["id"] in table.get("never", bell_uniques()):
			continue
		if item.has("unique") and item["class_id"] == PlayerSession.class_id and item["req_level"] <= int(monster["level"]) + LEVEL_MARGIN:
			chances[i] = 0.15 if owned.has(item["id"]) else 1.0
	if not chances.is_empty():
		var item: Dictionary = GameDatabase.equipment[_pick(chances, rng)]
		drops.append(equipment_drop(item, item["rarity"], int(monster["level"]), rng))


## Itens únicos que são do Sineiro das Três Horas.
static func bell_uniques() -> Array:
	return GameDatabase.economy["drop_tables"][BellClock.rules()["monster_id"]]["featured_drops"].filter(func(id: String) -> bool: return GameDatabase.get_item_by_id(id).has("unique"))


static func shards(amount: int) -> Dictionary:
	return coins("mat_hour_shard", amount)


static func coins(material_id: String, amount: int) -> Dictionary:
	var drop := material_drop(material_id)
	drop["amount"] = amount
	if amount > 1:
		drop["name"] = "%d x %s" % [amount, drop["name"]]
	return drop


## Baú de um farol: rende conforme a dificuldade, e um pouco mais na primeira vitória de cada uma.
static func skirmish_reward(level: int, grade: Dictionary, is_first: bool, rng := RandomNumberGenerator.new()) -> Array[Dictionary]:
	var drops: Array[Dictionary] = [gold_drop(roundi(level * rng.randi_range(26, 34) * grade["gold"]))]
	drops.append(shards(int(grade["shards"]) * (2 if is_first else 1)))
	drops.append(material_drop(["gem_bless", "gem_soul", "gem_chaos"][rng.randi() % 3]))
	for i in int(grade["equipment"]):
		drops.append(random_equipment(level, grade["rarity_weights"], rng))
	_roll_unique({"level": level}, {"unique_chance": grade["unique_chance"], "never": []}, rng, drops)
	return drops


## Uma das trocas do Otto, para a classe do herói. Vazio se não houver o item.
static func offer_drop(offer: Dictionary, rng := RandomNumberGenerator.new()) -> Dictionary:
	if offer["kind"] == "material":
		var drop := material_drop(offer["target"])
		drop["amount"] = int(offer["count"])
		return drop
	var choices := offer_items(offer)
	if offer["kind"] == "set":
		# Primeiro as peças que o herói ainda não tem.
		var missing := choices.filter(func(item: Dictionary) -> bool: return not _has(item["id"]))
		if not missing.is_empty():
			choices = missing
	if choices.is_empty():
		return {}
	var item: Dictionary = choices[rng.randi() % choices.size()]
	return equipment_drop(item, item["rarity"], maxi(PlayerSession.level, int(item["req_level"])), rng)


## Equipamentos que uma troca por Fragmentos de Hora pode dar à classe do herói.
static func offer_items(offer: Dictionary) -> Array:
	if offer["kind"] == "unique":
		return bell_uniques().map(func(id: String) -> Dictionary: return GameDatabase.get_item_by_id(id)).filter(func(item: Dictionary) -> bool: return item["class_id"] == PlayerSession.class_id)
	return GameDatabase.equipment.filter(func(item: Dictionary) -> bool:
		if item["req_level"] != offer["level"] or item.has("unique") or not item["class_id"] in ["any", PlayerSession.class_id]:
			return false
		return item.has("set_id") if offer["kind"] == "set" else item["slot"] == offer["kind"])


static func _has(item_id: String) -> bool:
	return (Inventory.items + Inventory.stash + Inventory.equipped.values()).any(func(item: Dictionary) -> bool: return item["item_id"] == item_id)


## Chefes usam uma tabela com o próprio id: ouro, joias garantidas e vários equipamentos.
static func _roll_boss(boss: Dictionary, rng: RandomNumberGenerator) -> Array[Dictionary]:
	const GEMS: PackedStringArray = ["gem_bless", "gem_soul", "gem_chaos"]
	var table: Dictionary = GameDatabase.economy["drop_tables"][boss["id"]]
	var amount := roundi(boss["level"] * rng.randf_range(90.0, 120.0))
	var drops: Array[Dictionary] = [gold_drop(amount)]
	for i in int(table["guaranteed_gems"]):
		drops.append(material_drop(GEMS[i % GEMS.size()]))
	# O primeiro equipamento é sempre um dos itens especiais do chefe.
	var featured: Array = table["featured_drops"]
	var special := GameDatabase.item_for_class(featured[rng.randi() % featured.size()], PlayerSession.class_id)
	drops.append(equipment_drop(special, special["rarity"], int(boss["level"]), rng))
	for i in int(table["equipment_rolls"]) - 1:
		drops.append(_roll_equipment(boss, table["rarity_weights"], rng))
	_roll_unique(boss, table.merged({"never": []}) if boss["id"] == BellClock.rules().get("monster_id", "") else table, rng, drops)
	_roll_materials(table, rng, drops)
	_roll_coin(boss, rng, drops)
	return drops


static func _roll_materials(table: Dictionary, rng: RandomNumberGenerator, drops: Array[Dictionary]) -> void:
	for material_id: String in table["material_chances"]:
		if rng.randf() < table["material_chances"][material_id]:
			drops.append(material_drop(material_id))


static func gold_drop(base_amount: int) -> Dictionary:
	var amount := roundi(base_amount * (1.0 + HeroProgress.bonus_of("gold") + ItemStats.worn().get("gold", 0.0)))
	return {"kind": "gold", "amount": amount, "name": "%d de ouro" % amount, "color": GOLD_COLOR}


## Equipamento sorteado para um nível, como os dos baús.
static func random_equipment(level: int, weights: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	return _roll_equipment({"level": level}, weights, rng)


## Prêmio dos eventos: ouro, joias e equipamento. A primeira vitória e os monstros gigantes rendem mais.
static func event_reward(level: int, is_first: bool, is_giant: bool, rng := RandomNumberGenerator.new()) -> Array[Dictionary]:
	var drops: Array[Dictionary] = [gold_drop(level * rng.randi_range(26, 34))]
	drops.append(material_drop(["gem_bless", "gem_soul"][rng.randi() % 2]))
	drops.append(random_equipment(level, {"rare": 72.0, "excellent": 24.0, "ancient": 4.0}, rng))
	if is_first:
		drops.append(material_drop("gem_chaos"))
		drops.append(random_equipment(level, {"excellent": 1.0}, rng))
	if is_giant:
		drops.append(random_equipment(level, {"excellent": 85.0, "ancient": 15.0}, rng))
		_roll_unique({"level": level}, {"unique_chance": 0.2}, rng, drops)
	return drops


## Baú do fim de um eco. Cada prêmio extra é mais um equipamento; quem não caiu nenhuma vez ganha um.
static func echo_reward(level: int, is_first: bool, prizes: int, rng := RandomNumberGenerator.new()) -> Array[Dictionary]:
	var drops := event_reward(level, is_first, true, rng)
	drops.append(material_drop("mat_star_crystal"))
	for i in prizes:
		drops.append(random_equipment(level, {"rare": 40.0, "excellent": 45.0, "ancient": 15.0}, rng))
	return drops


static func material_drop(material_id: String) -> Dictionary:
	var material := GameDatabase.get_material_by_id(material_id)
	return {"kind": "material", "material_id": material_id, "name": material["name"], "color": Color(material["color_hex"])}


static func rarity(rarity_id: String) -> Dictionary:
	for entry: Dictionary in GameDatabase.rarities:
		if entry["id"] == rarity_id:
			return entry
	return GameDatabase.rarities[0]


static func rarity_rank(rarity_id: String) -> int:
	return GameDatabase.rarities.find(rarity(rarity_id))


## "level" define a força dos bônus sorteados.
static func equipment_drop(item: Dictionary, rarity_id: String, level := 1, rng := RandomNumberGenerator.new()) -> Dictionary:
	return {
		"kind": "equipment", "item_id": item["id"], "slot": item["slot"], "rarity": rarity_id, "is_unique": item.has("unique"),
		"name": item["name"], "color": ItemStats.UNIQUE_COLOR if item.has("unique") else Color(rarity(rarity_id)["color_hex"]),
		"affixes": ItemStats.roll_affixes(rarity_id, maxi(level, int(item["req_level"])), rng, item["slot"]),
	}


## Sorteia a raridade, depois o tipo da peça e só então o item, com preferência pelos de nível próximo ao do monstro.
static func _roll_equipment(monster: Dictionary, weights: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var rarity_id: String = _pick(weights, rng)
	var limit := int(monster["level"]) + LEVEL_MARGIN
	var by_slot := {}
	for item: Dictionary in GameDatabase.equipment:
		if SLOT_WEIGHTS.has(item["slot"]) and not item.has("unique") and item["req_level"] <= limit and rarity_rank(item["rarity"]) <= rarity_rank(rarity_id) + RARITY_GAP:
			by_slot.get_or_add(item["slot"], []).append(item)
	var slots := {}
	for slot: String in by_slot:
		slots[slot] = SLOT_WEIGHTS[slot] * (MISSING_BOOST if _is_missing(slot) else 1.0)
	var typical: String = monster.get("typical_slot", "")
	var candidates: Array = by_slot[typical if by_slot.has(typical) and rng.randf() < TYPICAL_CHANCE else _pick(slots, rng)]
	# A maior parte serve para a classe do herói; o resto é para vender.
	var useful := candidates.filter(func(item: Dictionary) -> bool: return item["class_id"] in ["any", PlayerSession.class_id])
	if not useful.is_empty() and rng.randf() < OWN_CLASS_CHANCE:
		candidates = useful
	var chances := {}
	for i in candidates.size():
		chances[i] = pow(0.86, limit - int(candidates[i]["req_level"]))
	return equipment_drop(candidates[_pick(chances, rng)], rarity_id, int(monster["level"]), rng)


## Verdadeiro se o herói não veste nem guarda na mochila uma peça deste tipo que ele possa usar.
static func _is_missing(slot: String) -> bool:
	return not Inventory.equipped.has(slot) and not Inventory.items.any(func(item: Dictionary) -> bool:
		var base := GameDatabase.get_item_by_id(item["item_id"])
		return base["slot"] == slot and base["class_id"] in ["any", PlayerSession.class_id])


## Sorteia uma chave conforme o peso dela.
static func _pick(weights: Dictionary, rng: RandomNumberGenerator) -> Variant:
	var total := 0.0
	for weight: float in weights.values():
		total += weight
	var pick := rng.randf() * total
	for key: Variant in weights:
		pick -= weights[key]
		if pick <= 0.0:
			return key
	return weights.keys()[0]
