class_name ItemStats
extends RefCounted
## Atributos dos equipamentos: base do item, refino e bônus sorteados pela raridade.

## Atributo -> [nome, é porcentagem].
const STATS := {
	"attack": ["Ataque", false], "defense": ["Defesa", false], "health": ["Vida", false],
	"crit_chance": ["Chance Crítica", true], "crit_damage": ["Dano Crítico", true],
	"fury_gain": ["Ganho de Recurso", true], "speed": ["Velocidade", true], "fire_resist": ["Resistência a Fogo", true],
	"cooldown": ["Redução de Recarga", true], "basic_damage": ["Dano do Golpe Comum", true], "health_ratio": ["Vida Máxima", true],
	"potion_heal": ["Cura da Poção", true], "gold": ["Ouro Encontrado", true],
}
## Bônus que a raridade pode sortear: [valor no nível 1, aumento por nível].
const AFFIXES := {
	"attack": [2.5, 0.45], "defense": [2.0, 0.4], "health": [14.0, 3.0],
	"crit_chance": [0.02, 0.0012], "crit_damage": [0.06, 0.005], "fury_gain": [0.05, 0.004], "speed": [0.02, 0.0008],
	"fire_resist": [0.03, 0.002], "potion_heal": [0.02, 0.0012], "gold": [0.04, 0.003],
}
## Bônus que cada peça pode sortear: quem quer crítico olha para as luvas, quem quer andar mais rápido, para as botas.
const SLOT_AFFIXES := {
	"weapon": ["attack", "crit_chance", "crit_damage", "fury_gain", "speed"],
	"helmet": ["defense", "health", "fury_gain"],
	"armor": ["defense", "health", "fury_gain", "fire_resist"],
	"gloves": ["attack", "crit_chance", "crit_damage"],
	"pants": ["defense", "health", "fire_resist"],
	"boots": ["speed", "defense", "fire_resist"],
	"ring": ["attack", "crit_chance", "crit_damage"],
	"pendant": ["health", "fury_gain", "speed"],
	"earrings": ["fire_resist", "gold", "potion_heal"],
}
## Peças menores: bônus mais fracos, em menor número, e refino mais barato.
const SMALL_SLOTS: PackedStringArray = ["helmet", "gloves", "pants", "boots", "ring", "pendant", "earrings"]
const SMALL_POWER := 0.75
## Quantos bônus uma peça menor recebe, do Comum ao Ancestral.
const SMALL_COUNTS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 3)]
## Lugares do herói que recebem o mesmo tipo de peça.
const TWIN_SLOTS := {"ring": "ring2"}
## Nomes usados no texto "bonus" de characters_and_gear.json.
const BONUS_NAMES := {
	"Dano Crítico": "crit_damage", "Resistência a Fogo": "fire_resist",
	"Regeneração de Recurso": "fury_gain", "Velocidade": "speed", "Redução de Recarga": "cooldown",
	"Dano do Golpe Comum": "basic_damage", "Vida Máxima": "health_ratio", "Cura da Poção": "potion_heal", "Ouro Encontrado": "gold",
}
const RARITY_PRICES: Array[float] = [1.0, 1.8, 3.2, 6.0, 12.0]
## Itens únicos mudam uma skill; só este tanto pode estar em uso ao mesmo tempo.
const MAX_UNIQUES := 2
const UNIQUE_COLOR := Color("#ff6b4a")
## Pó etéreo de cada raridade ao desmontar, do Comum ao Ancestral.
const DUST: Array[int] = [1, 2, 3, 5, 8]
const SLOT_NAMES := {
	"weapon": "Arma", "helmet": "Elmo", "armor": "Peito", "gloves": "Luvas", "pants": "Calças", "boots": "Botas",
	"wings": "Asas", "ring": "Anel", "pendant": "Amuleto", "earrings": "Brincos", "pet": "Pet",
}


## Tipo de peça que cabe em um lugar do herói: "ring2" recebe anéis.
static func slot_type(place: String) -> String:
	var type: Variant = TWIN_SLOTS.find_key(place)
	return type if type != null else place


static func roll_affixes(rarity_id: String, level: int, rng: RandomNumberGenerator, slot: String) -> Array[Dictionary]:
	var is_small := slot in SMALL_SLOTS
	var limits: Array = LootTable.rarity(rarity_id)["affix_count"]
	var count := Vector2i(int(limits[0]), int(limits[1]))
	if is_small:
		count = SMALL_COUNTS[LootTable.rarity_rank(rarity_id)]
	var options: Array = SLOT_AFFIXES.get(slot, AFFIXES.keys()).duplicate()
	var affixes: Array[Dictionary] = []
	for i in mini(rng.randi_range(count.x, count.y), options.size()):
		var stat: String = options.pop_at(rng.randi() % options.size())
		var value: float = (AFFIXES[stat][0] + AFFIXES[stat][1] * (level - 1)) * rng.randf_range(0.8, 1.2) * (SMALL_POWER if is_small else 1.0)
		affixes.append({"stat": stat, "value": snappedf(value, 0.001) if STATS[stat][1] else roundf(value)})
	return affixes


