extends BuiltVisual
## Ent Corrompido: árvore que bebeu óleo negro, com engrenagens presas na casca e seiva verde acesa.

const OIL := Color("#9dff4a")

static var _meshes: Dictionary[String, ArrayMesh] = {}
static var _bark: StandardMaterial3D
static var _glow: StandardMaterial3D

var _phase := randf() * TAU
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _gears: Array[MeshInstance3D] = []


func _build() -> void:
	if _meshes.is_empty():
		_make_meshes()
	_part(_body, _meshes["trunk"], _bark)
	_part(_body, _meshes["veins"], _glow)
	for data: Array in [[Vector3(0.42, 1.35, -0.36), 0.34, 10], [Vector3(-0.36, 2.0, 0.42), 0.42, 12]]:
		var gear := _part(_body, Steampunk.gear_mesh(data[1], data[2], 0.12), Steampunk.metal_material(Steampunk.COPPER))
		gear.position = data[0]
		gear.rotation.y = atan2(data[0].x, data[0].z)
		_gears.append(gear)
	for side: float in [1.0, -1.0]:
		var leg := _joint(self, Vector3(side * 0.38, 0.75, 0.0))
		_part(leg, _meshes["leg"], _bark, Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3.ZERO))
		_legs.append(leg)
		var arm := _joint(_body, Vector3(side * 0.52, 2.15, -0.05))
		_part(arm, _meshes["arm"], _bark, Transform3D(Basis(Vector3(side, 0, 0), Vector3.UP, Vector3(0, 0, 1)), Vector3.ZERO))
		_arms.append(arm)


func _process(delta: float) -> void:
	for gear in _gears:
		gear.rotate_object_local(Vector3.BACK, delta * 0.8)
	_phase += delta * (2.1 * _speed if _speed > 0.2 else 1.1)
	if _busy:
		return
	var moving := clampf(_speed / 1.5, 0.0, 1.0)
	_body.rotation.z = sin(_phase) * lerpf(0.02, 0.09, moving)
	_body.position.y = absf(cos(_phase)) * 0.09 * moving
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		_legs[i].rotation.x = sin(_phase) * 0.45 * side * moving
		_arms[i].rotation.x = -sin(_phase) * lerpf(0.05, 0.4, moving) * side
		_arms[i].rotation.z = sin(_phase * 0.7) * 0.04 * side


## Levanta os dois braços por cima da copa.
func wind_up(duration: float) -> void:
	_busy = true
	var tween := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(_body, "rotation:x", 0.22, duration * 0.85)
	for arm in _arms:
		tween.tween_property(arm, "rotation:x", 2.7, duration * 0.85)


func strike() -> void:
	Sfx.play("impact", self, -8.0, 0.1)
	var tween := create_tween()
	tween.tween_property(_body, "rotation:x", -0.35, 0.1)
	for arm in _arms:
		tween.parallel().tween_property(arm, "rotation:x", 0.75, 0.1)
	tween.tween_callback(func() -> void: Vfx.shockwave(self, global_position - global_basis.z * 1.8, 2.2, OIL, 0.35))
	tween.tween_property(_body, "rotation:x", 0.0, 0.55).set_delay(0.2)
	for arm in _arms:
		tween.parallel().tween_property(arm, "rotation:x", 0.0, 0.55).set_delay(0.2)
	tween.tween_callback(func() -> void: _busy = false)


