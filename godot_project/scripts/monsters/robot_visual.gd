class_name RobotVisual
extends MonsterVisual
## Autômatos do Relógio sem Dono: modelos do Quaternius com animações próprias, em ferro negro, com a luz de cada região.

const DIR := "res://assets/monsters/robos/"
## Modelo -> animações usadas em cada momento.
const MOVES := {
	"vigia": {"idle": "Idle", "walk": "Idle", "run": "Idle", "wind": "Charging", "strike": "Attack", "hit": "Hit", "off": "BackFlip"},
	"besouro": {"idle": "Idle", "walk": "Walk", "run": "Run", "wind": "Charge", "strike": "Attack", "hit": "Hit", "off": "TurnOff"},
	"trilobita": {"idle": "Idle", "walk": "Walk", "run": "Run", "wind": "Look", "strike": "Attack", "hit": "Hit", "off": "TurnOff"},
}

## Mostrador preso ao corpo: raio, centro e inclinação, com o modelo parado.
const FACES := {
	"besouro": [0.36, Vector3(0, 1.32, -0.18), -0.24],
	"trilobita": [1.0, Vector3(0, 2.62, -0.4), 0.0],
}

@export_enum("vigia", "besouro", "trilobita") var model := "besouro"
@export var glow_color := Color("#a96bff")
@export var tint := Color("#a59fc0")
@export var hover := 0.0
## Velocidade no chão em que a animação de corrida foi feita.
@export var run_speed := 4.4

var _busy := false
var _speed := 0.0
var _look: StandardMaterial3D
var _player: AnimationPlayer
var _body: Node3D
var _phase := randf() * TAU
var _moves := {}


func _ready() -> void:
	_moves = MOVES[model]
	_body = load(DIR + model + ".gltf").instantiate()
	add_child(_body)
	_body.position.y = hover
	# Os modelos olham para +Z; o jogo, para -Z.
	_body.rotation.y = PI
	_look = _create_look()
	for mesh: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _look
	_player = _body.find_children("*", "AnimationPlayer", true, false)[0]
	var shelf := MeshKit.shelf("robots")
	if not shelf.has(model):
		shelf[model] = _clean()
	_player.add_animation_library("robo", shelf[model])
	_play("idle")
	_player.seek(randf())
	if FACES.has(model):
		_add_face()
	if hover > 0.0:
		Steampunk.add_halo(self, Vector3(0, hover, 0), glow_color, 1.9)


func _process(delta: float) -> void:
	if hover > 0.0:
		_phase += delta * 2.4
		_body.position.y = hover + sin(_phase) * 0.12
		_body.rotation.x = lerpf(_body.rotation.x, -clampf(_speed / 10.0, 0.0, 0.35), 1.0 - exp(-5.0 * delta))


func set_motion(speed: float) -> void:
	_speed = speed
	if _busy:
		return
	if speed < 0.2:
		_play("idle")
	elif speed < 2.4:
		_play("walk", maxf(0.6, speed / (run_speed * 0.35)))
	else:
		_play("run", speed / run_speed)


func wind_up(duration: float) -> void:
	_busy = true
	_look.emission_energy_multiplier = 5.0
	var animation := _player.get_animation("robo/" + _moves["wind"])
	_play("wind", animation.length / duration)


func strike() -> void:
	Sfx.play("swing", self, -10.0, 0.2)
	_look.emission_energy_multiplier = 2.4
	_play("strike", 1.6)
	create_tween().tween_callback(func() -> void: _busy = false).set_delay(0.5)


func set_stunned(stunned: bool) -> void:
	_busy = stunned
	if stunned:
		_play("hit", 0.5)


func flash() -> void:
	_look.albedo_color = Color.WHITE
	_look.emission_energy_multiplier = 6.0
	create_tween().tween_callback(func() -> void:
		_look.albedo_color = tint
		_look.emission_energy_multiplier = 2.4).set_delay(0.09)


## A corda acaba: desliga, solta faíscas e apaga.
func die() -> float:
	_busy = true
	set_process(false)
	_play("off", 1.2)
	SkillFx.burst(self, global_position + Vector3.UP * 0.8, "gear", Steampunk.BRASS, 7, 0.9)
	SkillFx.burst(self, global_position + Vector3.UP * 0.8, "spark", glow_color, 10)
	Sfx.play("break", self, -8.0, 0.2)
	var tween := create_tween().set_parallel()
	tween.tween_property(_look, "emission_energy_multiplier", 0.0, 0.8)
	if hover > 0.0:
		tween.tween_property(_body, "position:y", 0.35, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "scale", scale * 0.05, 0.35).set_delay(1.5)
	return 1.9


func _play(move: String, speed := 1.0) -> void:
	_player.play("robo/" + _moves[move], 0.12, speed)


## Mostrador de latão nas costas, preso ao osso do corpo para acompanhar o passo.
func _add_face() -> void:
	var data: Array = FACES[model]
	var skeleton: Skeleton3D = _body.find_children("*", "Skeleton3D", true, false)[0]
	var bone := skeleton.find_bone("Body")
	var holder := BoneAttachment3D.new()
	skeleton.add_child(holder)
	holder.bone_name = "Body"
	var face := ClockFace.create(data[0], Steampunk.metal_material(Steampunk.BRASS), MeshKit.matte(glow_color, 1.6))
	face.transform = skeleton.get_bone_global_rest(bone).affine_inverse() * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + data[2]), data[1])
	holder.add_child(face)


func _create_look() -> StandardMaterial3D:
	var name_of := "robo_grande" if model == "trilobita" else "robo"
	var look := StandardMaterial3D.new()
	look.albedo_texture = load(DIR + name_of + ".jpg")
	look.albedo_color = tint
	look.normal_enabled = true
	look.normal_texture = load(DIR + name_of + "_relevo.jpg")
	look.metallic = 0.3
	look.metallic_specular = 0.6
	look.roughness = 0.42
	look.emission_enabled = true
	look.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	look.emission_texture = load(DIR + name_of + "_luz.jpg")
	look.emission = glow_color
	look.emission_energy_multiplier = 2.4
	look.rim_enabled = true
	look.rim = 0.5
	return look


func _clean() -> AnimationLibrary:
	var library := AnimationLibrary.new()
	for original in _player.get_animation_list():
		var animation: Animation = _player.get_animation(original).duplicate()
		animation.loop_mode = Animation.LOOP_LINEAR if original in ["Idle", "Walk", "Run"] else Animation.LOOP_NONE
		library.add_animation(original, animation)
	return library
