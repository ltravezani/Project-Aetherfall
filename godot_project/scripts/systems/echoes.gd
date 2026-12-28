class_name Echoes
extends RefCounted
## Ecos: visitas repetidas a uma masmorra depois da história dela, cada uma com um efeito bom e um ruim.
## As listas e os números vêm de "echoes" em combat_and_monsters.json; a visita em andamento fica em PlayerSession.echo.

## O que entra na soma de bônus do herói. O resto é lido por quem usa, com value().
const HERO_STATS: PackedStringArray = ["gold", "damage", "speed"]


## Masmorras com ecos, na ordem do jogo.
static func places() -> Dictionary:
	return GameDatabase.echoes["places"]


static func is_running() -> bool:
	return not PlayerSession.echo.is_empty()


## Por que o herói ainda não pode ouvir os ecos deste lugar, ou vazio.
static func problem(level: int, map_id: String) -> String:
	var place: Dictionary = places()[map_id]
	if not place["quest"] in QuestLog.completed:
		return place["locked"]
	return "Os ecos pedem o nível %d" % place["min_level"] if level < int(place["min_level"]) else ""


## Três visitas para escolher. Ficam as mesmas até uma delas ser feita.
static func offers(map_id: String) -> Array[Dictionary]:
	var known: Dictionary = PlayerSession.echo_offers
	if not known.has(map_id):
		var good: Array = GameDatabase.echoes["good"].duplicate()
		var bad: Array = GameDatabase.echoes["bad"].duplicate()
		good.shuffle()
		bad.shuffle()
		var found: Array[Dictionary] = []
		for i in 3:
			found.append({"good": good[i], "bad": bad[i]})
		known[map_id] = found
	var shown: Array[Dictionary] = []
	for offer: Dictionary in known[map_id]:
		shown.append({"good": _in_place(offer["good"], map_id), "bad": _in_place(offer["bad"], map_id)})
	return shown


## O mesmo efeito, com o nome que ele tem neste lugar.
static func _in_place(effect: Dictionary, map_id: String) -> Dictionary:
	return effect.merged(places()[map_id]["swap"].get(effect["id"], {}), true)


static func enter(index: int, level: int, map_id: String) -> void:
	PlayerSession.echo = offers(map_id)[index].duplicate()
	PlayerSession.echo["map"] = map_id
	PlayerSession.echo["level"] = maxi(level, int(places()[map_id]["min_level"]))
	PlayerSession.echo_offers.erase(map_id)
	PlayerSession.travel(map_id, map_id)


## Soma de um número dos dois efeitos da visita; zero fora dela.
static func value(stat: String) -> float:
	var total := 0.0
	for side: String in ["good", "bad"]:
		total += PlayerSession.echo.get(side, {}).get("stats", {}).get(stat, 0.0)
	return total


static func names() -> String:
	return "%s  e  %s" % [PlayerSession.echo["good"]["name"], PlayerSession.echo["bad"]["name"]]


## Deixa um monstro no nível e com a força da visita. Chame antes de adicioná-lo à cena.
static func prepare(monster: Monster) -> void:
	if is_running():
		monster.strengthen(1.0 + value("monster_health"), 1.0 + value("monster_attack"), 1.0 + value("monster_speed"))
