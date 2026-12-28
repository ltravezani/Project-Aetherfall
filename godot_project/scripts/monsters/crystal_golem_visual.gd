extends BuiltVisual
## Golem de Cristal: blocos de pedra gelada presos por aros de latão, com um núcleo que pulsa no peito.

const ICE := Color("#6fd0ff")

static var _meshes: Dictionary[String, ArrayMesh] = {}
static var _stone: StandardMaterial3D
static var _ice: StandardMaterial3D
static var _core_material: StandardMaterial3D

var _phase := randf() * TAU
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _core: MeshInstance3D


func _build() -> void:
	if _meshes.is_empty():
		_make_meshes()
	_part(_body, _meshes["torso"], _stone)
	_part(_body, _meshes["spikes"], _ice)
	_part(_body, _meshes["bands"], Steampunk.metal_material(Steampunk.BRASS))
	_core = _part(_body, _meshes["core"], _core_material, Transform3D(Basis(), Vector3(0, 1.72, -0.62)))
	_part(_body, _meshes["eyes"], _core_material)
	for side: float in [1.0, -1.0]:
		var leg := _joint(self, Vector3(side * 0.42, 0.85, 0.0))
		_part(leg, _meshes["leg"], _stone)
		_legs.append(leg)
		var arm := _joint(_body, Vector3(side * 0.98, 2.15, 0.0))
		var mirror := Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3.ZERO)
		_part(arm, _meshes["arm"], _stone, mirror)
		_part(arm, _meshes["fist"], _ice, mirror)
		_arms.append(arm)


func _process(delta: float) -> void:
	_phase += delta * (2.3 * _speed if _speed > 0.2 else 1.2)
	_core.scale = Vector3.ONE * (1.0 + sin(_phase * 1.6) * 0.12)
	if _busy:
		return
	var moving := clampf(_speed / 1.4, 0.0, 1.0)
	_body.rotation.z = sin(_phase) * lerpf(0.015, 0.08, moving)
	_body.position.y = sin(_phase * 0.8) * 0.02 + absf(cos(_phase)) * 0.08 * moving
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		_legs[i].rotation.x = sin(_phase) * 0.45 * side * moving
		_arms[i].rotation.x = -sin(_phase) * lerpf(0.04, 0.4, moving) * side


## Ergue os punhos de cristal antes de descer no chão.
func wind_up(duration: float) -> void:
	_busy = true
	var tween := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(_body, "rotation:x", 0.25, duration * 0.85)
	for arm in _arms:
		tween.tween_property(arm, "rotation:x", 2.8, duration * 0.85)


func strike() -> void:
	Sfx.play("impact", self, -6.0, 0.1)
	var tween := create_tween()
	tween.tween_property(_body, "rotation:x", -0.4, 0.1)
	for arm in _arms:
		tween.parallel().tween_property(arm, "rotation:x", 0.7, 0.1)
	tween.tween_callback(func() -> void: Vfx.shockwave(self, global_position - global_basis.z * 1.9, 2.5, ICE, 0.4))
	tween.tween_property(_body, "rotation:x", 0.0, 0.55).set_delay(0.25)
	for arm in _arms:
		tween.parallel().tween_property(arm, "rotation:x", 0.0, 0.55).set_delay(0.25)
	tween.tween_callback(func() -> void: _busy = false)


## Desmonta: cada parte cai para um lado e o núcleo se apaga.
func die() -> float:
	_busy = true
	Sfx.play("break", self, -4.0, 0.1)
	Vfx.shockwave(self, global_position, 2.6, ICE, 0.5)
	var tween := create_tween().set_parallel().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_core, "scale", Vector3.ONE * 0.01, 0.4)
	tween.tween_property(_body, "position:y", -1.0, 0.6)
	tween.tween_property(_body, "rotation:x", -0.7, 0.6)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		tween.tween_property(_arms[i], "position", Vector3(side * 1.6, 1.4, -0.4), 0.5)
		tween.tween_property(_arms[i], "rotation:z", side * 1.3, 0.5)
		tween.tween_property(_legs[i], "rotation:x", side * 1.2, 0.5)
	tween.chain().tween_property(self, "position:y", position.y - 1.6, 1.0).set_delay(1.0)
	return 2.8


