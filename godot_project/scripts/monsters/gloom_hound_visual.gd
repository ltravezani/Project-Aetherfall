extends BeastVisual
## Cão de Breu: raízes trançadas em forma de cão, com espinhos de vidro nas costas e luar nos olhos.

const LIGHT := Color("#9a7cff")


func _build() -> void:
	leg_height = 0.6
	stride_angle = 0.8
	lunge = 0.75
	var shelf := MeshKit.shelf("gloom_hound")
	if shelf.is_empty():
		_make_meshes(shelf)
	var root := ElfKit.bark(true)
	var glass := Surface.polished(Color("#5a4c88"))
	var glow := MeshKit.matte(LIGHT, 2.0)
	_part(_body, shelf["body"], root)
	_part(_body, shelf["spines"], glass)
	_part(_body, shelf["heart"], MeshKit.matte(LIGHT, 1.1))
	_head = _joint(_body, Vector3(0, 0.92, -0.5))
	_part(_head, shelf["head"], root)
	_part(_head, shelf["teeth"], glass)
	_part(_head, shelf["eyes"], glow)
	_tail = _joint(_body, Vector3(0, 0.86, 0.52))
	_part(_tail, shelf["tail"], root)
	_add_legs(Vector3(0.17, 0.66, -0.36), 0.78, shelf["thigh"], shelf["shin"], Vector3(0, -0.3, 0.05), root)


static func _make_meshes(shelf: Dictionary) -> void:
	var body := MeshKit.begin()
	# Fios trançados que deixam ver a luz de dentro.
	for i in 9:
		var turn := TAU * i / 9.0
		var line := PackedVector3Array()
		var radii := PackedFloat32Array()
		for k in 8:
			var t := k / 7.0
			var wide := 0.1 + 0.15 * sin(clampf(t * 1.15, 0.0, 1.0) * PI) + 0.05 * (1.0 - t)
			var way := Vector2.from_angle(turn + t * 1.5)
			line.append(Vector3(way.x * wide, 0.8 + way.y * wide * 1.1 + 0.06 * (1.0 - t), lerpf(-0.56, 0.54, t)))
			radii.append(0.045 if k > 0 and k < 7 else 0.02)
		MeshKit.tube(body, line, radii, 5, Color.WHITE.darkened(0.08 * (i % 3)))
	shelf["body"] = body.commit()
	var heart := MeshKit.begin()
	MeshKit.tube(heart, [Vector3(0, 0.82, -0.42), Vector3(0, 0.8, -0.1), Vector3(0, 0.78, 0.4)], [0.02, 0.11, 0.02], 7)
	shelf["heart"] = heart.commit()
	var spines := MeshKit.begin()
	for i in 7:
		var t := i / 6.0
		for side: float in ([0.0] if i % 2 == 0 else [-1.0, 1.0]):
			MeshKit.crystal(spines, Vector3(side * 0.08, 1.0 - 0.06 * t, lerpf(-0.42, 0.36, t)), Vector3(side * 0.5, 1.0, 0.55).normalized(), 0.36 - absf(t - 0.35) * 0.3, 0.042, Color.WHITE)
	shelf["spines"] = spines.commit()
	var head := MeshKit.begin()
	MeshKit.tube(head, [Vector3(0, -0.1, 0.14), Vector3(0, 0.04, -0.06), Vector3(0, 0.1, -0.18)], [0.12, 0.1, 0.09], 7)
	MeshKit.tube(head, [Vector3(0, 0.13, -0.06), Vector3(0, 0.13, -0.16), Vector3(0, 0.1, -0.32), Vector3(0, 0.06, -0.54), Vector3(0, 0.05, -0.6)], [0.05, 0.12, 0.1, 0.05, 0.01], 8)
	MeshKit.tube(head, [Vector3(0, 0.02, -0.16), Vector3(0, -0.05, -0.34), Vector3(0, -0.06, -0.5)], [0.07, 0.045, 0.012], 6, Color(0.8, 0.8, 0.8))
	for side: float in [-1.0, 1.0]:
		MeshKit.tube(head, [Vector3(side * 0.08, 0.2, -0.12), Vector3(side * 0.13, 0.3, 0.02), Vector3(side * 0.16, 0.36, 0.16)], [0.045, 0.03, 0.002], 5)
	shelf["head"] = head.commit()
	var teeth := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		for i in 3:
			MeshKit.crystal(teeth, Vector3(side * (0.05 - i * 0.006), 0.05, -0.36 - i * 0.07), Vector3(side * 0.12, -1, 0).normalized(), 0.09, 0.013, Color.WHITE)
	shelf["teeth"] = teeth.commit()
	var eyes := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		MeshKit.tube(eyes, [Vector3(side * 0.045, 0.155, -0.33), Vector3(side * 0.085, 0.18, -0.26), Vector3(side * 0.105, 0.21, -0.17)], [0.006, 0.022, 0.002], 5)
	shelf["eyes"] = eyes.commit()
	var tail := MeshKit.begin()
	for i in 3:
		MeshKit.tube(tail, [Vector3.ZERO, Vector3((i - 1) * 0.05, 0.1, 0.24), Vector3((i - 1) * 0.12, 0.05 + 0.08 * i, 0.55)], [0.045, 0.03, 0.002], 5)
	shelf["tail"] = tail.commit()
	var thigh := MeshKit.begin()
	MeshKit.tube(thigh, [Vector3(0, 0.12, 0), Vector3(0, -0.02, 0.0), Vector3(0, -0.3, 0.05)], [0.05, 0.095, 0.05], 6)
	shelf["thigh"] = thigh.commit()
	var shin := MeshKit.begin()
	MeshKit.tube(shin, [Vector3.ZERO, Vector3(0, -0.2, -0.03), Vector3(0, -0.34, -0.02)], [0.05, 0.034, 0.04], 6)
	for i in 3:
		MeshKit.tube(shin, [Vector3(0, -0.32, -0.02), Vector3((i - 1) * 0.05, -0.355, -0.14)], [0.032, 0.004], 5)
	shelf["shin"] = shin.commit()
