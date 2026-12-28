class_name BossCall
extends Node3D
## Objeto que chama um chefe: atende com a missão em andamento e, depois dela, para a revanche. Quem estende diz os
## textos, a música e o desenho do objeto. Se o herói foge ou cai, o chefe vai embora e o objeto volta a atender.

signal answered(boss: BossMonster)

const REST := 240.0
const RISE_TIME := 2.4

var trigger: CryptObject
var boss: BossMonster

## Nome do objeto, o que o herói faz com ele e a chave do descanso em PlayerSession.event_rest.
var title := ""
var verb := ""
var rest_id := ""
var theme := ""
var tone := Color.WHITE
var call_banner := ""
## Um aviso para cada fase; o da primeira aparece quando a luta começa.
var phase_banners: PackedStringArray = []
var win_banner := ""
## Quem se afasta mais do que isto antes de a luta começar desiste.
var reach := 40.0
## Onde o chefe surge e o centro da luta, a partir do objeto.
var rise_at := Vector3.ZERO
var arena := Vector3.ZERO

var _map: GameMap
var _summon := {}
var _rising := false
var _until_check := 0.0
var _label := Label3D.new()


func setup(map: GameMap, summon: Dictionary) -> void:
	_map = map
	_summon = summon


func _ready() -> void:
	trigger = CryptObject.create("%s_trigger" % rest_id, verb, Vector3.ZERO, Vector3(1.0, 2.0, 1.0))
	add_child(trigger)
	trigger.used.connect(call_boss)
	_build()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = UiStyle.font_size(44)
	_label.outline_size = 14
	_label.pixel_size = 0.0075
	_label.position.y = 3.3
	_label.visibility_range_end = 34.0
	add_child(_label)
	_update()


func _process(delta: float) -> void:
	_until_check -= delta
	if _until_check > 0.0:
		return
	_until_check = 0.5
	_update()
	if boss != null and not boss.is_engaged and _distance() > reach:
		_end(false)


## Atende enquanto a missão está em andamento e, depois, para a revanche.
func can_call() -> bool:
	var quest := GameDatabase.get_quest_by_id(_summon["quest"])
	return not _rising and boss == null and rest_left() <= 0.0 and QuestLog.state(quest) in [QuestLog.State.ACTIVE, QuestLog.State.READY, QuestLog.State.DONE]


func rest_left() -> float:
	return maxf(0.0, (PlayerSession.event_rest.get(rest_id, 0) - Time.get_ticks_msec()) / 1000.0)


func call_boss() -> void:
	if not can_call():
		return
	_rising = true
	_update()
	_set_arena(true)
	Sfx.play("roar", self, -2.0)
	Sfx.play("bell", self, 2.0, 0.0)
	_map.hud.show_banner(call_banner)
	_map.player.camera_rig.shake(0.35)
	Vfx.telegraph(self, _spot(rise_at), 4.5, RISE_TIME)
	await get_tree().create_timer(RISE_TIME, false).timeout
	if not is_inside_tree():
		return
	_rising = false
	if _map.player.health.is_dead() or _distance() > reach:
		_end(false)
		return
	boss = MonsterSpawner.create(_summon["monster_id"], _spot(arena), 28.0, _boss_level()) as BossMonster
	boss.position = _spot(rise_at) + Vector3.UP * 0.1
	boss.engaged.connect(_on_engaged)
	boss.disengaged.connect(_end.bind(false))
	boss.phase_changed.connect(func(phase: int) -> void: _map.hud.show_banner(phase_banners[phase]))
	boss.died.connect(_on_boss_died)
	_map.add_child(boss)
	_update()
	SkillFx.burst(self, boss.position + Vector3.UP, "shard", tone, 24, 1.8)
	Vfx.shockwave(self, boss.position, 8.0, tone, 0.7)
	Sfx.play("break", boss, 0.0)
	answered.emit(boss)


## Zero mantém o nível da espécie.
func _boss_level() -> int:
	return 0


func _on_engaged() -> void:
	GameAudio.play_music(theme)
	_map.hud.track_boss(boss)
	_map.hud.show_banner(phase_banners[0])


func _on_boss_died(monster: Monster) -> void:
	_map._on_monster_died(monster)
	PlayerSession.event_rest[rest_id] = Time.get_ticks_msec() + int(REST * 1000.0)
	_map.hud.show_banner(win_banner)
	_end(true)


func _end(has_won: bool) -> void:
	if boss != null and not has_won:
		boss.queue_free()
	boss = null
	_map.hud.hide_boss()
	GameAudio.play_music(_map.music)
	_update()
	get_tree().create_timer(10.0 if has_won else 2.0, false).timeout.connect(_free_arena)


func _free_arena() -> void:
	if boss == null and not _rising:
		_set_arena(false)


## Prepara o lugar da luta, ou o devolve ao que era.
func _set_arena(_is_busy: bool) -> void:
	pass


func _update() -> void:
	var quest := GameDatabase.get_quest_by_id(_summon["quest"])
	visible = boss == null and QuestLog.state(quest) != QuestLog.State.LOCKED
	trigger.collision_layer = 16 if visible else 0
	trigger.set_usable(can_call())
	_label.text = title
	_label.modulate = UiStyle.GOLD if can_call() else UiStyle.DIM
	if rest_left() > 0.0:
		_label.text += "\nVolta a soar em %d min" % ceili(rest_left() / 60.0)


func _spot(offset: Vector3) -> Vector3:
	return _map.ground_point([position.x + offset.x, 0.0, position.z + offset.z])


func _distance() -> float:
	return Vector2(_map.player.global_position.x - position.x, _map.player.global_position.z - position.z).length()


func _build() -> void:
	pass
