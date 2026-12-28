extends BeastVisual
## Othrael, o Cervo Oco: o velho guardião do bosque, de casca prateada e peito aberto, com a noite dentro.

const HOLLOW := Color("#9a6cff")

var _light: OmniLight3D
var _flowers: MeshInstance3D


func _build() -> void:
	leg_height = 1.75
	stride_angle = 0.45
	lunge = 1.1
	var shelf := MeshKit.shelf("othrael")
	if shelf.is_empty():
		_make_meshes(shelf)
	var bark := ElfKit.bark()
	var glow := MeshKit.matte(HOLLOW, 1.7)
	_part(_body, shelf["body"], bark)
	_part(_body, shelf["ribs"], ElfKit.bark(true))
	_part(_body, shelf["hollow"], glow)
	_part(_body, shelf["moss"], ElfKit.leaf())
	_head = _joint(_body, Vector3(0, 2.35, -0.95))
	_part(_head, shelf["head"], bark)
	_part(_head, shelf["antlers"], ElfKit.bark())
	_part(_head, shelf["gems"], glow)
	_flowers = _part(_head, shelf["flowers"], ElfKit.leaf())
	_tail = _joint(_body, Vector3(0, 2.05, 1.05))
	_part(_tail, shelf["tail"], ElfKit.leaf())
	_add_legs(Vector3(0.34, 1.75, -0.72), 1.5, shelf["thigh"], shelf["shin"], Vector3(0, -0.85, 0.12), bark)
	_light = OmniLight3D.new()
	_light.light_color = HOLLOW
	_light.light_energy = 1.6
	_light.omni_range = 8.0
	_light.position.y = 2.0
	add_child(_light)
	Steampunk.add_halo(_body, Vector3(0, 1.95, 0), HOLLOW, 3.2)


func set_phase(phase: int) -> void:
	_light.light_energy = 1.6 + 0.9 * phase


