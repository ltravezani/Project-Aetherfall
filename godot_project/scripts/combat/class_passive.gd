class_name ClassPassive
extends RefCounted
## Passiva da classe: abre no nível 25 e cresce sozinha a cada 25 níveis, sem pontos.
## Os valores de cada grau vêm de "passives", em combat_and_monsters.json.

signal changed

## A passiva da classe do herói, como está no JSON.
var data := {}
## Skills contadas pelo Eco Etéreo, ou golpes que ainda saem com Sobrepressão.
var charges := 0

var _combat: PlayerCombat
## Olho da Caçada: id do monstro -> [marcas, até quando valem].
var _marks: Dictionary[int, Array] = {}


func _init(combat: PlayerCombat) -> void:
	_combat = combat
	data = of_class(PlayerSession.class_id)


static func of_class(class_id: String) -> Dictionary:
	for passive: Dictionary in GameDatabase.passives:
		if passive["class_id"] == class_id:
			return passive
	return {}


## Zero enquanto a passiva está fechada.
static func grade_at(passive: Dictionary, level: int) -> int:
	return passive["levels"].filter(func(needed: float) -> bool: return level >= int(needed)).size()


## O texto do grau de agora, ou do primeiro, para quem ainda não abriu.
static func note_at(passive: Dictionary, level: int) -> String:
	return passive["notes"][maxi(grade_at(passive, level) - 1, 0)]


## Próximo nível em que ela abre ou cresce; zero se já está no fim.
static func next_level(passive: Dictionary, level: int) -> int:
	var reached := grade_at(passive, level)
	return int(passive["levels"][reached]) if reached < passive["levels"].size() else 0


func is_open() -> bool:
	return grade_at(data, _combat.level) > 0


func value() -> float:
	var reached := grade_at(data, _combat.level)
	return data["values"][reached - 1] if reached > 0 else 0.0


func _is(kind: String) -> bool:
	return data["kind"] == kind and is_open()


## O próximo uso de uma skill de dano sai de graça e mais forte.
func has_echo() -> bool:
	return _is("echo_charge") and charges >= int(data["count"])


## Chamado ao usar uma skill, já paga. Devolve a skill com o que a passiva muda nela.
func on_skill(skill: Dictionary) -> Dictionary:
	if _is("echo_charge"):
		if has_echo() and skill["power_ratio"] > 0.0:
			charges = 0
			changed.emit()
			var player := _combat.player
			Vfx.floating_text(player, player.global_position + Vector3.UP * 2.2, data["name"], SkillFx.PALETTE["gold"][1])
			SkillFx.flash(player, player.global_position + Vector3.UP * 1.2, SkillFx.PALETTE["gold"][0], 2.2, "estrela", 0.3)
			var stronger := skill.duplicate()
			stronger["power_ratio"] *= 1.0 + value()
			return stronger
		charges = mini(charges + 1, int(data["count"]))
		changed.emit()
	elif _is("pressure"):
		charges = int(data["count"])
		changed.emit()
		var player := _combat.player
		SkillFx.burst(player, player.global_position + Vector3.UP * 1.1, "steam", Color(0.9, 0.93, 0.97, 0.4), 6, 0.9, Vector3.UP, 40.0)
	return skill


## Quanto o golpe comum que está saindo fere a mais. Gasta uma carga de Sobrepressão.
func spend_on_basic() -> float:
	if not _is("pressure") or charges <= 0:
		return 1.0
	charges -= 1
	changed.emit()
	return 1.0 + value()


## Dano a mais contra este alvo; soma com os outros bônus de dano.
func bonus_against(monster: Monster) -> float:
	if _is("wounded"):
		return value() * (1.0 - clampf(_combat.health.current / maxf(_combat.health.maximum, 1.0), 0.0, 1.0))
	if _is("marks"):
		return value() * marks_on(monster)
	return 0.0


func marks_on(monster: Monster) -> int:
	var mark: Array = _marks.get(monster.get_instance_id(), [0, 0.0])
	return mark[0] if mark[1] > _combat.clock else 0


func on_hit(monster: Monster) -> void:
	if not _is("marks"):
		return
	_forget_old()
	var before := marks_on(monster)
	var now := mini(before + 1, int(data["count"]))
	_marks[monster.get_instance_id()] = [now, _combat.clock + float(data["seconds"])]
	if now == int(data["count"]) and before < now:
		SkillFx.flash(_combat.player, monster.global_position + Vector3.UP * 1.2, SkillFx.PALETTE["gold"][0], 1.8, "estrela", 0.3)
	changed.emit()


func _forget_old() -> void:
	for id: int in _marks.keys():
		if not is_instance_id_valid(id) or _marks[id][1] <= _combat.clock:
			_marks.erase(id)


## Número pequeno do ícone: cargas, marcas no alvo ou o bônus de agora.
func count_text() -> String:
	if not is_open():
		return ""
	match data["kind"]:
		"echo_charge":
			return "%d/%d" % [charges, int(data["count"])]
		"pressure":
			return str(charges) if charges > 0 else ""
		"marks":
			var most := 0
			for id in _marks:
				var monster := instance_from_id(id) as Monster
				if monster != null and monster.is_alive():
					most = maxi(most, marks_on(monster))
			return str(most) if most > 0 else ""
		"wounded":
			var bonus := roundi(bonus_against(null) * 100.0)
			return "+%d%%" % bonus if bonus > 0 else ""
	return ""
