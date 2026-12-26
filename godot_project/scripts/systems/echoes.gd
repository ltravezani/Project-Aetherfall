class_name Echoes
extends RefCounted
## Ecos da Cripta: visitas repetidas depois da história, cada uma com um efeito bom e um ruim.
## As listas e os números vêm de "echoes" em combat_and_monsters.json; a visita em andamento fica em PlayerSession.echo.

const MAP := "crypt_of_embers"
## O que entra na soma de bônus do herói. O resto é lido por quem usa, com value().
const HERO_STATS: PackedStringArray = ["gold", "damage", "speed"]


static func rules() -> Dictionary:
	return GameDatabase.echoes


static func is_running() -> bool:
	return not PlayerSession.echo.is_empty()


## Por que o herói ainda não pode ouvir os ecos, ou vazio.
static func problem(level: int) -> String:
	if not rules()["quest"] in QuestLog.completed:
		return "Os ecos só falam com quem já calou Ignis e entregou a missão ao Erudito Vey"
	return "Os ecos pedem o nível %d" % rules()["min_level"] if level < int(rules()["min_level"]) else ""


## Três visitas para escolher. Ficam as mesmas até uma delas ser feita.
static func offers() -> Array[Dictionary]:
	if PlayerSession.echo_offers.is_empty():
		var good: Array = rules()["good"].duplicate()
		var bad: Array = rules()["bad"].duplicate()
		good.shuffle()
		bad.shuffle()
		for i in 3:
			PlayerSession.echo_offers.append({"good": good[i], "bad": bad[i]})
	return PlayerSession.echo_offers


static func enter(index: int, level: int) -> void:
	PlayerSession.echo = offers()[index].duplicate()
	PlayerSession.echo["level"] = maxi(level, int(rules()["min_level"]))
	PlayerSession.echo_offers.clear()
	PlayerSession.travel(MAP, MAP)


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
