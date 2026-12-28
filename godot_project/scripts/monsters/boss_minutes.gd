class_name MinutesBoss
extends BossMonster
## Verdana, o Ponteiro dos Minutos. Uma lâmina de luz varre a arena sempre no mesmo sentido; depois sementes de vidro
## estouram em cruz sob o herói; no fim são duas lâminas opostas, mais rápidas.

const SAP := Color(0.36, 0.95, 0.84, 0.95)
const BLADE := 25.0
const BLADE_WARNING := 1.8
const SEED_DELAY := 1.35
const CROSS_LENGTH := 7.5
const CROSS_WIDTH := 1.7
const MARKS := "verdana_marks"

var _blades: HazardHands
var _turn := 0


func _ready() -> void:
	super()
	arena_radius = 27.0
	tone = SAP
	element = "seiva"
	blast_effect = "coluna"
	is_fire = false
	_blades = HazardHands.create(self, _center())
	for i in 2:
		_blades.add_hand(BLADE, 0.62, Color("#1c8f86"), Color("#dcfff6"))


func _use_special() -> void:
	_visual.cast(1.0)
	_busy_left = 1.0
	_turn += 1
	if not _blades.is_running() and (phase == 0 or _turn % 2 == 1):
		_blades.set_pace(0.85 if phase == 2 else 0.62)
		_blades.start(BLADE_WARNING, 9.0, _player.global_position, 2 if phase == 2 else 1)
		Sfx.play("tick", self, 2.0, 0.0)
		_special_left = 3.4
	elif phase == 0:
		_blast(_player.global_position, 3.4, 1.0, 0.8)
		_special_left = 4.2
	else:
		_sow(3 + phase)
		_special_left = 5.6


func _update_hazards(_from_center: float, delta: float) -> void:
	if _blades.update(delta, _player.global_position):
		_hurt(0.95)


## Uma semente brota sob o herói de cada vez; ora a cruz sai reta, ora em xis.
func _sow(times: int) -> void:
	for i in times:
		_after(0.2 + i * 0.55, func() -> void: _seed(_player.global_position, PI / 4.0 * (i % 2)))


func _seed(at: Vector3, yaw: float) -> void:
	at.y = global_position.y
	for k in 2:
		var arm := beam(CROSS_WIDTH, CROSS_LENGTH * 2.0, Color("#1c8f86"), Color("#dcfff6"))
		arm.top_level = true
		arm.add_to_group(MARKS)
		add_child(arm)
		var turn := Basis(Vector3.UP, yaw + PI / 2.0 * k)
		arm.global_transform = Transform3D(turn, at + Vector3.UP * (0.1 + 0.01 * k) + turn * Vector3(0, 0, CROSS_LENGTH))
		arm.create_tween().tween_method(func(value: float) -> void: arm.set_instance_shader_parameter("power", value), 0.08, 0.6, SEED_DELAY)
		_after(SEED_DELAY + 0.12, arm.queue_free)
	SkillFx.burst(self, at, "leaf", Color("#9dffe6"), 6)
	_after(SEED_DELAY, func() -> void:
		Vfx.shockwave(self, at, 2.2, tone, 0.35)
		SkillFx.burst(self, at + Vector3.UP * 0.4, "shard", Color("#c8fff2"), 12, 1.6)
		Sfx.play("break", self, -10.0, 0.15)
		var local := Basis(Vector3.UP, -yaw) * ((_player.global_position - at) * Vector3(1, 0, 1))
		var side := absf(local.x)
		var ahead := absf(local.z)
		if minf(side, ahead) < CROSS_WIDTH / 2.0 and maxf(side, ahead) < CROSS_LENGTH:
			_hurt(0.9))


func _start_phase(next: int) -> void:
	_blades.clear()
	_turn = 0
	super(next)


func _clear_hazards() -> void:
	super()
	_blades.clear()
	_turn = 0
	get_tree().call_group(MARKS, "queue_free")
