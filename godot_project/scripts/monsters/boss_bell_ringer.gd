class_name BellRingerBoss
extends BossMonster
## O Sineiro das Três Horas, que cai na praça de três em três horas. Cada badalada solta ondas em anel com uma abertura;
## depois sobem três Sombras da Hora Parada; no fim as ondas se apertam e pedaços do obelisco caem.

const BRONZE := Color(1.0, 0.74, 0.36, 0.95)
const RING_WARNING := 1.5
const RING_SPEED := 8.0
const RUBBLE_REACH := 20.0

var _rings: HazardRings
var _summon_left := 0.0
var _turn := 0


func _ready() -> void:
	super()
	arena_radius = 30.0
	tone = BRONZE
	element = "ouro"
	blast_effect = "raio"
	is_fire = false
	_rings = HazardRings.create(self, 32.0, Color("#c06a1e"), Color("#fff0c8"))


func _use_special() -> void:
	_turn += 1
	_visual.cast(1.0)
	_busy_left = 1.0
	if phase > 0 and _summon_left <= 0.0:
		_summon_left = 30.0
		for i in 3:
			var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 3.0 + 0.5)
			_call_helper("hour_shade", _center() + way * 9.0, 3)
		Sfx.play("bell", self, 2.0, 0.0)
		_special_left = 2.6
	elif phase == 2 and _turn % 2 == 0:
		_drop_rubble(9)
		_special_left = 4.4
	elif _turn % 3 == 0:
		for i in 3:
			_after(0.2 + i * 0.6, func() -> void: _blast(_player.global_position, 3.2, 0.95, 0.85))
		_special_left = 4.4
	else:
		_toll()


func _toll() -> void:
	var count: int = [2, 3, 4][phase]
	var interval: float = [1.9, 1.6, 1.25][phase]
	_rings.start_series(global_position, _player.global_position, count, interval, RING_WARNING, RING_SPEED)
	for i in count:
		_after(RING_WARNING + i * interval, func() -> void:
			Sfx.play("bell", self, 4.0, 0.0)
			_player.camera_rig.shake(0.18))
	_busy_left = RING_WARNING
	_special_left = RING_WARNING + interval * (count - 1) + 3.0


## Pedaços do obelisco: um terço mira o herói, o resto cai em volta.
func _drop_rubble(amount: int) -> void:
	for i in amount:
		_after(0.15 + i * 0.28, func() -> void:
			var offset := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * RUBBLE_REACH
			var at := _player.global_position if i % 3 == 0 else _center() + Vector3(offset.x, 0, offset.y)
			at.y = _center().y
			_blast(at, 2.8, 1.1, 0.9)
			FallingRock.drop(self, at, 1.1))


func _update_hazards(_from_center: float, delta: float) -> void:
	_summon_left -= delta
	if _rings.update(delta, _player.global_position):
		_hurt(0.95)


func _engage() -> void:
	_summon_left = 0.0
	super()


func _start_phase(next: int) -> void:
	_pending.clear()
	_rings.clear()
	_turn = 0
	super(next)


func _clear_hazards() -> void:
	super()
	_rings.clear()
	_turn = 0
