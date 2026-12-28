extends BuiltVisual
## O sino do lado aberto: um arco de ferro com um sino rachado, que balança até alguém quebrá-lo.

var _swing: Node3D
var _age := 0.0


func _build() -> void:
	var shelf := MeshKit.shelf("hour_bell")
	if shelf.is_empty():
		var frame := MeshKit.begin()
		for side: float in [-1.0, 1.0]:
			MeshKit.tube(frame, [Vector3(side * 1.1, 0, 0), Vector3(side * 1.0, 1.8, 0), Vector3(side * 0.6, 2.7, 0), Vector3(0, 2.95, 0)], [0.14, 0.11, 0.1, 0.12], 8)
			MeshKit.box(frame, Transform3D(Basis(), Vector3(side * 1.1, 0.1, 0)), Vector3(0.5, 0.2, 0.8))
		shelf["frame"] = frame.commit()
		var body := MeshKit.begin()
		MeshKit.lathe(body, [Vector2(0.62, -1.3), Vector2(0.66, -1.22), Vector2(0.5, -1.0), Vector2(0.4, -0.6), Vector2(0.34, -0.3), Vector2(0.18, -0.12), Vector2(0.0, -0.1)], 18)
		shelf["bell"] = body.commit()
		var light := MeshKit.begin()
		MeshKit.tube(light, [Vector3(0.05, -0.35, -0.36), Vector3(-0.06, -0.62, -0.42), Vector3(0.07, -0.9, -0.48), Vector3(0.0, -1.2, -0.62)], [0.01, 0.04, 0.03, 0.03], 5)
		MeshKit.lathe(light, [Vector2(0.0, -1.62), Vector2(0.16, -1.45), Vector2(0.0, -1.28)], 10)
		shelf["light"] = light.commit()
	_part(_body, shelf["frame"], Steampunk.metal_material(Color("#4b4860")))
	_swing = _joint(_body, Vector3(0, 2.8, 0))
	_part(_swing, shelf["bell"], Steampunk.metal_material(Steampunk.BRASS))
	_part(_swing, shelf["light"], MeshKit.matte(Color("#7dff9a"), 2.0))
	Steampunk.add_halo(self, Vector3(0, 1.9, 0), Color("#7dff9a"), 3.4)


func _process(delta: float) -> void:
	_age += delta
	_swing.rotation.z = sin(_age * 3.4) * 0.4


func die() -> float:
	Sfx.play("bell", self, 4.0, 0.0)
	Sfx.play("break", self, -2.0)
	SkillFx.burst(self, global_position + Vector3.UP * 1.6, "gear", Steampunk.BRASS, 14, 1.6)
	var tween := create_tween().set_parallel()
	tween.tween_property(_swing, "position:y", 0.9, 0.3).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "scale", Vector3.ONE * 0.05, 0.3).set_delay(0.5)
	return 0.85
