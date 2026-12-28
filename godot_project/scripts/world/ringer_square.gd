class_name RingerSquare
extends Node3D
## A Praça das Três Horas: de três em três horas o Sineiro cai no meio dela e fica até ser vencido. A vitória rende o
## que ele deixa cair e um baú com Fragmentos de Hora. A torre ao lado mostra quanto falta para a próxima vinda.

signal arrived(boss: BossMonster)

const CLOCK := Vector2(25.0, -11.5)
const CLOCK_HEIGHT := 5.95

var boss: BossMonster
var chest: CryptObject

var _map: GameMap
var _data := {}
var _until_check := 0.0
var _label := Label3D.new()
var _face: ClockFace


static func create(map: GameMap, data: Dictionary) -> RingerSquare:
	var node := RingerSquare.new()
	node.name = "RingerSquare"
	node._map = map
	node._data = data
	node.position = map.ground_point(data["pos"])
	return node


func _ready() -> void:
	var tower := _map.ground_point([CLOCK.x, 0.0, CLOCK.y])
	var facing := atan2(position.x - tower.x, position.z - tower.z)
	_face = ClockFace.create(1.6, Surface.metal(Steampunk.BRASS), MeshKit.matte(Color("#ffb45e"), 1.8))
	_face.position = tower - position + Vector3(sin(facing) * 3.5, CLOCK_HEIGHT, cos(facing) * 3.5)
	_face.rotation.y = facing
	_face.pace = -0.35
	add_child(_face)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = UiStyle.font_size(60)
	_label.outline_size = 18
	_label.pixel_size = 0.009
	_label.visibility_range_end = 60.0
	_label.position = _face.position + Vector3.UP * 3.4
	add_child(_label)
	_check()


func _process(delta: float) -> void:
	_until_check -= delta
	if _until_check <= 0.0:
		_until_check = 1.0
		_check()


func _check() -> void:
	var is_here := BellClock.is_waiting()
	_label.text = "Sineiro das Três Horas\n%s" % BellClock.text()
	_label.modulate = UiStyle.GOLD if is_here else UiStyle.DIM
	if is_here and boss == null:
		_arrive()


## Ele cai do céu com um estrondo; quem está longe só ouve o sino.
func _arrive() -> void:
	boss = MonsterSpawner.create(_data["monster_id"], position, 26.0, maxi(_map.player.combat.level, int(GameDatabase.get_monster_by_id(_data["monster_id"])["level"]))) as BossMonster
	boss.position = position + Vector3.UP * 0.1
	boss.engaged.connect(_on_engaged)
	boss.disengaged.connect(_calm)
	boss.phase_changed.connect(func(phase: int) -> void: _map.hud.show_banner(["", "Fase 2: ele chama as sombras", "Fase final: o obelisco desaba"][phase]))
	boss.died.connect(_on_boss_died)
	_map.add_child.call_deferred(boss)
	arrived.emit(boss)
	Vfx.shockwave(self, position, 10.0, BellRingerBoss.BRONZE, 0.8)
	Sfx.play_ui("bell", self, -6.0)


func _on_engaged() -> void:
	GameAudio.play_music("ringer")
	_map.hud.track_boss(boss)
	_map.hud.show_banner("O Sineiro das Três Horas")


func _calm() -> void:
	_map.hud.hide_boss()
	GameAudio.play_music(_map.music)


func _on_boss_died(monster: Monster) -> void:
	_map._on_monster_died(monster)
	BellClock.mark_beaten()
	boss = null
	_calm()
	_map.hud.show_banner("O Sineiro caiu\nEle volta em %s" % BellClock.text().trim_prefix("volta em "))
	var rules := BellClock.rules()
	if not rules["mount"] in Inventory.mounts and randf() < float(rules["mount_chance"]):
		Inventory.add_mount(rules["mount"])
		_map.hud.show_notice("Nova montaria: %s" % Mount.data(rules["mount"])["name"], UiStyle.GOLD)
	var at := _map.ground_point([position.x, 0.0, position.z + 4.0])
	chest = _map.add_chest("ringer_chest", at, 0.0, func() -> Array[Dictionary]: return [LootTable.shards(int(rules["shards"]))] as Array[Dictionary], false, true)
	SkillFx.burst(self, at + Vector3.UP * 0.6, "star", Color("#ffd257"), 18, 1.4)
	SaveGame.save.call_deferred()
	_check()
