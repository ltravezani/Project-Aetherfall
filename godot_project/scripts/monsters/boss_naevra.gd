class_name NaevraBoss
extends BossMonster
## Naevra, a Rainha sem Aurora. Leques de noite com vãos claros; raízes que prendem o herói, que se solta com golpes; e
## a sala apagada, em que só é seguro perto da luz: com os quatro lampiões acesos, ela cai de joelhos.

signal darkened(value: bool)

const NIGHT := Color(0.69, 0.55, 1.0, 0.95)
const LOW := Color("#3c1f9c")
const HIGH := Color("#eadcff")
const BEAM_LENGTH := 30.0
const BEAM_WIDTH := 2.4
const BEAM_DELAY := 1.05
const ROOT_DELAY := 1.0
const ROOT_REACH := 2.3
const DARK_TIME := 26.0
const DARK_REST := 15.0
const COLD_INTERVAL := 0.9
const COLD_POWER := 0.22
## Segundos de joelhos, e quanto dano a mais ela recebe nesse tempo.
const KNEEL_TIME := 7.0
const KNEEL_DAMAGE := 1.5
const MARKS := "naevra_marks"

## Escuro e lampiões da sala. Quem põe é o mapa.
var dark: DarkFloor
var lamps: Array[GlowLamp] = []
var is_dark := false
var is_kneeling := false

var _turn := 0
var _until_summon := 0.0
var _until_dark := 0.0
var _dark_left := 0.0
var _until_cold := 0.0


func _ready() -> void:
	super()
	arena_radius = 28.0
	tone = NIGHT
	element = "noite"
	blast_effect = "raio"
	is_fire = false


func _use_special() -> void:
	_turn += 1
	if phase == 2 and not is_dark and _until_dark <= 0.0 and dark != null:
		_darken()
	elif phase > 0 and _turn % 2 == 0:
		_visual.cast(0.9)
		for i in (2 if phase == 1 else 3):
			_after(i * 0.9, _reach_with_roots)
		_busy_left = 1.0
		_special_left = 4.6
	elif phase < 2 and _until_summon <= 0.0 and _turn % 3 == 0:
		_until_summon = 32.0
		_visual.cast(1.0)
		for side: float in [-1.0, 1.0]:
			_call_helper("mirror_maiden", _center() + Vector3(side * 13.0, 0, 3.0), 2)
		_busy_left = 1.0
		_special_left = 2.6
	else:
		_night_fan()


## Feixes em roda: na segunda leva eles nascem nos vãos da primeira.
func _night_fan() -> void:
	_visual.cast(1.0)
	var from := global_position
	var to_player := _player.global_position - from
	var middle := atan2(-to_player.x, -to_player.z)
	var count := 6 + phase
	for wave in (1 + phase):
		_after(wave * 1.15, func() -> void:
			for i in count:
				_beam(from, middle + TAU * (i + 0.5 * (wave % 2)) / count))
	_busy_left = 1.0
	_special_left = 3.9 + phase * 1.1


func _beam(from: Vector3, yaw: float) -> void:
	var lane := beam(BEAM_WIDTH, BEAM_LENGTH, LOW, HIGH)
	lane.top_level = true
	lane.add_to_group(MARKS)
	add_child(lane)
	lane.global_transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(from.x, _center().y + 0.13, from.z))
	lane.create_tween().tween_method(func(value: float) -> void: lane.set_instance_shader_parameter("power", value), 0.08, 0.5, BEAM_DELAY)
	var place := lane.global_transform
	_after(BEAM_DELAY, func() -> void:
		lane.set_instance_shader_parameter("power", 1.0)
		Sfx.play("swing", self, -14.0, 0.2)
		var local := place.affine_inverse() * _player.global_position
		if absf(local.x) < BEAM_WIDTH / 2.0 and local.z < 0.5 and local.z > -BEAM_LENGTH:
			_hurt(0.95))
	_after(BEAM_DELAY + 0.16, lane.queue_free)


