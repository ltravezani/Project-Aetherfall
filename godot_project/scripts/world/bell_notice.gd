class_name BellNotice
extends Node
## Avisa, em qualquer mapa, que o Sineiro das Três Horas está para chegar ou já chegou. Só para quem já abriu a Porta do Amanhã.

var _map: GameMap
var _until_check := 4.0
## Horários já avisados: a vinda e os minutos antes dela.
static var _told := {}


static func create(map: GameMap) -> BellNotice:
	var node := BellNotice.new()
	node.name = "BellNotice"
	node._map = map
	return node


func _process(delta: float) -> void:
	_until_check -= delta
	if _until_check > 0.0:
		return
	_until_check = 5.0
	if not can_enter():
		return
	var rules := BellClock.rules()
	var warning := int(rules["warn_minutes"]) * 60
	if BellClock.until_next() <= warning and not _told.has(["antes", BellClock.block()]):
		_told[["antes", BellClock.block()]] = true
		_tell("O Sineiro das Três Horas chega em %d min à praça das Ruínas" % ceili(BellClock.until_next() / 60.0))
	elif BellClock.is_waiting() and not _told.has(["agora", BellClock.block()]):
		_told[["agora", BellClock.block()]] = true
		_tell("O Sineiro das Três Horas está na praça das Ruínas do Amanhã")


func _tell(text: String) -> void:
	_map.hud.show_notice(text, UiStyle.GOLD)
	Sfx.play_ui("bell", self, -14.0)


## Verdadeiro se o herói já pode chegar ao mapa em que o Sineiro aparece.
static func can_enter() -> bool:
	return GameDatabase.maps.any(func(map: Dictionary) -> bool: return not map.get("world_bosses", []).is_empty() and map["needs_quest"] in QuestLog.completed)
