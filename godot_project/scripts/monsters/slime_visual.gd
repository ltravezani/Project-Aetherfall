extends MonsterVisual
## Slime Etéreo: uma gota que pula, se achata antes de atacar e derrete ao morrer.

const HOP_RATE := 7.0

static var _body_material: ShaderMaterial
static var _core_material: ShaderMaterial
static var _eye_material: StandardMaterial3D

var _speed := 0.0
var _phase := randf() * TAU
var _busy := false
var _squash := Vector3.ONE

var _body: Node3D
var _skin: MeshInstance3D


func _ready() -> void:
	if _body_material == null:
		_body_material = ethereal(Color("#2fa3d9"), Color("#8fe9ff"), 0.55)
		_core_material = ethereal(Color("#d6fbff"), Color("#ffffff"), 0.6)
		_eye_material = StandardMaterial3D.new()
		_eye_material.albedo_color = Color("#17233f")
		_eye_material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_body = Node3D.new()
	add_child(_body)
	_skin = blob(_body, Vector3(0, 0.42, 0), Vector3(1.2, 0.95, 1.2), _body_material)
	blob(_body, Vector3(-0.2, 0.8, 0.12), Vector3(0.2, 0.1, 0.16), _core_material)
	for side: float in [-1.0, 1.0]:
		blob(_body, Vector3(side * 0.2, 0.5, -0.53), Vector3(0.13, 0.2, 0.09), _eye_material)


func _process(delta: float) -> void:
	_phase += delta * (HOP_RATE if _speed > 0.2 else 2.6)
	if _busy:
		return
	if _speed > 0.2:
		var hop := absf(sin(_phase))
		_body.position.y = hop * 0.45
		_body.scale = Vector3(1.0 - hop * 0.12, 0.86 + hop * 0.24, 1.0 - hop * 0.12)
	else:
		var breath := sin(_phase) * 0.05
		_body.position.y = 0.0
		_body.scale = Vector3(1.0 - breath, 1.0 + breath, 1.0 - breath)


func set_motion(speed: float) -> void:
	_speed = speed


func wind_up(duration: float) -> void:
	_busy = true
	_body.position.y = 0.0
	create_tween().tween_property(_body, "scale", Vector3(1.3, 0.55, 1.3), duration * 0.9).set_ease(Tween.EASE_OUT)


func strike() -> void:
	var tween := create_tween()
	tween.tween_property(_body, "scale", Vector3(0.8, 1.35, 0.8), 0.1)
	tween.parallel().tween_property(_body, "position", Vector3(0, 0.35, -0.7), 0.1)
	tween.tween_property(_body, "scale", Vector3.ONE, 0.22)
	tween.parallel().tween_property(_body, "position", Vector3.ZERO, 0.22)
	tween.tween_callback(func() -> void: _busy = false)
	Sfx.play("slime", self, -12.0)


func set_stunned(stunned: bool) -> void:
	_busy = stunned
	_body.position.y = 0.0
	_body.scale = Vector3(1.2, 0.7, 1.2) if stunned else Vector3.ONE


func flash() -> void:
	create_tween().tween_method(func(value: float) -> void: _skin.set_instance_shader_parameter("flash", value), 0.9, 0.0, 0.18)


func die() -> float:
	_busy = true
	Sfx.play("slime", self, -6.0)
	var tween := create_tween()
	tween.tween_property(_body, "scale", Vector3(1.7, 0.08, 1.7), 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_property(_body, "scale", Vector3(0.01, 0.01, 0.01), 0.25)
	return 0.6
