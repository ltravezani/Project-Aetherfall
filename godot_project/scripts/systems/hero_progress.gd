extends Node
## Autoload "HeroProgress": atributos, níveis das skills, maestrias, títulos, juramento e contrato de caça.
## Os números vêm de progression.json, escrito por agents/progression_agent.py. Os pontos livres são calculados
## pelo nível do herói, então partidas antigas também recebem os seus.

signal changed
## Algo foi conquistado. "is_big" pede também o aviso grande.
signal announced(text: String, is_big: bool)
## Contratos altos também pagam experiência; o mapa a entrega.
signal experience_paid(amount: int)

## Atributo -> pontos postos pelo jogador.
var attributes: Dictionary[String, int] = {}
## Skill -> nível; quem não está aqui está no 1.
var ranks: Dictionary[String, int] = {}
var kills: Dictionary[String, int] = {}
var counters: Dictionary[String, int] = {}
## "weapon" ou a espécie -> graus comprados com pontos de maestria.
var mastery: Dictionary[String, int] = {}
var best_refine := 0
var visited: Array[String] = []
var titles: Array[String] = []
## Títulos em uso, na ordem dos espaços. Todos valem ao mesmo tempo; o primeiro aparece sobre o herói.
var worn_titles: Array[String] = []
var oath := ""
## {"monster_id", "count", "done", "gold"}, ou vazio.
var contract := {}
var contract_offer := {}
## Para o título de quem vence Ignis sem poção.
var potion_used := false


func reset() -> void:
	attributes.clear()
	ranks.clear()
	kills.clear()
	counters.clear()
	mastery.clear()
	best_refine = 0
	visited.clear()
	titles.clear()
	worn_titles.clear()
	oath = ""
	contract = {}
	contract_offer = {}
	potion_used = false
	changed.emit()


func to_data() -> Dictionary:
	return {
		"attributes": attributes, "ranks": ranks, "kills": kills, "counters": counters, "mastery": mastery,
		"best_refine": best_refine, "visited": visited, "titles": titles, "worn_titles": worn_titles, "oath": oath, "contract": contract,
	}


func from_data(data: Dictionary) -> void:
	reset()
	attributes.assign(data.get("attributes", {}))
	ranks.assign(data.get("ranks", {}))
	kills.assign(data.get("kills", {}))
	counters.assign(data.get("counters", {}))
	mastery.assign(data.get("mastery", {}))
	best_refine = data.get("best_refine", 0)
	visited.assign(data.get("visited", []))
	titles.assign(data.get("titles", []))
	# Partidas de antes dos cinco espaços guardavam um título só.
	var single: String = data.get("active_title", "")
	worn_titles.assign(data.get("worn_titles", [single] if single != "" else []))
	oath = data.get("oath", "")
	contract = data.get("contract", {})
	changed.emit()


func _rules(part: String) -> Dictionary:
	return GameDatabase.progression[part]


# --- Atributos -------------------------------------------------------------------------------


func primary() -> String:
	return _rules("attributes")["primary"][PlayerSession.class_id]


func free_attributes(level: int) -> int:
	return (mini(level, max_level()) - 1) * int(_rules("attributes")["points_per_level"]) - _total(attributes)


## Limite de pontos em um só atributo.
func attribute_cap(level: int) -> int:
	return (mini(level, max_level()) - 1) * int(_rules("attributes")["cap_per_level"])


## Aplica de uma vez os pontos escolhidos no painel.
func add_attributes(points: Dictionary, level: int) -> bool:
	if _total(points) > free_attributes(level):
		return false
	for id: String in points:
		if points[id] < 0 or attributes.get(id, 0) + points[id] > attribute_cap(level):
			return false
	for id: String in points:
		attributes[id] = attributes.get(id, 0) + points[id]
	changed.emit()
	return true


func max_level() -> int:
	return int(GameDatabase.progression["max_level"])


# --- Skills ----------------------------------------------------------------------------------


func rank(skill_id: String) -> int:
	return ranks.get(skill_id, 1)


