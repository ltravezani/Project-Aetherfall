class_name HourBell
extends Monster
## Sino que Meridiano deixa do lado aberto do anel. Não ataca nem anda: só espera alguém quebrá-lo.

## Parte da vida do chefe.
const TOUGHNESS := 0.035


static func create(boss: Monster, at: Vector3) -> HourBell:
	var bell: Monster = MonsterSpawner.MONSTER_SCENE.instantiate()
	bell.set_script(HourBell)
	bell.monster_id = "hour_bell"
	bell.data = {"name": "Sino do Lado Aberto", "level": boss.data["level"], "hp": boss.data["hp"] * TOUGHNESS, "atk": 0.0, "xp": 0, "tier": "normal"}
	bell._behavior = {"visual": "res://scenes/monsters/hour_bell_visual.tscn", "height": 3.0, "range": 0.0}
	bell._home = at
	bell.body_radius = 0.9
	bell.position = at + Vector3.UP * 0.1
	boss.get_parent().add_child(bell)
	return bell


func _ready() -> void:
	super()
	rotation.y = 0.0


func _physics_process(_delta: float) -> void:
	pass


func stun(_seconds: float) -> void:
	pass


func pull_to(_point: Vector3, _seconds: float) -> void:
	pass