## Tomba para trás, como uma árvore cortada.
func die() -> float:
	_busy = true
	var tween := create_tween()
	tween.tween_property(self, "rotation:x", PI / 2.0 * 0.96, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(func() -> void: Sfx.play("impact", self, -12.0, 0.2))
	tween.tween_property(self, "position:y", -1.3, 1.1).set_delay(0.9)
	return 3.0


static func _make_meshes() -> void:
	_bark = MeshKit.matte(Color(1.0, 0.92, 0.88), 0.0, preload("res://assets/environment/nature/Bark_DeadTree.png"))
	_glow = MeshKit.matte(OIL, 1.4)
	var trunk := MeshKit.begin()
	MeshKit.tube(trunk, [Vector3(0, 0.45, 0), Vector3(0, 0.9, 0), Vector3(0.05, 1.7, -0.05), Vector3(0, 2.4, 0.0), Vector3(-0.05, 2.9, 0.08), Vector3(0, 3.1, 0.1)], [0.42, 0.62, 0.5, 0.58, 0.4, 0.12], 11)
	# Copa seca de galhos.
	for i in 9:
		var angle := TAU * i / 9.0
		var out := Vector3(cos(angle), 0, sin(angle))
		var bend := out.rotated(Vector3.UP, 0.5 if i % 2 == 0 else -0.6)
		var foot := out * 0.3 + Vector3(0, 2.55 + (i % 3) * 0.14, 0.05)
		var elbow := foot + out * 0.45 + Vector3.UP * 0.4
		MeshKit.tube(trunk, [foot, elbow, elbow + bend * 0.35 + Vector3.UP * (0.55 if out.z > -0.5 else 0.3)], [0.13, 0.08, 0.015], 6)
		MeshKit.tube(trunk, [elbow, elbow + bend.rotated(Vector3.UP, 1.2) * 0.4 + Vector3.UP * 0.2], [0.06, 0.01], 5)
	# Nariz e sobrancelha de casca.
	MeshKit.tube(trunk, [Vector3(0, 2.32, -0.5), Vector3(0, 2.1, -0.72), Vector3(0, 1.98, -0.56)], [0.05, 0.1, 0.05], 6)
	MeshKit.tube(trunk, [Vector3(-0.42, 2.52, -0.42), Vector3(-0.15, 2.4, -0.64), Vector3(0.15, 2.4, -0.64), Vector3(0.42, 2.52, -0.42)], [0.05, 0.09, 0.09, 0.05], 6)
	_meshes["trunk"] = trunk.commit()
	var veins := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		MeshKit.tube(veins, [Vector3(side * 0.12, 2.24, -0.56), Vector3(side * 0.22, 2.28, -0.55), Vector3(side * 0.32, 2.33, -0.47)], [0.03, 0.07, 0.02], 6)
	MeshKit.tube(veins, [Vector3(-0.28, 1.8, -0.46), Vector3(-0.1, 1.72, -0.55), Vector3(0.05, 1.8, -0.55), Vector3(0.18, 1.7, -0.53), Vector3(0.3, 1.8, -0.45)], [0.02, 0.05, 0.05, 0.05, 0.02], 5)
	for i in 5:
		var angle := TAU * i / 5.0 + 0.5
		var line := PackedVector3Array()
		for k in 5:
			var turn := angle + sin(k * 1.7) * 0.16
			var radius: float = [0.6, 0.6, 0.53, 0.52, 0.57][k]
			line.append(Vector3(cos(turn) * radius, 0.75 + k * 0.32, sin(turn) * radius))
		MeshKit.tube(veins, line, [0.01, 0.035, 0.03, 0.03, 0.01], 5)
	_meshes["veins"] = veins.commit()
	var leg := MeshKit.begin()
	MeshKit.tube(leg, [Vector3(-0.05, 0.2, 0), Vector3(0.08, -0.25, 0), Vector3(0.12, -0.72, -0.05)], [0.3, 0.25, 0.32], 8)
	for i in 5:
		var angle := TAU * i / 5.0 + 0.3
		MeshKit.tube(leg, [Vector3(0.12, -0.55, -0.05), Vector3(0.12 + cos(angle) * 0.36, -0.64, sin(angle) * 0.36), Vector3(0.12 + cos(angle) * 0.62, -0.78, sin(angle) * 0.62)], [0.14, 0.1, 0.02], 5)
	_meshes["leg"] = leg.commit()
	var arm := MeshKit.begin()
	MeshKit.tube(arm, [Vector3(-0.1, 0.05, 0), Vector3(0.45, 0.1, 0), Vector3(0.7, -0.6, -0.1), Vector3(0.75, -1.25, -0.35)], [0.24, 0.2, 0.17, 0.2], 8)
	for i in 4:
		var spread := (i - 1.5) * 0.22
		MeshKit.tube(arm, [Vector3(0.75, -1.15, -0.32), Vector3(0.75 + spread * 0.8, -1.5, -0.5), Vector3(0.72 + spread, -1.78, -0.42)], [0.1, 0.07, 0.01], 5)
	_meshes["arm"] = arm.commit()