# --- Raízes da Coroa -------------------------------------------------------------------------


func _reach_with_roots() -> void:
	var at := _player.global_position
	at.y = _center().y
	Vfx.telegraph(self, at, ROOT_REACH, ROOT_DELAY)
	SkillFx.mark(self, at, "root", ROOT_REACH, Color("#9a6cff"), 2.4, ROOT_DELAY)
	_after(ROOT_DELAY, func() -> void:
		Vfx.shockwave(self, at, ROOT_REACH, tone, 0.35)
		if _flat(_player.global_position - at) < ROOT_REACH and _hurt(0.45):
			RootGrab.seize(_player))


# --- Sala Apagada ----------------------------------------------------------------------------


func _darken() -> void:
	is_dark = true
	_dark_left = DARK_TIME
	_until_cold = 2.4
	_visual.cast(1.2)
	Sfx.play("thunder", self, 0.0)
	# Um lampião fica aceso, o mais perto do herói, para dar tempo de entender.
	var nearest := lamps[0]
	for lamp in lamps:
		if _flat(lamp.global_position - _player.global_position) < _flat(nearest.global_position - _player.global_position):
			nearest = lamp
	for lamp in lamps:
		lamp.set_lit(lamp == nearest)
		lamp.by_touch = true
	dark.power = 0.0
	dark.show()
	darkened.emit(true)
	_busy_left = 1.4
	_special_left = 2.6


func lamps_left() -> int:
	return lamps.filter(func(lamp: GlowLamp) -> bool: return not lamp.is_lit).size()


func _lighten() -> void:
	if not is_dark:
		return
	is_dark = false
	_until_dark = DARK_REST
	for lamp in lamps:
		lamp.by_touch = false
		lamp.set_lit(true)
	dark.hide()
	darkened.emit(false)


## Com a sala toda acesa, ela cai de joelhos e recebe mais dano.
func _fall() -> void:
	_lighten()
	is_kneeling = true
	health.vulnerability = KNEEL_DAMAGE
	_pending.clear()
	get_tree().call_group(MARKS, "queue_free")
	_cancel_telegraph()
	_enter(State.RECOVER)
	_busy_left = KNEEL_TIME
	_special_left = KNEEL_TIME + 0.6
	_visual.character.play("Fixing_Kneeling")
	_visual._busy = true
	Sfx.play("bell", self, 0.0)
	SkillFx.burst(self, global_position + Vector3.UP * 2.0, "star", ElfKit.DAWN, 30, 2.4)
	Vfx.shockwave(self, global_position, 16.0, Color(ElfKit.DAWN, 0.9), 1.0)
	Vfx.floating_text(self, global_position + Vector3.UP * 4.6, "A luz a alcançou!", ElfKit.DAWN, 1.6)
	_after(KNEEL_TIME, _stand)


func _stand() -> void:
	is_kneeling = false
	health.vulnerability = 1.0
	_visual._busy = false


func _update_hazards(_from_center: float, delta: float) -> void:
	_until_summon -= delta
	_until_dark -= delta
	if not is_dark:
		return
	dark.power = minf(1.0, dark.power + delta * 0.9)
	_dark_left -= delta
	_until_cold -= delta
	if lamps_left() == 0:
		_fall()
	elif _dark_left <= 0.0:
		_lighten()
	elif _until_cold <= 0.0 and not dark.is_safe(_player.global_position):
		_until_cold = COLD_INTERVAL
		_hurt(COLD_POWER)


# --- Andamento -------------------------------------------------------------------------------


func _engage() -> void:
	_until_summon = 0.0
	_until_dark = 0.0
	super()


func _start_phase(next: int) -> void:
	_pending.clear()
	get_tree().call_group(MARKS, "queue_free")
	_turn = 0
	super(next)


func _clear_hazards() -> void:
	super()
	_stand()
	if dark != null:
		_lighten()
	if _player != null and _player.held_by != null:
		_player.held_by.release()
	get_tree().call_group(MARKS, "queue_free")
	_turn = 0
