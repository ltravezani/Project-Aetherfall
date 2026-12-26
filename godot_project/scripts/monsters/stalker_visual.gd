extends BuiltVisual
## Espreitadora Rubra: aranha mecânica do Culto, com pernas de latão e uma fornalha rubra no abdômen.

const GLASS := Color("#ff3a2a")

static var _meshes: Dictionary[String, ArrayMesh] = {}
static var _glow: StandardMaterial3D

var _phase := randf() * TAU
var _hips: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _gear: MeshInstance3D


func _build() -> void:
	if _meshes.is_empty():
		_make_meshes()
	var iron := Steampunk.metal_material(Steampunk.IRON)
	var brass := Steampunk.metal_material(Steampunk.BRASS)
	_body.position.y = 0.72
	_part(_body, _meshes["abdomen"], _glow, Transform3D(Basis(), Vector3(0, 0.12, 0.62)))
	_part(_body, _meshes["cage"], brass, Transform3D(Basis(), Vector3(0, 0.12, 0.62)))
	_part(_body, _meshes["head"], iron, Transform3D(Basis(), Vector3(0, 0, -0.25)))
	_part(_body, _meshes["eyes"], _glow, Transform3D(Basis(), Vector3(0, 0, -0.25)))
	_part(_body, _meshes["fangs"], brass, Transform3D(Basis(), Vector3(0, 0, -0.25)))
	_gear = _part(_body, Steampunk.gear_mesh(0.3, 9, 0.08), Steampunk.metal_material(Steampunk.COPPER), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.62, 0.62)))
	for i in 8:
		var side := 1.0 if i < 4 else -1.0
		var row := i % 4
		# No lado direito, X aponta para fora; no esquerdo a articulação gira meia volta.
		var fan := deg_to_rad([52.0, 18.0, -18.0, -50.0][row])
		var hip := _joint(_body, Vector3(side * 0.22, 0.0, -0.4 + row * 0.16), Vector3(0, fan if side > 0.0 else PI - fan, 0))
		_part(hip, _meshes["thigh"], iron)
		var knee := _joint(hip, Vector3(0.72, 0.52, 0))
		_part(knee, _meshes["shin"], brass)
		_hips.append(hip)
		_knees.append(knee)
	for hip in _hips:
		hip.set_meta("yaw", hip.rotation.y)


func _process(delta: float) -> void:
	_gear.rotate_object_local(Vector3.BACK, delta * (1.0 + _speed))
	_phase += delta * (3.4 * _speed if _speed > 0.2 else 1.6)
	if _busy:
		return
	var moving := clampf(_speed / 2.0, 0.0, 1.0)
	_body.position.y = 0.72 + sin(_phase * (2.0 if moving > 0.1 else 1.0)) * 0.035
	for i in 8:
		var step := _phase + (PI if (i % 4 + i / 4) % 2 == 0 else 0.0)
		var side := 1.0 if i < 4 else -1.0
		_hips[i].rotation.y = _hips[i].get_meta("yaw") + sin(step) * 0.32 * moving * side
		_hips[i].rotation.z = maxf(0.0, cos(step)) * 0.4 * moving
		_knees[i].rotation.z = -maxf(0.0, cos(step)) * 0.25 * moving


## Ergue a frente do corpo e as patas dianteiras.
func wind_up(duration: float) -> void:
	_busy = true
	var tween := create_tween().set_parallel().set_ease(Tween.EASE_OUT)
	tween.tween_property(_body, "rotation:x", 0.42, duration * 0.8)
	tween.tween_property(_body, "position:z", 0.35, duration * 0.8)
	for i: int in [0, 4]:
		tween.tween_property(_hips[i], "rotation:z", 0.75, duration * 0.8)


func strike() -> void:
	Sfx.play("swing", self, -10.0, 0.2)
	var tween := create_tween()
	tween.tween_property(_body, "position:z", -0.55, 0.09)
	tween.parallel().tween_property(_body, "rotation:x", -0.2, 0.09)
	for i: int in [0, 4]:
		tween.parallel().tween_property(_hips[i], "rotation:z", -0.25, 0.09)
	tween.tween_property(_body, "position:z", 0.0, 0.3)
	tween.parallel().tween_property(_body, "rotation:x", 0.0, 0.3)
	tween.tween_callback(func() -> void: _busy = false)


