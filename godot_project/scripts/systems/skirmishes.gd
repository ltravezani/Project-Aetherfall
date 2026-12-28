class_name Skirmishes
extends RefCounted
## Combates dos faróis das Ruínas do Amanhã. As dificuldades vêm de "skirmish" em combat_and_monsters.json; cada uma se
## abre ao vencer a anterior, em qualquer farol.

## Quantas dificuldades o herói já venceu, na ordem.
const BEST := "skirmish_best"


static func grades() -> Array:
	return GameDatabase.skirmish["grades"]


## Por que esta dificuldade ainda não pode ser escolhida, ou vazio.
static func problem(index: int, level: int) -> String:
	var needed := int(GameDatabase.skirmish["min_level"])
	if level < needed:
		return "Pede o nível %d" % needed
	if int(HeroProgress.counters.get(BEST, 0)) < index:
		return "Vença antes: %s" % grades()[index - 1]["name"]
	var quest: String = grades()[index].get("needs_quest", "")
	if quest != "" and not quest in QuestLog.completed:
		return "Pede a missão %s" % GameDatabase.get_quest_by_id(quest)["title"]
	return ""


## Conta a vitória nos títulos e nas missões. Uma dificuldade maior vale também pelas menores. Verdadeiro na primeira vez.
static func record(index: int) -> bool:
	var is_first := int(HeroProgress.counters.get(BEST, 0)) <= index
	HeroProgress.counters[BEST] = maxi(int(HeroProgress.counters.get(BEST, 0)), index + 1)
	HeroProgress.count("skirmish")
	QuestLog.notify("skirmish", "any")
	for i in index + 1:
		QuestLog.notify("skirmish", grades()[i]["id"])
		if grades()[i]["id"] == "dead_hour":
			HeroProgress.count("skirmish_dead_hour")
	return is_first