## Soma do item: base e bônus fixo crescem com o refino; os bônus sorteados, não.
static func totals(item: Dictionary, level := -1) -> Dictionary:
	var base := GameDatabase.get_item_by_id(item["item_id"])
	var multiplier := UpgradeSystem.get_power_multiplier(int(item["level"]) if level < 0 else level)
	var result := {}
	if base.has("power"):
		result["attack"] = base["power"] * multiplier
	if base.has("defense"):
		result["defense"] = base["defense"] * multiplier
	var fixed := parse_bonus(base.get("bonus", ""))
	for stat: String in fixed:
		result[stat] = result.get(stat, 0.0) + fixed[stat] * multiplier
	for affix: Dictionary in item["affixes"]:
		result[affix["stat"]] = result.get(affix["stat"], 0.0) + affix["value"]
	return result


static func sum(items: Array) -> Dictionary:
	var result := {}
	for item: Dictionary in items:
		var part := totals(item)
		for stat: String in part:
			result[stat] = result.get(stat, 0.0) + part[stat]
	return result


## Tudo o que está em uso, com os bônus de duas peças dos conjuntos.
static func worn() -> Dictionary:
	var result := sum(Inventory.equipped.values())
	var sets := worn_sets()
	for id: String in sets:
		if sets[id] >= 2:
			var bonus := parse_bonus(GameDatabase.get_set_by_id(id)["two"])
			for stat: String in bonus:
				result[stat] = result.get(stat, 0.0) + bonus[stat]
	return result


## Conjunto -> quantas peças dele estão em uso.
static func worn_sets() -> Dictionary:
	var result := {}
	for item: Dictionary in Inventory.equipped.values():
		var id: String = GameDatabase.get_item_by_id(item["item_id"]).get("set_id", "")
		if id != "":
			result[id] = result.get(id, 0) + 1
	return result


## Quanto os conjuntos de quatro peças aumentam o dano de uma skill.
static func set_skill_bonus(skill_id: String) -> float:
	var total := 0.0
	var sets := worn_sets()
	for id: String in sets:
		var four: Dictionary = GameDatabase.get_set_by_id(id)["four"]
		if sets[id] >= 4 and four["skill"] == skill_id:
			total += four["power"]
	return total


## {"skill", "effect", "text"} de um item único, ou vazio.
static func unique_of(item: Dictionary) -> Dictionary:
	return GameDatabase.get_item_by_id(item["item_id"]).get("unique", {})


## Efeitos únicos em uso.
static func worn_uniques() -> PackedStringArray:
	var effects: PackedStringArray = []
	for item: Dictionary in Inventory.equipped.values():
		if not unique_of(item).is_empty():
			effects.append(unique_of(item)["effect"])
	return effects


static func rarity_label(item: Dictionary) -> String:
	return LootTable.rarity(item["rarity"])["label"] if unique_of(item).is_empty() else "Único"


## Lê textos como "+8% Dano Crítico, +6% Resistência a Fogo".
static func parse_bonus(text: String) -> Dictionary:
	var result := {}
	for part in text.split(", ", false):
		var words := part.split("% ")
		if words.size() == 2 and BONUS_NAMES.has(words[1]):
			result[BONUS_NAMES[words[1]]] = words[0].to_float() / 100.0
	return result


static func format(stat: String, value: float) -> String:
	return "%s%.1f%%" % ["+" if value >= 0.0 else "", value * 100.0] if STATS[stat][1] else "%+d" % roundi(value)


static func full_name(item: Dictionary) -> String:
	return item["name"] + (" +%d" % item["level"] if item["level"] > 0 else "")


static func color(item: Dictionary) -> Color:
	return Color(LootTable.rarity(item["rarity"])["color_hex"]) if unique_of(item).is_empty() else UNIQUE_COLOR


## Motivo para não poder equipar, ou texto vazio.
static func equip_problem(item: Dictionary, player_level: int) -> String:
	var base := GameDatabase.get_item_by_id(item["item_id"])
	if not base["class_id"] in ["any", PlayerSession.class_id]:
		for entry: Dictionary in GameDatabase.classes:
			if entry["id"] == base["class_id"]:
				return "Só para %s" % entry["name"]
	if player_level < int(base["req_level"]):
		return "Requer nível %d" % base["req_level"]
	if base.has("unique") and not Inventory.is_equipped(item):
		# Trocar um único por outro no mesmo lugar é permitido.
		var place := Inventory.place_for(item)
		var others := Inventory.equipped.keys().filter(func(other: String) -> bool: return other != place and not unique_of(Inventory.equipped[other]).is_empty())
		if others.size() >= MAX_UNIQUES:
			return "Só %d itens únicos por vez" % MAX_UNIQUES
	return ""


static func sell_price(item: Dictionary) -> int:
	var base := GameDatabase.get_item_by_id(item["item_id"])
	return roundi((12.0 + base["req_level"] * 4.0) * RARITY_PRICES[LootTable.rarity_rank(item["rarity"])] * (1.0 + item["level"] * 0.5))


## Pó etéreo que sobra ao desmontar. O refino devolve parte do que foi gasto.
static func dust(item: Dictionary) -> int:
	return DUST[LootTable.rarity_rank(item["rarity"])] + int(item["level"]) + (6 if not unique_of(item).is_empty() else 0)
