class_name BossMonster
extends Monster
## O que todo chefe faz: acorda quando o herói entra na arena, muda de fase com a vida, chama ajudantes, avisa os
## golpes no chão e recomeça do zero se o herói cair ou fugir. Os golpes especiais ficam em cada chefe.
## Os limites de vida das fases vêm de combat_and_monsters.json.

signal engaged
## O jogador caiu ou fugiu: a luta recomeça do zero.
signal disengaged
signal phase_changed(phase: int)

static var _beams: Dictionary[Color, ShaderMaterial] = {}

var phase := 0
var is_engaged := false
var arena_radius := 33.0
## Cor dos golpes e se o dano deles é de fogo.
var tone := Color(1.0, 0.45, 0.12, 0.95)
var is_fire := true
## Cor dos efeitos do Effekseer (EffectFx) e qual deles sai nas explosões do chão.
var element := "fogo"
var blast_effect := "coluna"

var _special_left := 3.0
var _busy_left := 0.0
var _helpers: Array[Monster] = []
## Efeitos marcados para daqui a pouco: [tempo restante, função].
var _pending: Array[Array] = []


func _ready() -> void:
	super()
	_name_label.visibility_range_end = 45.0
	_bar.visibility_range_end = 0.1
	# Cada chefe escolhe a cor depois deste ponto.
	(func() -> void: EffectFx.prepare(["golpe", "pilar", blast_effect], element)).call_deferred()


## Um chefe não fica atordoado.
func stun(_seconds: float) -> void:
	pass


func pull_to(_point: Vector3, _seconds: float) -> void:
	pass


## Durante a luta o nome já está no topo da tela.
func set_aimed(aimed: bool) -> void:
	super(aimed and not is_engaged)


func _physics_process(delta: float) -> void:
	if state == State.DEAD or _player == null:
		return
	var from_center := _flat(_player.global_position - _home)
	if not is_engaged:
		_move(Vector3.ZERO, delta)
		if from_center < _behavior["aggro"] and _player.input_enabled and not _player.health.is_dead():
			_engage()
		return
	if _player.health.is_dead() or from_center > arena_radius + 5.0:
		_reset()
		return
	_run_pending(delta)
	_update_phase()
	_update_hazards(from_center, delta)
	_busy_left -= delta
	_special_left -= delta
	_state_left -= delta
	var wanted := Vector3.ZERO
	var to_player := (_player.global_position - global_position) * Vector3(1, 0, 1)
	if state == State.WIND_UP:
		_turn_to(to_player, delta)
		if _state_left <= 0.0:
			_swing(to_player)
	elif _busy_left <= 0.0:
		if _special_left <= 0.0:
			_use_special()
		elif to_player.length() <= _reach():
			_enter(State.WIND_UP, _behavior["wind_up"])
			_visual.wind_up(_behavior["wind_up"])
			_telegraph = Vfx.telegraph(self, global_position, _reach() + HIT_MARGIN, _behavior["wind_up"])
		else:
			state = State.CHASE
			wanted = _towards(_player.global_position, _behavior["chase_speed"] * (1.0 + 0.12 * phase))
	_move(wanted, delta)


## Meio da arena, na altura do chão.
func _center() -> Vector3:
	return Vector3(_home.x, global_position.y, _home.z)


# --- O que cada chefe define -----------------------------------------------------------------


## Golpe especial do momento. Marca em _special_left o tempo até o próximo e em _busy_left quanto ele fica parado.
func _use_special() -> void:
	pass


## Perigos que continuam enquanto o chefe anda.
func _update_hazards(_from_center: float, _delta: float) -> void:
	pass


func _clear_hazards() -> void:
	_pending.clear()
	_cancel_telegraph()


# --- Golpes comuns ---------------------------------------------------------------------------


func _swing(to_player: Vector3) -> void:
	_telegraph = null
	_visual.strike()
	Vfx.slash(self, global_position + Vector3.UP * 1.3, rotation.y, _reach() + HIT_MARGIN, TAU, tone, 0.35)
	if to_player.length() <= _reach() + HIT_MARGIN:
		if _hurt(1.0, false):
			EffectFx.play(self, _player.global_position + Vector3.UP, "golpe", element, 2.0, 1.3)
	_enter(State.RECOVER)
	_busy_left = _behavior["recover"]


## Explosão avisada no chão. "power" multiplica o ataque do chefe.
func _blast(point: Vector3, radius: float, delay: float, power: float) -> void:
	point.y = global_position.y
	Vfx.telegraph(self, point, radius, delay)
	# A tromba d'água sobe junto com o aviso e estoura na hora do golpe.
	var early := EffectFx.lead(blast_effect)
	var shown := [false]
	var show_effect := func() -> void: shown[0] = EffectFx.play(self, point, blast_effect, element, radius)
	if early > 0.0:
		_after(maxf(delay - early, 0.0), show_effect)
	_after(delay, func() -> void:
		Vfx.shockwave(self, point, radius, tone, 0.4)
		if early <= 0.0:
			show_effect.call()
		if not shown[0] and not EffectFx.play(self, point + Vector3.UP * 0.3, "golpe", element, radius, 1.2):
			_plain_blast(point, radius)
		Sfx.play("impact", self, -12.0)
		if _flat(_player.global_position - point) < radius:
			_hurt(power))


