class_name HoursBoss
extends BossMonster
## Primor, o Ponteiro das Horas. As doze fatias do mostrador estouram uma a uma; depois o martelo deixa poças de
## metal; no fim chega o meio-dia, e todas estouram juntas, menos três.

const EMBER := Color(1.0, 0.5, 0.18, 0.95)
const REACH := 25.0
const SWEEP_GAP := 0.3
const SWEEP_WARNING := 1.3
const NOON_WARNING := 2.5
const HAMMER_RADIUS := 3.2

var _dial: HazardDial
var _pools: HazardPools
var _turn := 0


func _ready() -> void:
	super()
	arena_radius = 27.0
	tone = EMBER
	element = "fogo"
	blast_effect = "coluna"
	_dial = HazardDial.create(self, _center(), REACH, Color("#ff5a1e"), Color("#ffe2a0"))
	_pools = HazardPools.create(self)


func _use_special() -> void:
	_turn += 1
	_visual.cast(1.0)
	_busy_left = 1.0
	if _turn % 2 == 0:
		_hammer(3 + phase)
		_special_left = 5.6 - 0.5 * phase
	elif phase == 2:
		_noon()
		_special_left = 6.4
	else:
		_strike_hours()
		_special_left = 7.2


func _update_hazards(_from_center: float, delta: float) -> void:
	if _dial.update(delta, _player.global_position):
		_hurt(1.05)
		_player.camera_rig.shake(0.2)
	if _pools.update(delta, _player.global_position):
		_hurt(0.35)


## A volta começa três fatias depois do herói: ele tem um instante para ver para que lado ela anda.
func _strike_hours() -> void:
	var way := 1 if randf() < 0.5 else -1
	_dial.sweep(_dial.slice_of(_player.global_position) + 3 * way, way, SWEEP_GAP, SWEEP_WARNING)
	Sfx.play("bell", self, 0.0, 0.0)


func _noon() -> void:
	_dial.blast_all_but(HazardDial.pick_free(_dial.slice_of(_player.global_position)), NOON_WARNING)
	_busy_left = NOON_WARNING
	Sfx.play("bell", self, 3.0, 0.0)
	_after(NOON_WARNING, func() -> void:
		Sfx.play("impact", self, 0.0)
		_player.camera_rig.shake(0.5))


## Marteladas onde o herói está. Da segunda fase em diante, cada uma deixa uma poça.
func _hammer(times: int) -> void:
	for i in times:
		_after(0.2 + i * 0.62, func() -> void:
			var at := _player.global_position * Vector3(1, 0, 1) + Vector3.UP * global_position.y
			_blast(at, HAMMER_RADIUS, 0.95, 0.9)
			if phase > 0:
				_after(1.0, func() -> void: _pools.add(at)))


func _start_phase(next: int) -> void:
	_dial.clear()
	_pending.clear()
	_turn = 0
	super(next)


func _clear_hazards() -> void:
	super()
	_dial.clear()
	_pools.clear()
	_turn = 0