func free_skill_points(level: int) -> int:
	var used := 0
	for id in ranks:
		used += ranks[id] - 1
	return mini(level, max_level()) / int(_rules("skills")["levels_per_point"]) - used


## Até onde uma skill pode subir neste nível do herói: dez, e mais um a cada dez níveis a partir do 60.
func rank_cap(level: int) -> int:
	var rules := _rules("skills")
	var above := level - int(rules["high_rank_level"])
	return mini(int(rules["final_rank"]) + (above / int(rules["levels_per_high_rank"]) + 1 if above >= 0 else 0), int(rules["max_rank"]))


func raise_skill(skill_id: String, level: int) -> bool:
	if free_skill_points(level) < 1 or rank(skill_id) >= rank_cap(level):
		return false
	ranks[skill_id] = rank(skill_id) + 1
	if ranks[skill_id] == int(_rules("skills")["milestone_rank"]):
		for skill: Dictionary in GameDatabase.skills:
			if skill["id"] == skill_id:
				announced.emit("Marco de %s: %s" % [skill["name"], _rules("skills")["list"][skill_id]["milestone"]], false)
	changed.emit()
	return true


## Cópia da skill com o nível e os pontos do herói já contados.
func ranked_skill(base: Dictionary, bonuses: Dictionary) -> Dictionary:
	var rules := _rules("skills")
	var skill := base.duplicate()
	var above := rank(base["id"]) - 1
	var growth: Dictionary = rules["list"][base["id"]].get("per_rank", {})
	skill["rank"] = above + 1
	skill["power_ratio"] = base["power_ratio"] * (1.0 + rules["damage_per_rank"] * above) * (1.0 + bonuses.get("skill_damage", 0.0))
	skill["cooldown"] = (base["cooldown"] + growth.get("cooldown", 0.0) * above) * (1.0 + (rules["final_cooldown"] if above + 1 >= int(rules["final_rank"]) else 0.0))
	skill["more_time"] = growth.get("duration", 0.0) * above
	skill["more_ratio"] = growth.get("ratio", 0.0) * above
	skill["has_milestone"] = above + 1 >= int(rules["milestone_rank"])
	return skill


# --- Bônus somados ---------------------------------------------------------------------------


## Tudo o que a evolução dá ao herói. "extra" soma pontos de atributo ainda não aplicados, para a prévia.
func bonus(extra := {}) -> Dictionary:
	var result := {}
	var rules := _rules("attributes")
	for attribute: Dictionary in rules["list"]:
		var points: int = attributes.get(attribute["id"], 0) + extra.get(attribute["id"], 0)
		_sum(result, "attack", points * (rules["primary_attack"] if attribute["id"] == primary() else attribute["attack_other"]))
		for stat: String in attribute["effects"]:
			_sum(result, stat, points * attribute["effects"][stat])
	for map_id: String in _rules("masteries")["exploration"]:
		if is_explored(map_id):
			var reward: Dictionary = _rules("masteries")["exploration"][map_id]
			_sum(result, reward["stat"], reward["value"])
	for id in worn_titles:
		var title := get_title(id)
		if not title.is_empty():
			_sum(result, title["stat"], title["value"])
	for chosen in kept_oaths(PlayerSession.level):
		_sum(result, chosen["stat"], chosen["value"])
	for stat in Echoes.HERO_STATS:
		_sum(result, stat, Echoes.value(stat))
	_sum(result, "damage", weapon_level() * _rules("masteries")["weapon"]["damage_per_level"])
	return result


func bonus_of(stat: String) -> float:
	return bonus().get(stat, 0.0)


static func _sum(into: Dictionary, stat: String, value: float) -> void:
	if value != 0.0:
		into[stat] = into.get(stat, 0.0) + value


static func _total(points: Dictionary) -> int:
	return points.values().reduce(func(sum: int, value: int) -> int: return sum + value, 0)


# --- Maestrias -------------------------------------------------------------------------------


