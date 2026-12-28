class_name MeridianBoss
extends BossMonster
## Meridiano, o Relógio sem Dono. Fica no centro da cratera: três ponteiros de luz giram, cada um no seu passo; depois o
## chão congela em fatias, com três livres; no fim um anel fecha sobre a arena, e quebrar o sino do lado aberto o interrompe.

const NOON := Color(1.0, 0.82, 0.48, 0.95)
const REACH := 30.0
const HANDS_WARNING := 2.0
const HANDS_TIME := 11.0
const DIAL_WARNING := 2.6
const RING_WARNING := 2.2
const RING_SPEED := 3.6
const RING_START := 29.0
const BELL_AT := 15.0
const VOLLEY := 10

var _hands: HazardHands
var _dial: HazardDial
var _rings: HazardRings
var _bell: HourBell
var _turn := 0


func _ready() -> void:
	super()
	arena_radius = 32.0
	tone = NOON
	element = "ouro"
	blast_effect = "raio"
	is_fire = false
	_dial = HazardDial.create(self, _center(), REACH, Color("#7a4bd8"), Color("#ffe6b0"))
	_hands = HazardHands.create(self, _center())
	for hand: Array in [[18.0, 0.95], [24.0, 0.6], [30.0, 0.34]]:
		_hands.add_hand(hand[0], hand[1], Color("#c07a1e"), Color("#fff0c8"))
	_rings = HazardRings.create(self, RING_START, Color("#8a4bff"), Color("#fff0c8"))
	_rings.half_gap = 0.5


## Preso ao centro, ele se defende de longe com o que o golpe não alcança.
func _use_special() -> void:
	_turn += 1
	_visual.cast(1.0)
	_busy_left = 1.0
	var is_hands_turn := phase == 0 and _turn % 3 == 1 or phase == 1 and _turn % 4 == 1
	if is_hands_turn and not _hands.is_running():
		_hands.start(HANDS_WARNING, HANDS_TIME, _player.global_position)
		Sfx.play("bell", self, 2.0, 0.0)
		_special_left = 5.0
	elif phase == 1 and _turn % 2 == 0:
		_stop_time()
		_special_left = DIAL_WARNING + 1.6
	elif phase == 2 and _turn % 3 == 1 and not _rings.is_running():
		_close_ring()
		_special_left = 5.0
	elif phase == 2 and _turn % 3 == 0:
		_stop_time()
		_special_left = DIAL_WARNING + 1.6
	else:
		_volley()
		_special_left = 3.4


func _update_hazards(_from_center: float, delta: float) -> void:
	var point := _player.global_position
	if _hands.update(delta, point):
		_hurt(0.85)
	if _dial.update(delta, point):
		_hurt(1.2)
		_player.camera_rig.shake(0.35)
	if _rings.update(delta, point):
		_hurt(1.5)


func _stop_time() -> void:
	_dial.blast_all_but(HazardDial.pick_free(_dial.slice_of(_player.global_position)), DIAL_WARNING)
	Sfx.play("crystal", self, 0.0)
	_after(DIAL_WARNING, func() -> void: Sfx.play("break", self, 0.0))


## Duas voltas de faíscas; a segunda sai pelos vãos da primeira.
func _volley() -> void:
	for wave in 2:
		_after(0.5 + 0.55 * wave, func() -> void:
			Sfx.play("swing", self, -4.0, 0.1)
			for i in VOLLEY:
				var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + 0.5 * wave) / VOLLEY)
				FireBolt.launch(self, _player, data["atk"] * 0.6, "noon", way))


## O anel vem da beira para o centro. Do lado aberto, um sino: quebrado, o anel se desfaz.
func _close_ring() -> void:
	var offset := _player.global_position - _center()
	var gap := atan2(offset.x, offset.z) + (1.3 if randf() < 0.5 else -1.3)
	_rings.start(_center(), gap, RING_WARNING, RING_WARNING, RING_SPEED, true)
	Sfx.play("thunder", self, -2.0)
	Sfx.play("bell", self, 4.0, 0.0)
	_remove_bell()
	_bell = HourBell.create(self, _center() + Vector3(sin(gap), 0, cos(gap)) * BELL_AT)
	_bell.died.connect(func(_monster: Monster) -> void:
		_rings.clear()
		_special_left = maxf(_special_left, 3.0)
		Vfx.shockwave(self, _center(), 20.0, tone, 0.9))


func bell() -> HourBell:
	return _bell if is_instance_valid(_bell) and _bell.is_alive() else null


func _remove_bell() -> void:
	if is_instance_valid(_bell):
		_bell.queue_free()
	_bell = null


func _start_phase(next: int) -> void:
	_stop()
	super(next)


func _clear_hazards() -> void:
	super()
	_stop()


func _stop() -> void:
	_pending.clear()
	_hands.clear()
	_dial.clear()
	_rings.clear()
	_remove_bell()
	_turn = 0
