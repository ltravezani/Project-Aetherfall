extends Node
## Autoload responsável por carregar os JSONs gerados pelo pipeline multi-agente.
## Adicione este script em Project Settings -> Autoload como "GameDatabase".

signal database_loaded

var maps: Array = []
var quests: Array = []
var classes: Array = []
var rarities: Array = []
var equipment: Array = []
## Conjuntos: {"id", "name", "class_id", "two", "four"}.
var sets: Array = []
var upgrade_visuals: Array = []
var skills: Array = []
## Passiva de cada classe: ver ClassPassive.
var passives: Array = []
var monsters: Array = []
## Visitas repetidas às masmorras: ver Echoes.
var echoes: Dictionary = {}
## Combates com dificuldade: ver Skirmishes.
var skirmish: Dictionary = {}
## O chefe que volta a cada três horas: ver BellClock.
var world_boss: Dictionary = {}
var lore: Dictionary = {}
var economy: Dictionary = {}
var art_guide: Dictionary = {}
var progression: Dictionary = {}
var village_life: Dictionary = {}

var _items: Dictionary[String, Dictionary] = {}


func _ready() -> void:
	load_all()


func load_all() -> void:
	maps = _load_data("res://data/maps.json", [])
	quests = _load_data("res://data/quests.json", [])

	var cg: Dictionary = _load_data("res://data/characters_and_gear.json", {})
	classes = cg.get("classes", [])
	rarities = cg.get("rarities", [])
	equipment = cg.get("equipment", [])
	sets = cg.get("sets", [])
	for item: Dictionary in equipment:
		_items[item["id"]] = item
	upgrade_visuals = cg.get("upgrade_visuals", [])

	var combat: Dictionary = _load_data("res://data/combat_and_monsters.json", {})
	skills = combat.get("skills", [])
	passives = combat.get("passives", [])
	monsters = combat.get("monsters", [])
	echoes = combat.get("echoes", {})
	skirmish = combat.get("skirmish", {})
	world_boss = combat.get("world_boss", {})

	lore = _load_data("res://data/lore_and_dialogues.json", {})
	economy = _load_data("res://data/economy_and_balance.json", {})
	progression = _load_data("res://data/progression.json", {})
	village_life = _load_data("res://data/village_life.json", {})
	art_guide = _load_data("res://data/art_and_audio_guide.json", {})

	database_loaded.emit()
	print("[GameDatabase] Dados carregados: %d mapas, %d quests, %d classes, %d itens, %d monstros." % [
		maps.size(), quests.size(), classes.size(), equipment.size(), monsters.size()
	])


func get_map_by_id(map_id: String) -> Dictionary:
	for m in maps:
		if m.get("id") == map_id:
			return m
	return {}


func get_item_by_id(item_id: String) -> Dictionary:
	return _items.get(item_id, {})


func get_set_by_id(set_id: String) -> Dictionary:
	for entry in sets:
		if entry.get("id") == set_id:
			return entry
	return {}


func get_class_by_id(class_id: String) -> Dictionary:
	for entry in classes:
		if entry.get("id") == class_id:
			return entry
	return {}


## O item equivalente para a classe: mesmo espaço e o nível exigido mais próximo.
func item_for_class(item_id: String, class_id: String) -> Dictionary:
	var item := get_item_by_id(item_id)
	if item["class_id"] in ["any", class_id]:
		return item
	var best := item
	var best_gap := INF
	for other: Dictionary in equipment:
		var gap := absf(other["req_level"] - item["req_level"])
		if other["slot"] == item["slot"] and other["class_id"] == class_id and not other.has("unique") and gap < best_gap:
			best = other
			best_gap = gap
	return best


func get_material_by_id(material_id: String) -> Dictionary:
	for material in economy.get("materials", []):
		if material.get("id") == material_id:
			return material
	return {}


func get_quest_by_id(quest_id: String) -> Dictionary:
	for q in quests:
		if q.get("id") == quest_id:
			return q
	return {}


func get_monster_by_id(monster_id: String) -> Dictionary:
	for mon in monsters:
		if mon.get("id") == monster_id:
			return mon
	return {}


## Verdadeiro se a espécie já aparece em algum mapa, com estas missões concluídas.
func is_monster_found(monster_id: String, completed: Array[String]) -> bool:
	for map: Dictionary in maps:
		if map.has("needs_quest") and not map["needs_quest"] in completed:
			continue
		for zone: Dictionary in map["spawn_zones"]:
			if zone["monster_id"] == monster_id and (not zone.has("needs_quest") or zone["needs_quest"] in completed):
				return true
	return false


func get_dialogue(npc_id: String) -> Dictionary:
	return lore.get("npc_dialogues", {}).get(npc_id, {})


func _load_data(path: String, fallback: Variant) -> Variant:
	if not FileAccess.file_exists(path):
		push_warning("[GameDatabase] Arquivo não encontrado: %s. Rode scripts/iniciar_projeto.sh." % path)
		return fallback

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("[GameDatabase] Erro ao abrir: %s" % path)
		return fallback

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("data"):
		push_error("[GameDatabase] JSON inválido em: %s" % path)
		return fallback

	return parsed["data"]
