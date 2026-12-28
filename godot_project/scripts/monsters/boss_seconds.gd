class_name SecondsBoss
extends BossMonster
## Instante, o Ponteiro dos Segundos. Some e reaparece atrás do herói; depois cada golpe se repete no mesmo lugar um
## segundo mais tarde; no fim dá três saltos seguidos e solta uma rajada em leque.

const SILVER := Color(0.85, 0.78, 1.0, 0.95)
const JUMP_TIME := 0.38
const JUMP_RADIUS := 4.2
const JUMP_DELAY := 0.85
const ECHO := 1.0
const FAN_LENGTH := 22.0
const FAN_WIDTH := 1.8
const FAN_DELAY := 1.0
const MARKS := "instante_marks"

var _turn := 0


func _ready() -> void:
	super()
	arena_radius = 27.0
	tone = SILVER
	element = "noite"
	blast_effect = "raio"
	is_fire = false


func _use_special() -> void:
	_turn += 1
	if phase == 2 and _turn % 2 == 1:
		for i in 3:
			_after(i * 1.25, _jump)
		_after(3.9, func() -> void: _fan(5))
		_busy_left = 5.0
		_special_left = 8.0
	elif phase > 0 and _turn % 2 == 0:
		_visual.cast(0.9)
		_fan(3 + phase)
		_busy_left = 1.4
		_special_left = 4.2
	else:
		_jump()
		_busy_left = 1.4
		_special_left = 3.8


## Some com um tique e volta atrás do herói, com o golpe avisado no chão.
func _jump() -> void:
	Sfx.play("tick", self, 4.0, 0.0)
	SkillFx.burst(self, global_position + Vector3.UP, "star", tone, 14, 1.2)
	_visual.hide()
	_after(JUMP_TIME, func() -> void:
		var behind := _player.global_position + _player.global_basis.z * 2.4
		# Nunca para fora da arena.
		var offset := (behind - _center()) * Vector3(1, 0, 1)
		global_position = _center() + offset.limit_length(arena_radius - 3.0) + Vector3.UP * 0.1
		reset_physics_interpolation()
		var to_player := _player.global_position - global_position
		rotation.y = atan2(-to_player.x, -to_player.z)
		_visual.show()
		_visual.wind_up(JUMP_DELAY)
		SkillFx.burst(self, global_position + Vector3.UP, "star", tone, 14, 1.2)
		_after(JUMP_DELAY, _visual.strike)
		_repeat(func() -> void: _blast(global_position, JUMP_RADIUS, JUMP_DELAY, 1.0)))


## Linhas que partem dele: a do meio mira o herói, e entre duas há sempre passagem.
func _fan(count: int) -> void:
	var from := global_position
	var to_player := _player.global_position - from
	var middle := atan2(-to_player.x, -to_player.z)
	_repeat(func() -> void:
		for i in count:
			_line(from, middle + (i - (count - 1) / 2.0) * 0.4))


func _line(from: Vector3, yaw: float) -> void:
	var lane := beam(FAN_WIDTH, FAN_LENGTH, Color("#6a55c8"), Color("#f4efff"))
	lane.top_level = true
	lane.add_to_group(MARKS)
	add_child(lane)
	lane.global_transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(from.x, _center().y + 0.11, from.z))
	lane.create_tween().tween_method(func(value: float) -> void: lane.set_instance_shader_parameter("power", value), 0.1, 0.6, FAN_DELAY)
	var place := lane.global_transform
	_after(FAN_DELAY, func() -> void:
		lane.set_instance_shader_parameter("power", 1.0)
		Sfx.play("swing", self, -8.0, 0.2)
		var local := place.affine_inverse() * _player.global_position
		if absf(local.x) < FAN_WIDTH / 2.0 and local.z < 0.5 and local.z > -FAN_LENGTH:
			_hurt(0.85))
	_after(FAN_DELAY + 0.12, lane.queue_free)


## Faz o golpe agora e, da segunda fase em diante, outra vez um segundo depois, no mesmo lugar.
func _repeat(attack: Callable) -> void:
	attack.call()
	if phase > 0:
		var place := global_position
		_after(ECHO, func() -> void:
			var now := global_position
			global_position = place
			attack.call()
			global_position = now)


func _swing(to_player: Vector3) -> void:
	super(to_player)
	if phase > 0:
		_blast(global_position, _reach() + HIT_MARGIN, ECHO, 0.7)


func _start_phase(next: int) -> void:
	_pending.clear()
	get_tree().call_group(MARKS, "queue_free")
	_visual.show()
	_turn = 0
	super(next)


func _clear_hazards() -> void:
	super()
	get_tree().call_group(MARKS, "queue_free")
	_visual.show()
	_turn = 0
