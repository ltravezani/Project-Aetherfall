class_name Player
extends CharacterBody3D
## Movimento do jogador: WASD relativo à câmera, dash com invulnerabilidade curta e montaria.

signal dash_started
## Emitido quando muda o alvo que a tecla E aciona (null se não houver nenhum por perto).
signal interaction_target_changed(target: Node3D)
## Subiu na montaria ou desceu dela.
signal ride_changed(riding: bool)
## Por que não dá para montar agora.
signal ride_denied(reason: String)

## Velocidade em que a animação de corrida foi feita. Evita que os pés deslizem.
const JOG_ANIMATION_SPEED := 5.36
## Metros andados entre um som de passo e o seguinte.
const STEP_LENGTH := 2.1
const GALLOP_STEP := 3.4
## Segundos sem luta antes de poder montar.
const RIDE_CALM := 2.0
## Distância até o obstáculo que acende a silhueta. Montado, o corpo do cavalo não pode contar.
const HIDDEN_GAP := 0.75
const HIDDEN_GAP_RIDING := 2.6
## Contorno que aparece quando algo cobre o herói. Uma só cópia para todos.
const HIDDEN_LOOK: ShaderMaterial = preload("res://assets/shaders/hidden_hero.tres")

@export var move_speed := 7.0
@export var acceleration := 45.0
@export var turn_speed := 14.0
@export_group("Dash")
@export var dash_speed := 12.0
@export var dash_duration := 0.4
@export var dash_cooldown := 0.9

## Verdadeiro durante o dash. Os monstros não acertam o jogador nesse período.
var is_invulnerable := false
var dash_cooldown_left := 0.0
## Desligado durante diálogos e menus.
var input_enabled := true
## Escrevendo no chat: o teclado não move o herói.
var is_typing := false
var interaction_target: Node3D
## Direção do movimento automático; o teclado tem prioridade.
var auto_direction := Vector3.ZERO
## Montaria em uso, ou nula. Golpes, skills, a esquiva, conversas e qualquer dano põem o herói no chão.
var mount: Mount
## Os lugares fechados não deixam montar.
var can_ride := true
## Animação que toma o lugar do repouso, como a dança nos passatempos; vazia, vale a da classe.
var pose := &""
## O motivo dito a quem tenta montar com "can_ride" falso.
var ride_block := "Aqui dentro não dá para montar"

var _dash_left := 0.0
var _protected_left := 0.0
var _dash_direction := Vector3.FORWARD
## Ação em curso (golpe ou skill): animação, tempo restante e quanto ela deixa andar.
var _action := &""
var _action_left := 0.0
var _action_duration := 0.0
var _action_move_factor := 1.0
var _action_yaw := 0.0
## O golpe de volta é a mesma animação tocada do fim para o começo.
var _action_backwards := false
var _spin_speed := 0.0
var _leap_left := 0.0
var _leap_velocity := Vector3.ZERO
var _leap_gravity := 0.0
var _is_dead := false
## Raízes que o prendem no lugar, se houver.
var held_by: RootGrab
var _walked := 0.0
var _legs: RunLegs
var _ride_pose: RidePose

@onready var model: Node3D = $Model
@onready var character: CharacterModel = $Model/Character
@onready var camera_rig: CameraRig = $CameraRig
@onready var health: Health = $Health
@onready var combat: PlayerCombat = $Combat
@onready var _interaction_area: Area3D = $InteractionArea


func _enter_tree() -> void:
	# Antes de o modelo se montar, veste a classe escolhida.
	ClassLook.apply(PlayerSession.class_id, $Model/Character)


func _ready() -> void:
	_legs = RunLegs.add_to(character)
	_ride_pose = RidePose.add_to(character)
	HIDDEN_LOOK.set_shader_parameter("gap", HIDDEN_GAP)
	health.damaged.connect(_on_damaged)
	for mesh: MeshInstance3D in character.skeleton.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = HIDDEN_LOOK


func _on_damaged(amount: int, _critical: bool, _source: Node3D) -> void:
	dismount()
	if amount > health.maximum * Hud.HURT_FROM:
		character.set_flash(0.3)
		create_tween().tween_callback(character.set_flash.bind(0.0)).set_delay(0.08)


## Solta o contorno antes de as malhas serem apagadas.
func _exit_tree() -> void:
	for mesh: MeshInstance3D in character.skeleton.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = null


