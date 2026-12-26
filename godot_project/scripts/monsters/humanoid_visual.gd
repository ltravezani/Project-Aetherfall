class_name HumanoidVisual
extends MonsterVisual
## Monstros com o corpo dos personagens: movimento, golpe, atordoamento e morte com as mesmas animações.

const WALK_SPEED := 0.975
const JOG_SPEED := 5.36

@export var idle_animation := "Idle"
@export var attack_animation := "Sword_Attack"
## Momento do golpe dentro da animação, de 0 a 1.
@export var strike_point := 0.4
@export var strike_sound := "swing"

var _busy := false
var _speed := 0.0
var _stunned := false

@onready var character: CharacterModel = $Character


func _ready() -> void:
	character.animation_player.play(idle_animation)
	character.animation_player.seek(randf() * 2.0)


func set_motion(speed: float) -> void:
	_speed = speed
	if _busy or _stunned:
		return
	if speed < 0.2:
		character.play(idle_animation)
	elif speed < 2.4:
		character.play("Walk", speed / WALK_SPEED / (scale.x * character.hip_scale))
	else:
		character.play("Jog_Fwd", speed / JOG_SPEED / (scale.x * character.hip_scale))


func wind_up(duration: float) -> void:
	_busy = true
	var animation := character.animation_player.get_animation(attack_animation)
	character.animation_player.stop(true)
	character.play(attack_animation, animation.length * strike_point / duration)


func strike() -> void:
	Sfx.play(strike_sound, self, -12.0)
	create_tween().tween_callback(func() -> void: _busy = false).set_delay(0.4)


func set_stunned(stunned: bool) -> void:
	_stunned = stunned
	_busy = false
	if stunned:
		character.play("Hit_Head", 0.4)


func flash() -> void:
	character.set_flash(0.8)
	create_tween().tween_callback(character.set_flash.bind(0.0)).set_delay(0.09)


func die() -> float:
	_busy = true
	character.play("Death01", 1.4)
	return 2.4
