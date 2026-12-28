class_name BeastVisual
extends BuiltVisual
## Base dos quadrúpedes de Ysmerel (Cão de Breu e Othrael): pernas em dois ossos, trote, bote e queda de lado.
## Quem estende monta as peças e diz a altura da perna e o tamanho do passo.

var leg_height := 0.8
var stride_angle := 0.6
## Quanto o corpo recua e avança no golpe.
var lunge := 0.6

var _phase := randf() * TAU
var _hips: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _head: Node3D
var _tail: Node3D


func _process(delta: float) -> void:
	_phase += delta * (_speed * 1.9 / leg_height if _speed > 0.2 else 1.3)
	if _busy:
		return
	var moving := clampf(_speed / 3.0, 0.0, 1.0)
	_body.position.y = absf(sin(_phase)) * 0.08 * leg_height * moving + sin(_phase * 0.9) * 0.012
	_body.rotation.x = sin(_phase * 2.0) * 0.04 * moving
	for i in _hips.size():
		# Trote: as diagonais andam juntas; correndo, frente e trás se alternam.
		var beat := _phase + (PI if i in [1, 2] else 0.0) * (1.0 - 0.35 * moving)
		_hips[i].rotation.x = sin(beat) * stride_angle * moving
		_knees[i].rotation.x = (maxf(0.0, cos(beat)) * -0.9 if i < 2 else maxf(0.0, cos(beat)) * 0.7) * moving
	if _head != null:
		_head.rotation.x = sin(_phase * 0.7) * 0.06 + 0.12 * moving
		_head.rotation.y = sin(_phase * 0.31) * 0.25 * (1.0 - moving)
	if _tail != null:
		_tail.rotation.y = sin(_phase * 1.3) * 0.35


## Quatro pernas: "at" é a da frente direita, e "back" quanto a de trás fica recuada.
func _add_legs(at: Vector3, back: float, thigh: Mesh, shin: Mesh, knee: Vector3, material: Material) -> void:
	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		var hip := _joint(_body, Vector3(side * at.x, at.y, at.z if i < 2 else at.z + back))
		_part(hip, thigh, material)
		var joint := _joint(hip, knee)
		_part(joint, shin, material)
		_hips.append(hip)
		_knees.append(joint)


func wind_up(duration: float) -> void:
	_busy = true
	var tween := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(_body, "position:z", lunge * 0.6, duration * 0.85)
	tween.tween_property(_body, "rotation:x", -0.16, duration * 0.85)
	tween.tween_property(_head, "rotation:x", 0.45, duration * 0.85)


func strike() -> void:
	Sfx.play("swing", self, -10.0, 0.2)
	var tween := create_tween()
	tween.tween_property(_body, "position:z", -lunge, 0.1)
	tween.parallel().tween_property(_body, "rotation:x", 0.14, 0.1)
	tween.parallel().tween_property(_head, "rotation:x", -0.35, 0.1)
	tween.tween_property(_body, "position:z", 0.0, 0.32)
	tween.parallel().tween_property(_body, "rotation:x", 0.0, 0.32)
	tween.parallel().tween_property(_head, "rotation:x", 0.0, 0.32)
	tween.tween_callback(func() -> void: _busy = false)


## Cai de lado e se desfaz.
func die() -> float:
	_busy = true
	var tween := create_tween()
	tween.tween_property(_body, "rotation:z", PI / 2.0 * 0.92, 0.45).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_body, "position:y", -leg_height * 0.35, 0.45)
	tween.tween_property(self, "scale", scale * 0.05, 0.5).set_delay(1.1)
	return 2.1


## Sai do chão, para quem é chamado no meio da luta.
func rise() -> void:
	var size := scale
	scale = size * 0.1
	create_tween().tween_property(self, "scale", size, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