func _physics_process(delta: float) -> void:
	dash_cooldown_left = maxf(0.0, dash_cooldown_left - delta)
	_dash_left = maxf(0.0, _dash_left - delta)
	is_invulnerable = _dash_left > 0.0
	_protected_left = maxf(0.0, _protected_left - delta)
	_action_left = maxf(0.0, _action_left - delta)
	_leap_left = maxf(0.0, _leap_left - delta)

	var direction := _get_move_direction()
	if held_by != null:
		direction = Vector3.ZERO
	if input_enabled and not is_typing and Input.is_action_just_pressed("dash"):
		try_dash(direction)

	if is_invulnerable:
		velocity.x = _dash_direction.x * dash_speed
		velocity.z = _dash_direction.z * dash_speed
	elif _leap_left > 0.0:
		velocity.x = _leap_velocity.x
		velocity.z = _leap_velocity.z
	else:
		var pace := ride_speed()
		var target := direction * pace * (_action_move_factor if _action_left > 0.0 else 1.0)
		var horizontal := Vector3(velocity.x, 0.0, velocity.z)
		# Ao sair do dash, volta direto à velocidade normal em vez de deslizar.
		horizontal = horizontal.limit_length(pace).move_toward(target, acceleration * delta)
		velocity.x = horizontal.x
		velocity.z = horizontal.z

	if _leap_left > 0.0:
		velocity.y -= _leap_gravity * delta
	elif not is_on_floor():
		velocity += get_gravity() * delta

	move_and_slide()
	if _action_left > 0.0 and not is_invulnerable:
		if _spin_speed != 0.0:
			model.rotation.y += _spin_speed * delta
		else:
			model.rotation.y = lerp_angle(model.rotation.y, _action_yaw, 1.0 - exp(-26.0 * delta))
	else:
		_spin_speed = 0.0
		_face(_dash_direction if is_invulnerable else direction, delta)
	_update_animation()
	_update_mount(delta)
	_update_steps(delta)
	_update_interaction_target()


func _unhandled_input(event: InputEvent) -> void:
	if input_enabled and interaction_target != null and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		dismount()
		interaction_target.interact(self)
	elif input_enabled and event.is_action_pressed("mount"):
		get_viewport().set_input_as_handled()
		toggle_ride()


func _update_steps(delta: float) -> void:
	if not is_on_floor() or is_invulnerable:
		return
	_walked += Vector2(velocity.x, velocity.z).length() * delta
	if _walked > (STEP_LENGTH if mount == null else GALLOP_STEP):
		_walked = 0.0
		Sfx.play("step", self, -22.0 if mount == null else -14.0, 0.15)


# --- Montaria --------------------------------------------------------------------------------


func ride_speed() -> float:
	return move_speed * (1.0 + Mount.data(mount.mount_id)["speed"] if mount != null else 1.0)


## Sobe na montaria escolhida. Falso, com o motivo em ride_denied, se não der.
func ride() -> bool:
	if mount != null or _is_dead:
		return mount != null
	var problem := ""
	if held_by != null:
		return false
	if Inventory.mount == "":
		problem = "Você ainda não tem montaria. O Toren vende, no estábulo do Bastião"
	elif not can_ride:
		problem = ride_block
	elif not combat.is_calm(RIDE_CALM):
		problem = "Espere a luta acabar para montar"
	if problem != "":
		ride_denied.emit(problem)
		return false
	mount = Mount.create(Inventory.mount)
	model.add_child(mount)
	character.position.y = Mount.SEAT
	_ride_pose.riding = true
	HIDDEN_LOOK.set_shader_parameter("gap", HIDDEN_GAP_RIDING)
	_ride_puff()
	Sfx.play("break", self, -12.0, 0.1)
	ride_changed.emit(true)
	return true


func toggle_ride() -> void:
	if mount == null:
		ride()
	else:
		dismount()


func dismount() -> void:
	if mount == null:
		return
	_ride_puff()
	mount.queue_free()
	mount = null
	character.position.y = 0.0
	_ride_pose.riding = false
	HIDDEN_LOOK.set_shader_parameter("gap", HIDDEN_GAP)
	ride_changed.emit(false)


## Nuvem de vapor de onde a montaria surge e onde ela some.
func _ride_puff() -> void:
	SkillFx.burst(self, global_position + Vector3.UP * 0.7, "steam", Color(0.95, 0.92, 0.88, 0.55), 14, 1.4, Vector3.UP, 80.0, 0.7)
	SkillFx.dust_ring(self, global_position, 1.0, 8)
	SkillFx.flip(self, global_position + Vector3.UP * 0.9, "smoke", Color(1.25, 1.2, 1.12, 0.7), 3.4)


func _update_mount(delta: float) -> void:
	if mount == null:
		return
	mount.animate(Vector2(velocity.x, velocity.z).length(), delta)
	character.position.y = Mount.SEAT + mount.bounce


# --- Ações -----------------------------------------------------------------------------------


