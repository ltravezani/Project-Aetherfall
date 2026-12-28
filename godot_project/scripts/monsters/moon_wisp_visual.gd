extends BuiltVisual
## Luz Fujona: a luz de alguém que virou Semluz. Uma mariposa de luar que não quer ser pega.

var _phase := randf() * TAU
var _wings: Array[Node3D] = []
var _halo: MeshInstance3D


func _build() -> void:
	var shelf := MeshKit.shelf("moon_wisp")
	if shelf.is_empty():
		_make_meshes(shelf)
	var glow := MeshKit.matte(Color("#a9cdf5"), 0.9)
	_part(_body, shelf["core"], glow)
	_part(_body, shelf["antennae"], ElfKit.silver())
	var veil := MonsterVisual.ethereal(Color("#4a78c8"), Color("#d8f0ff"), 0.8)
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var wing := _joint(_body, Vector3(side * 0.05, 0.02 if i < 2 else -0.08, 0.02))
		_part(wing, shelf["wing"], veil, Transform3D(Basis.from_scale(Vector3(side, 1, 1) * (1.0 if i < 2 else 0.68)) * Basis(Vector3.BACK, 0.35 if i < 2 else -0.6), Vector3.ZERO))
		_wings.append(wing)
	_halo = Steampunk.add_halo(_body, Vector3.ZERO, Color("#a9d8ff"), 1.8)


func _process(delta: float) -> void:
	_phase += delta * (1.0 + _speed * 0.25)
	_body.position = Vector3(sin(_phase * 1.7) * 0.12, 1.25 + sin(_phase * 2.3) * 0.16, 0)
	var flap := sin(_phase * 14.0) * 0.75
	for i in 4:
		_wings[i].rotation.y = (flap + 0.2) * (1.0 if i % 2 == 0 else -1.0) * (1.0 if i < 2 else 0.7)
	_body.rotation.x = -0.18 * clampf(_speed / 4.0, 0.0, 1.0)


func wind_up(duration: float) -> void:
	var tween := create_tween()
	tween.tween_property(_body, "scale", Vector3.ONE * 1.4, duration * 0.9).set_ease(Tween.EASE_OUT)


func strike() -> void:
	Sfx.play("crystal", self, -16.0, 0.3)
	create_tween().tween_property(_body, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK)


## A luz sobe e vai embora, para casa.
func die() -> float:
	SkillFx.burst(self, global_position + Vector3.UP * 1.3, "star", ElfKit.DEW, 14, 1.2)
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position:y", 5.0, 1.4).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "scale", Vector3.ONE * 0.05, 1.4).set_ease(Tween.EASE_IN)
	return 1.4


static func _make_meshes(shelf: Dictionary) -> void:
	var core := MeshKit.begin()
	MeshKit.tube(core, [Vector3(0, 0.2, 0), Vector3(0, 0.1, 0), Vector3(0, 0, 0), Vector3(0, -0.22, 0.02), Vector3(0, -0.42, 0.06)], [0.01, 0.075, 0.1, 0.06, 0.004], 8)
	shelf["core"] = core.commit()
	var antennae := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		MeshKit.tube(antennae, [Vector3(side * 0.03, 0.17, -0.02), Vector3(side * 0.12, 0.34, -0.06), Vector3(side * 0.24, 0.38, -0.1)], [0.01, 0.007, 0.002], 4)
	shelf["antennae"] = antennae.commit()
	var wing := MeshKit.begin()
	var outline := [Vector3(0, 0.02, 0), Vector3(0.18, 0.3, 0), Vector3(0.46, 0.44, 0), Vector3(0.62, 0.36, 0), Vector3(0.5, 0.1, 0), Vector3(0.24, -0.1, 0), Vector3(0, -0.08, 0)]
	for i in range(1, outline.size() - 1):
		MeshKit.triangle(wing, outline[0], outline[i], outline[i + 1])
		MeshKit.triangle(wing, outline[0], outline[i + 1], outline[i])
	shelf["wing"] = wing.commit()