## Um ponto a cada dois níveis do herói. Derrotar monstros não dá pontos, só a experiência de sempre.
func free_mastery_points(level: int) -> int:
	return mini(level, max_level()) / int(_rules("masteries")["levels_per_point"]) - _total(mastery)


func max_mastery(id: String) -> int:
	return int(_rules("masteries")["weapon"]["max_level"]) if id == "weapon" else (_rules("masteries")["bestiary"]["damage"] as Array).size()


## "id" é "weapon" ou uma espécie do bestiário.
func raise_mastery(id: String, level: int) -> bool:
	if free_mastery_points(level) < 1 or mastery.get(id, 0) >= max_mastery(id):
		return false
	mastery[id] = mastery.get(id, 0) + 1
	changed.emit()
	return true


func weapon_level() -> int:
	return mastery.get("weapon", 0)


func bestiary_level(monster_id: String) -> int:
	return mastery.get(monster_id, 0)


func bestiary_damage(monster_id: String) -> float:
	var reached := bestiary_level(monster_id)
	return _rules("masteries")["bestiary"]["damage"][reached - 1] if reached > 0 else 0.0


func is_explored(map_id: String) -> bool:
	return visited_in(map_id) == GameDatabase.get_map_by_id(map_id)["pois"].size()


func visited_in(map_id: String) -> int:
	return GameDatabase.get_map_by_id(map_id)["pois"].filter(func(poi: Dictionary) -> bool: return poi["id"] in visited).size()


## Conta para os títulos e para o contrato de caça.
func record_kill(monster: Dictionary) -> void:
	var id: String = monster["id"]
	kills[id] = kills.get(id, 0) + 1
	if contract.get("monster_id", "") == id:
		contract["done"] += 1
		if contract["done"] >= contract["count"]:
			_finish_contract()
	_check_titles()
	changed.emit()


func visit(poi_id: String, map_id: String) -> void:
	if poi_id in visited:
		return
	visited.append(poi_id)
	if is_explored(map_id):
		announced.emit("Mapa explorado: %s (%s)" % [GameDatabase.get_map_by_id(map_id)["name"], _rules("masteries")["exploration"][map_id]["text"]], false)
	_check_titles()
	changed.emit()


## Conta algo que só vale para títulos, como as vitórias no altar.
func count(id: String) -> void:
	counters[id] = counters.get(id, 0) + 1
	_check_titles()


func record_refine(level: int) -> void:
	best_refine = maxi(best_refine, level)
	_check_titles()


# --- Títulos e juramento ---------------------------------------------------------------------


func get_title(id: String) -> Dictionary:
	for title: Dictionary in GameDatabase.progression["titles"]:
		if title["id"] == id:
			return title
	return {}


func title_name() -> String:
	return get_title(worn_titles[0]).get("name", "") if not worn_titles.is_empty() else ""


func title_progress(title: Dictionary) -> int:
	match title["kind"]:
		"kill":
			return kills.get(title["target"], 0)
		"counter":
			return counters.get(title["target"], 0)
		"refine":
			return best_refine
		"pois":
			return visited.size()
		"chests":
			return PlayerSession.opened.filter(func(id: String) -> bool: return id != "ember_altar" and not QuestLog.OPENED_KINDS.values().any(func(start: String) -> bool: return id.begins_with(start))).size()
		"quests":
			return QuestLog.completed.size()
	return 0


func levels_per_title() -> int:
	return int(_rules("title_slots")["levels_per_slot"])


func most_titles() -> int:
	return int(_rules("title_slots")["most"])


## Um espaço a cada dez níveis, até o limite do jogo.
func title_slots(level: int) -> int:
	return mini(level / levels_per_title(), most_titles())


## Põe o título no próximo espaço livre, ou o tira se já estiver em uso. Falso se não couber.
func toggle_title(id: String, level: int) -> bool:
	if id in worn_titles:
		worn_titles.erase(id)
	elif id in titles and worn_titles.size() < title_slots(level):
		worn_titles.append(id)
	else:
		return false
	changed.emit()
	return true