static func _make_meshes() -> void:
	_stone = Surface.stone(Color("#6f7888"), 1.6)
	_ice = MeshKit.matte(Color("#8fd8ff"), 0.4)
	_core_material = MeshKit.matte(ICE, 1.8)
	var torso := MeshKit.begin()
	MeshKit.lathe(torso, [Vector2(0.0, 0.8), Vector2(0.5, 0.85), Vector2(0.62, 1.15), Vector2(0.95, 1.75), Vector2(1.02, 2.15), Vector2(0.72, 2.5), Vector2(0.0, 2.6)], 7)
	MeshKit.lathe(torso, [Vector2(0.0, 2.38), Vector2(0.34, 2.45), Vector2(0.4, 2.75), Vector2(0.24, 3.02), Vector2(0.0, 3.06)], 6, Color(1.2, 1.2, 1.2), Vector3(0, 0, -0.3))
	_meshes["torso"] = torso.commit()
	var spikes := MeshKit.begin()
	for i in 9:
		var angle := PI * i / 8.0
		var out := Vector3(cos(angle), 0, sin(angle))
		MeshKit.crystal(spikes, out * 0.62 + Vector3.UP * (2.15 + (i % 2) * 0.2), (out * 0.6 + Vector3.UP).normalized(), 1.0 + 0.45 * (i % 3), 0.17, Color.WHITE)
	for x: float in [-0.2, 0.0, 0.2]:
		MeshKit.crystal(spikes, Vector3(x, 2.95, -0.25), Vector3(x * 1.4, 1, 0.1).normalized(), 0.55 if x == 0.0 else 0.4, 0.09, Color.WHITE)
	_meshes["spikes"] = spikes.commit()
	var bands := MeshKit.begin()
	MeshKit.lathe(bands, [Vector2(0.64, 1.1), Vector2(0.76, 1.12), Vector2(0.82, 1.28), Vector2(0.7, 1.3)], 14)
	for i in 12:
		var angle := TAU * i / 12.0
		var next := TAU * (i + 1) / 12.0
		MeshKit.tube(bands, [Vector3(cos(angle) * 0.36, 1.72 + sin(angle) * 0.36, -0.88), Vector3(cos(next) * 0.36, 1.72 + sin(next) * 0.36, -0.88)], [0.06, 0.06], 5)
	_meshes["bands"] = bands.commit()
	var core := MeshKit.begin()
	MeshKit.lathe(core, [Vector2(0.0, -0.32), Vector2(0.3, 0.0), Vector2(0.0, 0.32)], 6, Color.WHITE, Vector3(0, 0, -0.18))
	_meshes["core"] = core.commit()
	var eyes := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		MeshKit.box(eyes, Transform3D(Basis(Vector3.BACK, side * 0.25), Vector3(side * 0.14, 2.78, -0.64)), Vector3(0.15, 0.06, 0.08))
	_meshes["eyes"] = eyes.commit()
	var leg := MeshKit.begin()
	MeshKit.lathe(leg, [Vector2(0.0, -0.86), Vector2(0.42, -0.85), Vector2(0.36, -0.5), Vector2(0.24, -0.3), Vector2(0.32, 0.05), Vector2(0.0, 0.2)], 6)
	_meshes["leg"] = leg.commit()
	var arm := MeshKit.begin()
	MeshKit.lathe(arm, [Vector2(0.0, -0.35), Vector2(0.36, -0.15), Vector2(0.42, 0.15), Vector2(0.0, 0.42)], 6)
	MeshKit.tube(arm, [Vector3(0.1, -0.2, 0), Vector3(0.22, -0.75, 0), Vector3(0.18, -1.2, -0.12)], [0.2, 0.17, 0.3], 7)
	_meshes["arm"] = arm.commit()
	var fist := MeshKit.begin()
	for i in 6:
		var angle := TAU * i / 6.0
		MeshKit.crystal(fist, Vector3(0.18, -1.15, -0.12), Vector3(cos(angle) * 0.55, -1.0, sin(angle) * 0.55).normalized(), 0.62 + 0.12 * (i % 2), 0.17, Color.WHITE)
	_meshes["fist"] = fist.commit()
