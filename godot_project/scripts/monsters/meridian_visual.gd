extends BuiltVisual
## Meridiano, o Relógio sem Dono: um mostrador partido que flutua no centro da cratera, com um olho aceso, três aros que
## giram em planos diferentes, dois ponteiros por braços e um pêndulo que balança embaixo.

const NOON := Color("#ffd27a")
const VIOLET := Color("#a96bff")
const FLAT := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
const HEIGHT := 4.0

var _rings: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _pendulum: Node3D
var _eye: MeshInstance3D
var _eye_look: StandardMaterial3D
var _light: OmniLight3D
var _age := randf() * TAU
var _pace := 1.0


func _build() -> void:
	var meshes := MeshKit.shelf("meridian")
	if meshes.is_empty():
		_make_meshes(meshes)
	var iron := Steampunk.metal_material(Color("#4b4860"))
	var brass := Steampunk.metal_material(Steampunk.BRASS)
	var glow := MeshKit.matte(NOON, 1.5)
	var dark := MeshKit.matte(VIOLET, 1.3)
	_body.position.y = HEIGHT
	_part(_body, meshes["face"], iron)
	_part(_body, meshes["rim"], brass)
	_part(_body, meshes["marks"], glow)
	_part(_body, meshes["cracks"], dark)
	_eye_look = MeshKit.matte(NOON, 2.4).duplicate()
	_eye = _part(_body, meshes["eye"], _eye_look)
	for i in 3:
		var ring := _joint(_body, Vector3.ZERO, [Vector3(1.1, 0, 0), Vector3(1.4, 0.8, 0), Vector3(0.5, 0, 0.9)][i])
		_part(ring, meshes["orbit%d" % i], brass if i != 1 else iron)
		_rings.append(ring)
	for i in 2:
		var hand := _joint(_body, Vector3(0, 0, -0.5 - 0.12 * i))
		_part(hand, meshes["hand%d" % i], Steampunk.metal_material(Color("#c3cede")))
		_part(hand, meshes["edge%d" % i], glow)
		_hands.append(hand)
	_pendulum = _joint(_body, Vector3(0, -1.6, 0))
	_part(_pendulum, meshes["pendulum"], brass)
	_part(_pendulum, meshes["weight"], glow)
	Steampunk.add_halo(self, Vector3(0, HEIGHT, 0), NOON, 9.0)
	_light = OmniLight3D.new()
	_light.light_color = NOON
	_light.light_energy = 2.4
	_light.omni_range = 16.0
	_light.position.y = 3.0
	add_child(_light)


func _process(delta: float) -> void:
	_age += delta
	_body.position.y = HEIGHT + sin(_age * 0.9) * 0.25
	_pendulum.rotation.z = sin(_age * 2.2 * _pace) * 0.5
	for i in _rings.size():
		_rings[i].rotate_object_local(Vector3.UP, delta * [0.5, -0.36, 0.7][i] * _pace)
	if not _busy:
		_hands[0].rotation.z -= delta * 0.9 * _pace
		_hands[1].rotation.z -= delta * 0.16 * _pace


## Os dois ponteiros sobem juntos: meio-dia.
func wind_up(duration: float) -> void:
	_busy = true
	var tween := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	for hand in _hands:
		tween.tween_property(hand, "rotation:z", 0.0, duration * 0.8)


func strike() -> void:
	Sfx.play("impact", self, -6.0, 0.1)
	var tween := create_tween()
	tween.tween_property(_hands[0], "rotation:z", -PI, 0.12)
	tween.parallel().tween_property(_hands[1], "rotation:z", PI, 0.12)
	tween.tween_callback(func() -> void: _busy = false).set_delay(0.5)


func cast(duration: float) -> void:
	_eye_look.emission_energy_multiplier = 6.0
	create_tween().tween_property(_eye_look, "emission_energy_multiplier", 2.4, duration)
	wind_up(duration * 0.8)
	create_tween().tween_callback(func() -> void: _busy = false).set_delay(duration)


func set_phase(phase: int) -> void:
	_pace = 1.0 + 1.4 * phase
	_light.light_energy = 2.4 + phase
	_light.light_color = NOON.lerp(VIOLET, 0.45 * phase)