func _check_titles() -> void:
	for title: Dictionary in GameDatabase.progression["titles"]:
		if not title["id"] in titles and title_progress(title) >= int(title["count"]):
			titles.append(title["id"])
			if worn_titles.size() < title_slots(PlayerSession.level):
				worn_titles.append(title["id"])
			announced.emit("Novo título: %s (%s)" % [title["name"], title["bonus"]], true)
			changed.emit()


## Baús e missões são guardados em outros lugares; quem os muda chama aqui.
func refresh_titles() -> void:
	_check_titles()


func oath_choices() -> Array:
	return _rules("oaths")["classes"][PlayerSession.class_id]


func get_oath(id: String) -> Dictionary:
	for choice: Dictionary in oath_choices():
		if choice["id"] == id:
			return choice
	return {}


## Juramentos que valem agora: o escolhido e, no nível alto, também o outro da classe.
func kept_oaths(level: int) -> Array[Dictionary]:
	var kept: Array[Dictionary] = []
	for choice: Dictionary in oath_choices():
		if oath != "" and (choice["id"] == oath or level >= int(_rules("oaths")["both_level"])):
			kept.append(choice)
	return kept


func swear(id: String, level: int) -> bool:
	if oath != "" or level < int(_rules("oaths")["level"]) or get_oath(id).is_empty():
		return false
	oath = id
	changed.emit()
	return true


# --- Refazer escolhas ------------------------------------------------------------------------


## Preço em ouro para devolver um grupo: "attributes", "skills", "masteries" ou "oath".
func reset_cost(group: String, level: int) -> int:
	return 0 if level <= int(_rules("reset")["free_until"]) else int(_rules("reset")[group]) * level


func reset_group(group: String, level: int) -> bool:
	var cost := reset_cost(group, level)
	if Inventory.gold < cost:
		return false
	Inventory.gold -= cost
	match group:
		"attributes":
			attributes.clear()
		"skills":
			ranks.clear()
		"masteries":
			mastery.clear()
		"oath":
			oath = ""
	Inventory.changed.emit()
	changed.emit()
	return true


# --- Contratos de caça -----------------------------------------------------------------------


## Oferta do momento: uma espécie de nível próximo ao do herói. Fica a mesma até ser aceita.
func offer_contract(level: int, rng := RandomNumberGenerator.new()) -> Dictionary:
	if contract_offer.is_empty():
		var options := GameDatabase.monsters.filter(func(monster: Dictionary) -> bool: return monster["tier"] != "boss" and GameDatabase.is_monster_found(monster["id"], QuestLog.completed))
		options.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(a["level"] - level) < absf(b["level"] - level))
		var pick: Dictionary = options[rng.randi_range(0, 2)]
		var limits: Array = _rules("contracts")["elite_count" if pick["tier"] == "elite" else "count"]
		contract_offer = {"monster_id": pick["id"], "count": rng.randi_range(int(limits[0]), int(limits[1])), "done": 0, "gold": int(pick["level"] * _rules("contracts")["gold_per_level"])}
	return contract_offer


func accept_contract() -> void:
	if contract.is_empty() and not contract_offer.is_empty():
		contract = contract_offer
		contract_offer = {}
		changed.emit()


func contract_text(data: Dictionary) -> String:
	return "Caçar %d: %s" % [data["count"], GameDatabase.get_monster_by_id(data["monster_id"])["name"]]


## O que um contrato paga em experiência: nada até o nível 49; dali em diante, alguns monstros do nível do herói.
func contract_experience(level: int) -> int:
	return roundi(Monster.usual_xp(level) * _rules("contracts")["xp_kills"]) if level >= int(_rules("contracts")["xp_from_level"]) else 0


func _finish_contract() -> void:
	var gold: int = contract["gold"]
	var xp := contract_experience(PlayerSession.level)
	contract = {}
	Inventory.gold += gold
	Inventory.changed.emit()
	announced.emit("Contrato de caça cumprido: +%d de ouro%s" % [gold, " e +%d de experiência" % xp if xp > 0 else ""], true)
	if xp > 0:
		experience_paid.emit(xp)
	count("contracts")
