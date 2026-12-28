class_name ResistanceShooter
extends Node3D
## Atirador da resistência que ajuda nos combates dos faróis: fica no posto e atira no inimigo mais próximo.
## O dano é uma parte do dano do herói, para a ajuda valer o mesmo em qualquer nível.

const RANGE := 15.0
const INTERVAL := 1.3
const POWER := 0.3
const TURN_SPEED := 9.0
const COLOR := Color("#ffb45a")
const GUN := "wpn_lightning_rivet"
const LOOKS: PackedStringArray = ["npc_beacon_iris", "npc_scout_baltazar", "npc_commander_vera"]
const SCENE := "res://scenes/characters/npc_base.tscn"

var _combat: PlayerCombat
var _until_shot := 1.0
var _character: CharacterModel
var _yaw := 0.0
var _look := ""


static func post(map: GameMap, at: Vector3, look: int) -> ResistanceShooter:
	var shooter := ResistanceShooter.new()
	shooter._combat = map.player.combat
	shooter.position = at
	# O corpo vem da cena dos NPCs, sem o que serve para conversar.
	var npc: Node = load(SCENE).instantiate()
	shooter._character = npc.get_node("Character")
	npc.remove_child(shooter._character)
	npc.free()
	shooter._character.owner = null
	shooter._look = LOOKS[look % LOOKS.size()]
	NpcLooks.apply(shooter._look, shooter._character)
	shooter.add_child(shooter._character)
	map.add_child(shooter)
	return shooter


func _ready() -> void:
	NpcLooks.finish(_look, _character)
	VillagerTools.guard_weapon(_character, GUN, WeaponGrip.Style.SWORD)
	_character.play("Sword_Idle")
	_until_shot = randf_range(0.6, 1.6)
	SkillFx.dust_ring(self, global_position, 0.8, 10)


func _physics_process(delta: float) -> void:
	_until_shot -= delta
	rotation.y = lerp_angle(rotation.y, _yaw, 1.0 - exp(-TURN_SPEED * delta))
	if _until_shot > 0.0:
		return
	_until_shot = 0.25
	var target: Monster = null
	var nearest := RANGE
	for monster in _combat.monsters_within(global_position, RANGE):
		var distance := _combat.flat_distance(global_position, monster.global_position)
		if distance < nearest:
			nearest = distance
			target = monster
	if target == null:
		return
	_until_shot = INTERVAL * randf_range(0.9, 1.15)
	var way := target.global_position - global_position
	_yaw = atan2(way.x, way.z)
	_character.play("Pistol_Shoot", 1.3)
	var ahead := way.normalized() * Vector3(1, 0, 1)
	PlayerBolt.launch(_combat, atan2(-way.x, -way.z), "rune", COLOR, POWER, global_position + Vector3.UP * PlayerBolt.HEIGHT + ahead * 0.6, RANGE + 2.0)
	SkillFx.flash(self, global_position + Vector3.UP * 1.2 + ahead * 0.8, COLOR, 0.9, "clarao", 0.1)
	Sfx.play("swing", self, -18.0, 0.3)


## Volta para a cidade.
func leave() -> void:
	set_physics_process(false)
	SkillFx.dust_ring(self, global_position, 0.8, 10)
	var tween := create_tween()
	tween.tween_interval(3.0)
	tween.tween_property(self, "scale", Vector3.ONE * 0.05, 0.3)
	tween.tween_callback(queue_free)
