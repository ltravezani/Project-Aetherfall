class_name Health
extends Node
## Vida, defesa e escudo de quem pode ser ferido.

const MAX_FIRE_RESIST := 0.75

signal changed(current: float, maximum: float)
signal damaged(amount: int, critical: bool, source: Node3D)
signal died(source: Node3D)

var maximum := 100.0
var current := 100.0
var defense := 0.0
## Parte do dano de fogo que não passa, de 0 a MAX_FIRE_RESIST.
var fire_resist := 0.0
## Multiplica o dano recebido, como o de um chefe de joelhos.
var vulnerability := 1.0
## Absorve dano antes da vida.
var shield := 0.0


func setup(max_value: float, defense_value: float) -> void:
	maximum = max_value
	current = max_value
	defense = defense_value
	changed.emit(current, maximum)


func is_dead() -> bool:
	return current <= 0.0


## Devolve o dano final, já reduzido pela defesa.
func take_damage(raw: float, critical := false, source: Node3D = null, is_fire := false) -> int:
	if is_dead():
		return 0
	var amount := CombatMath.reduce(raw * vulnerability * (1.0 - clampf(fire_resist, 0.0, MAX_FIRE_RESIST) if is_fire else 1.0), defense)
	var absorbed := minf(shield, amount)
	shield -= absorbed
	current = maxf(0.0, current - (amount - absorbed))
	changed.emit(current, maximum)
	damaged.emit(amount, critical, source)
	if is_dead():
		died.emit(source)
	return amount


func heal(amount: float) -> void:
	if is_dead():
		return
	current = minf(maximum, current + amount)
	changed.emit(current, maximum)


func revive() -> void:
	shield = 0.0
	current = maximum
	changed.emit(current, maximum)