## Inicia o dash na direção dada, ou para onde o modelo olha se ela for nula.
func try_dash(direction: Vector3) -> bool:
	if dash_cooldown_left > 0.0 or _is_dead or _leap_left > 0.0:
		return false
	if held_by != null:
		dash_cooldown_left = 0.35
		held_by.struggle()
		return false
	dismount()
	_action_left = 0.0
	_dash_direction = direction.normalized() if direction != Vector3.ZERO else -model.global_basis.z
	_dash_left = dash_duration
	dash_cooldown_left = dash_cooldown
	is_invulnerable = true
	Sfx.play("dash", self, -10.0)
	dash_started.emit()
	return true


## Toca a animação de um golpe por "duration" segundos, virado para "yaw".
func play_action(animation: StringName, duration: float, move_factor: float, yaw: float, backwards := false) -> void:
	dismount()
	_action = animation
	_action_left = duration
	_action_duration = duration
	_action_move_factor = move_factor
	_action_yaw = yaw
	_action_backwards = backwards
	_spin_speed = 0.0
	character.animation_player.stop(true)


## Gira o modelo durante a ação atual.
func spin(duration: float, turns: int) -> void:
	_spin_speed = turns * TAU / duration


## Salta "offset" metros na horizontal em "duration" segundos.
func leap(offset: Vector3, duration: float, height := 1.6, animation := &"Jump") -> void:
	if held_by != null:
		held_by.release()
	_leap_left = duration
	_leap_velocity = offset / duration
	_leap_gravity = 8.0 * height / (duration * duration)
	velocity.y = _leap_gravity * duration / 2.0
	var yaw := atan2(-offset.x, -offset.z) if offset.length() > 0.1 else model.rotation.y
	play_action(animation, duration, 0.0, yaw)


func play_death() -> void:
	dismount()
	_is_dead = true
	_action_left = 0.0
	_leap_left = 0.0
	character.play("Death01")


func end_death() -> void:
	_is_dead = false
	character.play("Idle")


func is_leaping() -> bool:
	return _leap_left > 0.0


func can_be_hit() -> bool:
	return not is_invulnerable and _protected_left <= 0.0 and not _is_dead


## Nenhum golpe acerta durante "seconds", sem travar as ações como o dash.
func protect(seconds: float) -> void:
	_protected_left = seconds


func _get_move_direction() -> Vector3:
	if not input_enabled:
		return Vector3.ZERO
	var input := Vector2.ZERO if is_typing else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if input == Vector2.ZERO:
		return auto_direction
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, camera_rig.global_rotation.y)


func is_moving_by_hand() -> bool:
	return not is_typing and Input.get_vector("move_left", "move_right", "move_forward", "move_back") != Vector2.ZERO


func _face(direction: Vector3, delta: float) -> void:
	if direction == Vector3.ZERO:
		return
	var target_angle := atan2(-direction.x, -direction.z)
	model.rotation.y = lerp_angle(model.rotation.y, target_angle, 1.0 - exp(-turn_speed * delta))


func _update_animation() -> void:
	_legs.velocity = velocity if _action_left > 0.0 and not is_invulnerable and not _is_dead and _leap_left <= 0.0 and _spin_speed == 0.0 else Vector3.ZERO
	if _is_dead:
		return
	if mount != null:
		character.play("Driving")
		return
	if _action_left > 0.0 and not is_invulnerable:
		var length := character.animation_player.get_animation(_action).length
		if _action_backwards:
			character.animation_player.play(_action, CharacterModel.BLEND_TIME, -length / _action_duration, true)
		else:
			character.play(_action, 1.0 if _action == &"Jump" else length / _action_duration)
		return
	if is_invulnerable:
		var roll := character.animation_player.get_animation("Roll")
		character.play("Roll", roll.length / dash_duration)
		return
	var speed := Vector2(velocity.x, velocity.z).length()
	if speed > 0.5:
		var was_running := character.animation_player.current_animation == "Jog_Fwd"
		character.play("Jog_Fwd", speed / JOG_ANIMATION_SPEED)
		# Continua a passada que as pernas já davam durante a ação.
		if not was_running and _legs.is_running():
			character.animation_player.seek(_legs.phase)
	else:
		character.play(pose if pose != &"" else combat.stance())


## O alvo é o dono da área interativa mais próxima.
func _update_interaction_target() -> void:
	var nearest: Node3D = null
	var nearest_distance := INF
	for area in _interaction_area.get_overlapping_areas():
		var distance := global_position.distance_squared_to(area.global_position)
		# Quem tem serviço ou missão vem antes dos moradores.
		if area.get_parent() is Villager:
			distance += 6.0
		if area.is_in_group("interactable") and distance < nearest_distance:
			nearest = area.get_parent()
			nearest_distance = distance
	if nearest != interaction_target:
		interaction_target = nearest
		interaction_target_changed.emit(nearest)
