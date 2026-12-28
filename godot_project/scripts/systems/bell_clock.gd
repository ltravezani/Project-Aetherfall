class_name BellClock
extends RefCounted
## O relógio do Sineiro das Três Horas. Ele aparece à meia-noite, às 3, às 6 e assim por diante, no horário do
## computador, e fica na praça até cair. Cada horário rende uma vitória; a última fica em HeroProgress.counters.

const COUNTER := "bell_block"

## Segundos somados ao relógio. Só os testes mudam.
static var shift := 0


static func rules() -> Dictionary:
	return GameDatabase.world_boss


## Segundos desde 1970 no horário local.
static func now() -> int:
	return int(Time.get_unix_time_from_system()) + int(Time.get_time_zone_from_system()["bias"]) * 60 + shift


static func _span() -> int:
	return int(rules()["hours"]) * 3600


## Número do horário atual.
static func block() -> int:
	return now() / _span()


static func until_next() -> int:
	return _span() - now() % _span()


## Verdadeiro se ele ainda não caiu neste horário.
static func is_waiting() -> bool:
	return int(HeroProgress.counters.get(COUNTER, 0)) < block()


static func mark_beaten() -> void:
	HeroProgress.counters[COUNTER] = block()


## "na praça agora" ou "volta em 1 h 20 min".
static func text() -> String:
	if is_waiting():
		return "na praça agora"
	var minutes := ceili(until_next() / 60.0)
	return "volta em %d min" % minutes if minutes < 60 else "volta em %d h %02d min" % [minutes / 60, minutes % 60]
