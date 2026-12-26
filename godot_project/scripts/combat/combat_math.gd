class_name CombatMath
extends RefCounted
## Fórmulas de combate em um lugar só, para facilitar o balanceamento.

const CRITICAL_CHANCE := 0.12
const CRITICAL_MULTIPLIER := 1.6
const VARIATION := 0.1


## Vida, ataque e defesa do jogador a partir dos atributos da classe, da arma e do nível.
static func player_stats(base_stats: Dictionary, weapon_power: float, level: int) -> Dictionary:
	# Cada classe bate com o seu melhor atributo.
	var primary := maxf(maxf(base_stats["str"], base_stats["agi"]), base_stats["ene"])
	return {
		"health": 60.0 + base_stats["vit"] * 6.0 + level * 18.0,
		"attack": weapon_power + primary * 0.5 + (level - 1) * 3.0,
		"defense": base_stats["agi"] * 0.5 + base_stats["vit"] * 0.4 + (level - 1) * 1.5,
	}


static func monster_defense(level: int) -> float:
	return level * 1.5


## [dano bruto, foi crítico]
static func roll(attack: float, power_ratio: float, extra_chance := 0.0, extra_damage := 0.0) -> Array:
	var critical := randf() < CRITICAL_CHANCE + extra_chance
	var amount := attack * power_ratio * randf_range(1.0 - VARIATION, 1.0 + VARIATION)
	return [amount * (CRITICAL_MULTIPLIER + extra_damage if critical else 1.0), critical]


static func reduce(raw: float, defense: float) -> int:
	return maxi(1, roundi(raw * 100.0 / (100.0 + defense)))