## Empina e bate as patas no chão.
func cast(duration: float) -> void:
	_busy = true
	var tween := create_tween()
	tween.tween_property(_body, "rotation:x", 0.38, duration * 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	for i in 2:
		tween.parallel().tween_property(_hips[i], "rotation:x", 1.0, duration * 0.5)
		tween.parallel().tween_property(_knees[i], "rotation:x", -1.2, duration * 0.5)
	tween.tween_property(_body, "rotation:x", 0.0, duration * 0.3).set_ease(Tween.EASE_IN)
	for i in 2:
		tween.parallel().tween_property(_hips[i], "rotation:x", 0.0, duration * 0.3)
		tween.parallel().tween_property(_knees[i], "rotation:x", 0.0, duration * 0.3)
	tween.tween_callback(func() -> void: _busy = false)


## Cabeça baixa, raspando o chão, antes da arrancada.
func aim(duration: float) -> void:
	_busy = true
	create_tween().tween_property(_head, "rotation:x", -0.75, duration * 0.6)
	create_tween().tween_callback(func() -> void: _busy = false).set_delay(duration)


## A noite sai pelo peito, e o cervo se deita, branco outra vez.
func die() -> float:
	_busy = true
	SkillFx.burst(self, global_position + Vector3.UP * 2.0, "smoke", HOLLOW, 18, 2.0)
	SkillFx.burst(self, global_position + Vector3.UP * 2.4, "leaf", Color("#fff4ee"), 24, 2.0)
	var tween := create_tween()
	tween.tween_property(_body, "position:y", -1.15, 1.2).set_ease(Tween.EASE_IN_OUT)
	for i in 4:
		tween.parallel().tween_property(_hips[i], "rotation:x", 1.3 if i < 2 else -1.2, 1.2)
		tween.parallel().tween_property(_knees[i], "rotation:x", -2.2 if i < 2 else 2.2, 1.2)
	tween.parallel().tween_property(_head, "rotation:x", -0.7, 1.4)
	tween.parallel().tween_property(_light, "light_energy", 0.0, 1.0)
	tween.tween_property(self, "scale", scale * 0.05, 0.6).set_delay(1.4)
	return 3.6


static func _make_meshes(shelf: Dictionary) -> void:
	var body := MeshKit.begin()
	MeshKit.tube(body, [Vector3(0, 2.0, -1.0), Vector3(0, 2.02, -0.72), Vector3(0, 2.0, -0.4)], [0.12, 0.42, 0.34], 11)
	MeshKit.tube(body, [Vector3(0, 1.98, 0.45), Vector3(0, 1.98, 0.8), Vector3(0, 2.0, 1.12)], [0.3, 0.42, 0.08], 11)
	ElfKit.braid(body, ElfKit.curve([Vector3(0, 2.32, -0.8), Vector3(0, 2.36, -0.2), Vector3(0, 2.34, 0.4), Vector3(0, 2.3, 0.95)], 4), 0.14, 3, 6.0, 0.9)
	ElfKit.braid(body, ElfKit.curve([Vector3(0, 1.72, -0.7), Vector3(0, 1.6, 0.0), Vector3(0, 1.72, 0.8)], 4), 0.11, 2, 4.0, 1.0)
	shelf["body"] = body.commit()
	var ribs := MeshKit.begin()
	for i in 6:
		var z := lerpf(-0.38, 0.45, i / 5.0)
		for side: float in [-1.0, 1.0]:
			MeshKit.tube(ribs, [Vector3(side * 0.06, 2.34, z), Vector3(side * 0.37, 2.16, z + 0.03), Vector3(side * 0.38, 1.88, z + 0.02), Vector3(side * 0.1, 1.64, z - 0.02)], [0.05, 0.055, 0.045, 0.02], 6)
	shelf["ribs"] = ribs.commit()
	var hollow := MeshKit.begin()
	ElfKit.gem(hollow, Vector3(0, 1.96, 0.03), 0.5, 0.17)
	for i in 5:
		var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 5.0)
		ElfKit.gem(hollow, Vector3(0, 1.95 + 0.1 * sin(i * 2.0), 0.03) + way * 0.22, 0.16, 0.04)
	shelf["hollow"] = hollow.commit()
	var moss := MeshKit.begin()
	for i in 46:
		var z := lerpf(-0.95, 1.0, fmod(i * 0.618, 1.0))
		var side := sin(i * 2.4)
		ElfKit.blade(moss, Vector3(side * 0.24, 2.4 - absf(side) * 0.08, z), Vector3(side, -0.5, 0.35).normalized(), Vector3(side * 0.5, 1, 0).normalized(), 0.4, 0.15, [Color("#7c9a72"), Color("#c4ccb4"), Color("#5c7a68")][i % 3], 0.2)
	shelf["moss"] = moss.commit()
	var head := MeshKit.begin()
	MeshKit.tube(head, [Vector3(0, -0.5, 0.25), Vector3(0, 0.0, 0.02), Vector3(0, 0.42, -0.22), Vector3(0, 0.58, -0.32)], [0.34, 0.24, 0.17, 0.14], 10)
	MeshKit.tube(head, [Vector3(0, 0.7, -0.2), Vector3(0, 0.68, -0.36), Vector3(0, 0.6, -0.6), Vector3(0, 0.46, -0.94), Vector3(0, 0.42, -1.04)], [0.05, 0.17, 0.15, 0.085, 0.02], 9)
	for side: float in [-1.0, 1.0]:
		MeshKit.tube(head, [Vector3(side * 0.13, 0.68, -0.28), Vector3(side * 0.3, 0.72, -0.2), Vector3(side * 0.46, 0.68, -0.14)], [0.04, 0.07, 0.004], 6)
		for i in 5:
			MeshKit.tube(head, [Vector3(side * 0.1, -0.35 + i * 0.13, -0.05 - i * 0.06), Vector3(side * 0.12, -0.55 + i * 0.13, -0.24 - i * 0.05), Vector3(side * 0.06, -0.78 + i * 0.13, -0.26 - i * 0.05)], [0.035, 0.028, 0.002], 5)
	shelf["head"] = head.commit()
	var antlers := MeshKit.begin()
	var gems := MeshKit.begin()
	var flowers := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		var main := ElfKit.curve([Vector3(side * 0.09, 0.74, -0.3), Vector3(side * 0.42, 1.12, -0.12), Vector3(side * 0.88, 1.5, -0.2), Vector3(side * 1.0, 2.1, -0.42), Vector3(side * 0.72, 2.55, -0.62)], 5)
		ElfKit.braid(antlers, main, 0.085, 2, 9.0, 0.3)
		for i in 6:
			var from := main[4 + i * 3 - (1 if i > 4 else 0)]
			var way := Vector3(side * (0.35 - 0.16 * i), 0.8, -0.75 + 0.22 * (i % 3)).normalized()
			var length := 0.62 - 0.05 * i
			MeshKit.tube(antlers, [from, from + way * length * 0.55 + Vector3(0, -0.04, 0), from + way * length], [0.05, 0.034, 0.003], 6)
			ElfKit.gem(gems, from + way * (length + 0.04), 0.15, 0.03)
			ElfKit.flower(flowers, from + Vector3(0, 0.05, -0.05), (Vector3.UP + Vector3(side * 0.3, 0, -0.6)).normalized(), 0.3, Color("#fff4ee") if i % 2 == 0 else Color("#d8c4ff"), 6)
	for side: float in [-1.0, 1.0]:
		MeshKit.lathe(gems, [Vector2(0, -0.04), Vector2(0.042, 0), Vector2(0, 0.04)], 7, Color.WHITE, Vector3(side * 0.14, 0.66, -0.52))
	shelf["antlers"] = antlers.commit()
	shelf["gems"] = gems.commit()
	shelf["flowers"] = flowers.commit()
	var tail := MeshKit.begin()
	for i in 7:
		ElfKit.blade(tail, Vector3.ZERO, Vector3((i - 3) * 0.12, -1.0, 0.45).normalized(), Vector3(0, 0.4, 1).normalized(), 0.6 + 0.08 * (i % 3), 0.13, Color("#c4ccb4").darkened(0.08 * (i % 3)), 0.0)
	shelf["tail"] = tail.commit()
	var thigh := MeshKit.begin()
	MeshKit.tube(thigh, [Vector3(0, 0.25, 0), Vector3(0, 0.0, 0), Vector3(0, -0.5, 0.05), Vector3(0, -0.85, 0.12)], [0.12, 0.23, 0.12, 0.085], 8)
	shelf["thigh"] = thigh.commit()
	var shin := MeshKit.begin()
	MeshKit.tube(shin, [Vector3(0, 0.03, 0), Vector3(0, -0.4, -0.06), Vector3(0, -0.74, -0.08)], [0.085, 0.058, 0.07], 7)
	MeshKit.lathe(shin, [Vector2(0.13, -0.9), Vector2(0.115, -0.8), Vector2(0.06, -0.7)], 8, Color(0.5, 0.45, 0.5), Vector3(0, 0, -0.08))
	for i in 3:
		var angle := TAU * i / 3.0
		MeshKit.tube(shin, [Vector3(0, -0.25, -0.04), Vector3(cos(angle) * 0.1, -0.5, sin(angle) * 0.1 - 0.06), Vector3(cos(angle) * 0.06, -0.72, sin(angle) * 0.06 - 0.08)], [0.02, 0.022, 0.003], 4)
	shelf["shin"] = shin.commit()