## Vira de costas e encolhe as pernas.
func die() -> float:
	_busy = true
	var tween := create_tween().set_parallel()
	tween.tween_property(_body, "rotation:z", PI, 0.45).set_trans(Tween.TRANS_BACK)
	tween.tween_property(_body, "position:y", 0.45, 0.45)
	for i in 8:
		tween.tween_property(_hips[i], "rotation:z", 0.5, 0.5)
		tween.tween_property(_knees[i], "rotation:z", -1.1, 0.7)
	tween.tween_property(self, "scale", Vector3.ONE * 0.05, 0.35).set_delay(1.2)
	return 1.6


static func _make_meshes() -> void:
	_glow = MeshKit.matte(GLASS, 0.9)
	var abdomen := MeshKit.begin()
	MeshKit.lathe(abdomen, _oval(0.44, 0.42), 14)
	_meshes["abdomen"] = abdomen.commit()
	var cage := MeshKit.begin()
	for i in 6:
		var angle := TAU * i / 6.0
		var rib := PackedVector3Array()
		var radii := PackedFloat32Array()
		for k in 9:
			var lift := -PI / 2.0 + PI * k / 8.0
			rib.append(Vector3(cos(angle) * cos(lift) * 0.47, sin(lift) * 0.45, sin(angle) * cos(lift) * 0.47))
			radii.append(0.035)
		MeshKit.tube(cage, rib, radii, 5)
	MeshKit.lathe(cage, [Vector2(0.47, -0.05), Vector2(0.51, 0.0), Vector2(0.47, 0.05)], 14)
	MeshKit.lathe(cage, [Vector2(0.24, 0.38), Vector2(0.2, 0.47), Vector2(0.0, 0.5)], 10)
	# Ferrão.
	MeshKit.tube(cage, [Vector3(0, 0, 0.42), Vector3(0, 0.12, 0.66), Vector3(0, 0.02, 0.82)], [0.12, 0.07, 0.01], 6)
	_meshes["cage"] = cage.commit()
	var head := MeshKit.begin()
	MeshKit.lathe(head, _oval(0.32, 0.24), 12)
	MeshKit.lathe(head, _oval(0.2, 0.17), 10, Color.WHITE, Vector3(0, 0.02, -0.34))
	_meshes["head"] = head.commit()
	var eyes := MeshKit.begin()
	for spot: Vector3 in [Vector3(-0.09, 0.09, -0.5), Vector3(0.09, 0.09, -0.5), Vector3(-0.15, 0.13, -0.42), Vector3(0.15, 0.13, -0.42), Vector3(-0.05, 0.16, -0.46), Vector3(0.05, 0.16, -0.46)]:
		MeshKit.lathe(eyes, _oval(0.04, 0.04), 6, Color.WHITE, spot)
	_meshes["eyes"] = eyes.commit()
	var fangs := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		MeshKit.tube(fangs, [Vector3(side * 0.09, -0.03, -0.5), Vector3(side * 0.13, -0.12, -0.64), Vector3(side * 0.05, -0.28, -0.68)], [0.05, 0.04, 0.006], 6)
	_meshes["fangs"] = fangs.commit()
	var thigh := MeshKit.begin()
	MeshKit.tube(thigh, [Vector3.ZERO, Vector3(0.34, 0.34, 0), Vector3(0.72, 0.52, 0)], [0.08, 0.065, 0.05], 7)
	MeshKit.lathe(thigh, _oval(0.085, 0.085), 7, Color.WHITE, Vector3(0.72, 0.52, 0))
	_meshes["thigh"] = thigh.commit()
	var shin := MeshKit.begin()
	MeshKit.tube(shin, [Vector3.ZERO, Vector3(0.3, -0.4, 0), Vector3(0.42, -1.2, 0)], [0.05, 0.055, 0.008], 6)
	_meshes["shin"] = shin.commit()


static func _oval(radius: float, height: float) -> PackedVector2Array:
	var profile := PackedVector2Array()
	for k in 9:
		var angle := -PI / 2.0 + PI * k / 8.0
		profile.append(Vector2(cos(angle) * radius, sin(angle) * height))
	return profile