## Explosão de quando o efeito do Effekseer não pode sair.
func _plain_blast(point: Vector3, radius: float) -> void:
	if is_fire:
		SkillFx.flip(self, point + Vector3.UP * radius * 0.45, "explosion", Color.WHITE, radius * 2.0)
	else:
		SkillFx.flip(self, point + Vector3.UP * 0.6, "hit_big", tone, radius * 2.2, false, 0.8)


## Feixe no chão que sai da origem para a frente (-Z).
static func beam(width: float, length: float, low: Color, high: Color) -> MeshInstance3D:
	if not _beams.has(low):
		var material := ShaderMaterial.new()
		material.shader = preload("res://assets/shaders/fire_beam.gdshader")
		material.set_shader_parameter("low", low)
		material.set_shader_parameter("high", high)
		_beams[low] = material
	var plane := PlaneMesh.new()
	plane.size = Vector2(width, length)
	plane.center_offset = Vector3(0, 0, -length / 2.0)
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = _beams[low]
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Verdadeiro se o jogador foi mesmo atingido (o dash evita).
func _hurt(power: float, with_fire := is_fire) -> bool:
	if not _player.can_be_hit():
		return false
	_player.health.take_damage(data["atk"] * power * randf_range(0.9, 1.1), false, self, with_fire)
	return true


## Traz um ajudante, se ainda não houver "most" deles vivos. No nível de origem do chefe, ele vem no da espécie.
func _call_helper(id: String, at: Vector3, most: int) -> Monster:
	_helpers = _helpers.filter(func(helper: Variant) -> bool: return is_instance_valid(helper) and helper.is_alive())
	if _helpers.size() >= most:
		return null
	var is_usual: bool = data["level"] == GameDatabase.get_monster_by_id(monster_id)["level"]
	var helper := MonsterSpawner.create(id, _home, arena_radius, 0 if is_usual else int(data["level"]))
	Echoes.prepare(helper)
	helper.position = at + Vector3.UP * 0.1
	get_parent().add_child(helper)
	_helpers.append(helper)
	Vfx.shockwave(self, helper.position, 1.8, tone, 0.5)
	return helper


# --- Andamento da luta -----------------------------------------------------------------------


func _engage() -> void:
	is_engaged = true
	_name_label.hide()
	phase = 0
	_special_left = 2.0
	_busy_left = 1.0
	_visual.set_phase(0)
	_visual.cast(1.0)
	Sfx.play("roar", self, 0.0)
	_player.camera_rig.shake(0.3)
	engaged.emit()


func _reset() -> void:
	is_engaged = false
	_clear_hazards()
	for helper: Variant in _helpers:
		if is_instance_valid(helper):
			helper.queue_free()
	_helpers.clear()
	_enter(State.IDLE)
	health.revive()
	global_position = _home
	reset_physics_interpolation()
	disengaged.emit()


func _update_phase() -> void:
	var ratio := health.current / health.maximum * 100.0
	var reached := 0
	for i in (data["phases"] as Array).size():
		if ratio <= float(data["phases"][i]["hp_threshold"]):
			reached = i
	if reached > phase:
		_start_phase(reached)


func _start_phase(next: int) -> void:
	phase = next
	_cancel_telegraph()
	_enter(State.RECOVER)
	_busy_left = 1.3
	_special_left = 1.4
	_visual.set_phase(phase)
	_visual.cast(1.2)
	Sfx.play("roar", self, 0.0)
	Vfx.shockwave(self, global_position, 9.0, tone, 0.8)
	SkillFx.flip(self, global_position, "ring_fire" if is_fire else "ring_spark", Color(tone, 0.7), 11.0, true)
	EffectFx.play(self, global_position, "pilar", element, 5.0, 1.6)
	_player.camera_rig.shake(0.45)
	phase_changed.emit(phase)


func _on_died(source: Node3D) -> void:
	_clear_hazards()
	for helper: Variant in _helpers:
		if is_instance_valid(helper) and helper.is_alive():
			helper.health.take_damage(9999999.0)
	Sfx.play("roar", self, 0.0)
	Vfx.shockwave(self, global_position, 14.0, tone, 1.2)
	EffectFx.play(self, global_position + Vector3.UP * 1.4, "golpe", element, 6.5, 0.7)
	if is_fire:
		SkillFx.flip(self, global_position + Vector3.UP * 1.8, "explosion", Color.WHITE, 9.0, false, 0.7)
	else:
		SkillFx.flip(self, global_position, "vortex", Color(tone, 0.45), 13.0, true, 0.7)
	super(source)


func _after(seconds: float, action: Callable) -> void:
	_pending.append([seconds, action])


func _run_pending(delta: float) -> void:
	var due: Array[Callable] = []
	for entry in _pending:
		entry[0] -= delta
		if entry[0] <= 0.0:
			due.append(entry[1])
	_pending = _pending.filter(func(entry: Array) -> bool: return entry[0] > 0.0)
	for action in due:
		action.call()
