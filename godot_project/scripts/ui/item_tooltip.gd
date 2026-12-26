class_name ItemTooltip
extends RefCounted
## Ficha de um item: atributos, comparação com o que está em uso, exigências e preço.


static func create(item: Dictionary, player_level: int) -> Control:
	var panel := SteamFrame.new(16.0)
	panel.theme = UiStyle.theme()
	fill(UiStyle.column(panel, 3), item, player_level)
	return panel


static func fill(parent: Node, item: Dictionary, player_level: int) -> void:
	var base := GameDatabase.get_item_by_id(item["item_id"])
	var slot: String = base["slot"]
	var wearing := Inventory.is_equipped(item)
	var row := UiStyle.row(parent, 12)
	row.add_child(ItemSlot.create(item, "", 54.0))
	var names := UiStyle.column(row, 1)
	UiStyle.label(names, ItemStats.full_name(item), ItemStats.color(item), 18)
	UiStyle.label(names, "%s   %s   Nível %d" % [ItemStats.SLOT_NAMES[slot], ItemStats.rarity_label(item), base["req_level"]], UiStyle.DIM, 14)
	if slot == "pet":
		UiStyle.label(parent, base["bonus"].get_slice(" e pode", 0), UiStyle.TEXT, 15, true).custom_minimum_size.x = 300.0
		return
	var mine := ItemStats.totals(item)
	# Compara com a peça que sairia do lugar.
	var place := Inventory.place_for(item)
	var other := {} if wearing or not Inventory.equipped.has(place) else ItemStats.totals(Inventory.equipped[place])
	for stat: String in ItemStats.STATS:
		if not mine.has(stat) and not other.has(stat):
			continue
		var line := "%s %s" % [ItemStats.STATS[stat][0], ItemStats.format(stat, mine.get(stat, 0.0))]
		var difference: float = mine.get(stat, 0.0) - other.get(stat, 0.0)
		var color := UiStyle.TEXT
		if not wearing and absf(difference) > 0.0005:
			line += "  (%s)" % ItemStats.format(stat, difference)
			color = UiStyle.GOOD if difference > 0.0 else UiStyle.BAD
		ItemIcon.labeled(parent, stat, line, color)
	if base.has("unique"):
		var skill: Dictionary = GameDatabase.skills[GameDatabase.skills.find_custom(func(entry: Dictionary) -> bool: return entry["id"] == base["unique"]["skill"])]
		ItemIcon.labeled(parent, "unique", "Muda %s" % skill["name"], ItemStats.UNIQUE_COLOR)
		UiStyle.label(parent, base["unique"]["text"], Color("#ffc4ae"), 15, true).custom_minimum_size.x = 320.0
	_add_set(parent, base)
	if item.get("locked", false):
		ItemIcon.labeled(parent, "lock", "Protegido: não pode ser vendido nem desmontado", UiStyle.DIM, 14)
	var problem := "" if wearing else ItemStats.equip_problem(item, player_level)
	if problem != "":
		UiStyle.label(parent, problem, UiStyle.BAD, 15)
	ItemIcon.labeled(parent, "gold", "Vale %d" % ItemStats.sell_price(item), UiStyle.GOLD, 14)


## Conjunto da peça: quantas estão em uso e os bônus, acesos quando valem.
static func _add_set(parent: Node, base: Dictionary) -> void:
	if not base.has("set_id"):
		return
	var set_data := GameDatabase.get_set_by_id(base["set_id"])
	var worn: int = ItemStats.worn_sets().get(base["set_id"], 0)
	ItemIcon.labeled(parent, "set", "%s (%d de 5)" % [set_data["name"], worn], UiStyle.GOLD)
	UiStyle.label(parent, "2 peças: %s" % set_data["two"], UiStyle.GOOD if worn >= 2 else UiStyle.DIM, 14)
	UiStyle.label(parent, "4 peças: %s" % set_data["four"]["text"], UiStyle.GOOD if worn >= 4 else UiStyle.DIM, 14)