## Os aros param, o mostrador cai e o olho se apaga.
func die() -> float:
	_busy = true
	_pace = 0.0
	Sfx.play("break", self, 0.0)
	Sfx.play("bell", self, 2.0, 0.0)
	var tween := create_tween()
	tween.tween_property(_eye_look, "emission_energy_multiplier", 0.0, 1.0)
	tween.parallel().tween_property(_light, "light_energy", 0.0, 1.4)
	tween.parallel().tween_property(_body, "rotation:x", -1.2, 1.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(_body, "position:y", 0.9, 1.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(func() -> void:
		Sfx.play("impact", self, 0.0)
		SkillFx.dust_ring(self, global_position, 4.0, 26)
		SkillFx.burst(self, global_position + Vector3.UP, "gear", Steampunk.BRASS, 26, 2.4))
	return 5.0


static func _make_meshes(meshes: Dictionary) -> void:
	var face := MeshKit.begin()
	# Disco de frente para -Z, com a borda grossa e dois pedaços faltando.
	for i in 24:
		if i in [5, 6, 15]:
			continue
		var a := TAU * i / 24.0
		var b := TAU * (i + 1) / 24.0
		var points := PackedVector2Array([Vector2(sin(a), cos(a)) * 0.75, Vector2(sin(a), cos(a)) * 2.0, Vector2(sin(b), cos(b)) * 2.0, Vector2(sin(b), cos(b)) * 0.75])
		MeshKit.plate(face, points, 0.34, 0.05)
	meshes["face"] = face.commit()
	var rim := MeshKit.begin()
	MeshKit.hoop(rim, Vector3.ZERO, 0.78, 0.09)
	for span: Array in [[0.0, 3.4], [4.2, 5.2]]:
		MeshKit.hoop(rim, Vector3.ZERO, 2.05, 0.13, span[0], span[1])
	for i in 16:
		var angle := 0.1 + i * 0.21
		MeshKit.box(rim, Transform3D(Basis(Vector3.BACK, angle), Vector3(cos(angle), sin(angle), 0) * 2.28), Vector3(0.34, 0.2, 0.3))
	meshes["rim"] = rim.commit()
	var marks := MeshKit.begin()
	for i in 12:
		if i in [3, 8]:
			continue
		var angle := TAU * i / 12.0
		for side: float in [-1.0, 1.0]:
			MeshKit.box(marks, Transform3D(Basis(Vector3.BACK, -angle), Vector3(sin(angle) * 1.68, cos(angle) * 1.68, side * 0.18)), Vector3(0.11, 0.46 if i % 3 == 0 else 0.26, 0.06))
	meshes["marks"] = marks.commit()
	var cracks := MeshKit.begin()
	for crack: Array in [[1.35, 1.1], [3.9, 0.9], [5.3, 1.2]]:
		var way := Vector3(sin(crack[0]), cos(crack[0]), 0)
		var side := way.cross(Vector3.BACK)
		MeshKit.tube(cracks, [way * 0.8 + Vector3.FORWARD * 0.19, way * 1.1 + side * 0.12 + Vector3.FORWARD * 0.2, way * 1.45 - side * 0.08 + Vector3.FORWARD * 0.2, way * (0.85 + crack[1]) + side * 0.05 + Vector3.FORWARD * 0.19], [0.02, 0.05, 0.04, 0.01], 5)
	meshes["cracks"] = cracks.commit()
	var eye := MeshKit.begin()
	MeshKit.lathe(eye, [Vector2(0.0, -0.5), Vector2(0.32, -0.38), Vector2(0.5, 0.0), Vector2(0.32, 0.38), Vector2(0.0, 0.5)], 18)
	meshes["eye"] = eye.commit()
	for i in 3:
		var orbit := MeshKit.begin()
		MeshKit.hoop(orbit, Vector3.ZERO, 2.7 + i * 0.35, 0.055, 0.0, TAU, FLAT)
		for k in 6:
			var angle := TAU * k / 6.0
			MeshKit.lathe(orbit, [Vector2(0.0, -0.13), Vector2(0.13, 0.0), Vector2(0.0, 0.13)], 8, Color.WHITE, Vector3(cos(angle), 0, sin(angle)) * (2.7 + i * 0.35))
		meshes["orbit%d" % i] = orbit.commit()
	for i in 2:
		var long := 2.9 if i == 0 else 2.1
		var wide := 0.2 if i == 0 else 0.3
		var hand := MeshKit.begin()
		MeshKit.plate(hand, [Vector2(-wide * 0.6, -0.5), Vector2(-wide, long * 0.55), Vector2(0.0, long), Vector2(wide, long * 0.55), Vector2(wide * 0.6, -0.5)], 0.1, 0.04)
		meshes["hand%d" % i] = hand.commit()
		var edge := MeshKit.begin()
		MeshKit.plate(edge, [Vector2(-0.035, 0.2), Vector2(-0.05, long * 0.55), Vector2(0.0, long * 0.88), Vector2(0.05, long * 0.55), Vector2(0.035, 0.2)], 0.14, 0.01)
		meshes["edge%d" % i] = edge.commit()
	var pendulum := MeshKit.begin()
	MeshKit.tube(pendulum, [Vector3.ZERO, Vector3(0, -1.5, 0)], [0.05, 0.05], 7)
	MeshKit.hoop(pendulum, Vector3(0, -1.75, 0), 0.36, 0.07)
	meshes["pendulum"] = pendulum.commit()
	var weight := MeshKit.begin()
	MeshKit.lathe(weight, [Vector2(0.0, -0.28), Vector2(0.28, 0.0), Vector2(0.0, 0.28)], 12, Color.WHITE, Vector3(0, -1.75, 0))
	meshes["weight"] = weight.commit()
