class_name OthraelBoss
extends BossMonster
## Othrael, o Cervo Oco. Baixa os galhos, risca o chão e atravessa a clareira; depois faz brotar flores pálidas que o
## curam até alguém pisar nelas; no fim levanta raízes em anel e arranca três vezes seguidas.

const NIGHT := Color(0.66, 0.46, 1.0, 0.95)
const LANE_WIDTH := 3.4
const LANE_LENGTH := 26.0
const AIM_TIME := 1.05
const RUN_TIME := 0.42
const FLOWERS := 5
const FLOWER_REACH := 1.5
## Parte da vida devolvida por segundo por flor aberta.
const FLOWER_HEAL := 0.0016
const RING_WARNING := 1.4
const MARKS := "othrael_marks"

var flowers: Array[Node3D] = []

var _rings: HazardRings
var _turn := 0
var _until_flowers := 0.0
var _run_left := 0.0
var _run_from := Vector3.ZERO
var _run_to := Vector3.ZERO
var _has_hit := false


func _ready() -> void:
	super()
	arena_radius = 32.0
	tone = NIGHT
	element = "noite"
	blast_effect = "coluna"
	is_fire = false
	_rings = HazardRings.create(self, 32.0, Color("#5a34b0"), Color("#eadcff"))


func _use_special() -> void:
	_turn += 1
	if phase > 0 and _until_flowers <= 0.0 and flowers.is_empty():
		_bloom()
	elif phase == 2 and _turn % 2 == 0:
		_visual.cast(1.0)
		_rings.start_series(global_position, _player.global_position, 3, 1.35, RING_WARNING, 8.5)
		_busy_left = RING_WARNING
		_special_left = 5.6
	elif _turn % 3 == 0:
		_visual.cast(0.9)
		for i in 4:
			_after(0.2 + i * 0.45, func() -> void: _blast(_player.global_position, 2.8, 0.9, 0.8))
		_busy_left = 1.0
		_special_left = 3.8
	else:
		var times := 3 if phase == 2 else 1 + phase
		for i in times:
			_after(i * (AIM_TIME + RUN_TIME + 0.35), _charge)
		_busy_left = times * (AIM_TIME + RUN_TIME + 0.35)
		_special_left = _busy_left + 2.6


## Risca a faixa no chão, na direção do herói, e parte.
func _charge() -> void:
	var way := (_player.global_position - global_position) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.5 else -global_basis.z
	var yaw := atan2(-way.x, -way.z)
	rotation.y = yaw
	_visual.aim(AIM_TIME)
	Sfx.play("roar", self, -8.0, 0.2)
	var lane := beam(LANE_WIDTH, LANE_LENGTH, Color("#5a34b0"), Color("#eadcff"))
	lane.top_level = true
	lane.add_to_group(MARKS)
	add_child(lane)
	lane.global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position + Vector3.UP * 0.11)
	lane.create_tween().tween_method(func(value: float) -> void: lane.set_instance_shader_parameter("power", value), 0.1, 0.7, AIM_TIME)
	_after(AIM_TIME, func() -> void:
		lane.queue_free()
		_run_from = global_position
		# Nunca para fora da clareira.
		var offset := (global_position + way * LANE_LENGTH - _center()) * Vector3(1, 0, 1)
		_run_to = _center() + offset.limit_length(arena_radius - 6.0)
		_run_left = RUN_TIME
		_has_hit = false
		Sfx.play("dash", self, 0.0))


func _update_hazards(_from_center: float, delta: float) -> void:
	_until_flowers -= delta
	if _rings.update(delta, _player.global_position):
		_hurt(0.9)
	if _run_left > 0.0:
		_run_left -= delta
		var t := clampf(1.0 - _run_left / RUN_TIME, 0.0, 1.0)
		var at := _run_from.lerp(_run_to, smoothstep(0.0, 1.0, t))
		global_position = Vector3(at.x, global_position.y, at.z)
		SkillFx.burst(self, global_position + Vector3.UP * 0.3, "dust", Color(0.5, 0.42, 0.6, 0.6), 3)
		if not _has_hit and _flat(_player.global_position - global_position) < LANE_WIDTH / 2.0 + 0.5:
			_has_hit = _hurt(1.15)
		if _run_left <= 0.0:
			reset_physics_interpolation()
			_player.camera_rig.shake(0.25)
			Vfx.shockwave(self, global_position, 4.0, tone, 0.35)
	_update_flowers(delta)


# --- Flores Pálidas --------------------------------------------------------------------------


func _bloom() -> void:
	_visual.cast(1.1)
	_busy_left = 1.2
	_special_left = 3.2
	_until_flowers = 26.0
	Sfx.play("bloom", self, -4.0)
	var turn := randf() * TAU
	for i in FLOWERS:
		var way := Vector3.BACK.rotated(Vector3.UP, turn + TAU * i / FLOWERS)
		var flower := _make_flower()
		flower.top_level = true
		add_child(flower)
		flower.global_position = _center() + way * (12.0 + 4.0 * (i % 2)) + Vector3.UP * 0.02
		flower.scale = Vector3.ONE * 0.05
		flower.create_tween().tween_property(flower, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		flowers.append(flower)


func _update_flowers(delta: float) -> void:
	for flower in flowers.duplicate():
		if _flat(_player.global_position - flower.global_position) < FLOWER_REACH:
			flowers.erase(flower)
			Sfx.play("crystal", flower, -6.0, 0.2)
			SkillFx.burst(self, flower.global_position + Vector3.UP * 0.5, "leaf", Color("#fff4ee"), 14, 1.2)
			flower.queue_free()
	if flowers.is_empty():
		return
	health.current = minf(health.maximum, health.current + health.maximum * FLOWER_HEAL * flowers.size() * delta)
	if Engine.get_physics_frames() % 40 == 0:
		health.changed.emit(health.current, health.maximum)
		for flower in flowers:
			SkillFx.burst(self, flower.global_position + Vector3.UP * 0.8, "star", ElfKit.DEW, 3)


func _make_flower() -> Node3D:
	var shelf := MeshKit.shelf("othrael_flower")
	if shelf.is_empty():
		var tool := MeshKit.begin()
		MeshKit.tube(tool, [Vector3(0, -0.1, 0), Vector3(0.05, 0.4, 0), Vector3(0, 0.85, 0)], [0.09, 0.06, 0.05], 6, Color("#7c9a72"))
		ElfKit.flower(tool, Vector3(0, 0.85, 0), Vector3.UP, 1.7, Color("#fff4ee"), 8, Color("#c8a0ff"))
		for i in 6:
			var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 6.0)
			ElfKit.blade(tool, way * 0.1, (way + Vector3.UP * 0.35).normalized(), Vector3.UP, 0.9, 0.3, Color("#7c9a72"))
		shelf["mesh"] = tool.commit()
	var flower := Node3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = shelf["mesh"]
	mesh.material_override = ElfKit.leaf()
	flower.add_child(mesh)
	Steampunk.add_halo(flower, Vector3(0, 0.9, 0), Color("#c8a0ff"), 2.4)
	return flower


# --- Andamento -------------------------------------------------------------------------------


func _engage() -> void:
	_until_flowers = 0.0
	super()


func _start_phase(next: int) -> void:
	_pending.clear()
	_run_left = 0.0
	get_tree().call_group(MARKS, "queue_free")
	_turn = 0
	super(next)


func _clear_hazards() -> void:
	super()
	_rings.clear()
	_run_left = 0.0
	for flower in flowers:
		flower.queue_free()
	flowers.clear()
	get_tree().call_group(MARKS, "queue_free")
	_turn = 0
