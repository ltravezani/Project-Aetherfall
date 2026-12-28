class_name CastellanBoss
extends BossMonster
## Morvane, o Castelão de Pedra. Chaves enormes caem em três faixas do salão, e uma sempre fica livre; depois ele acorda
## duas estátuas; no fim, paredes de lanças cruzam o salão, cada uma com uma passagem.

const STONE := Color(0.56, 0.86, 1.0, 0.95)
const LOW := Color("#2c6a9c")
const HIGH := Color("#e2f6ff")
const KEY_DELAY := 1.25
const SPEAR_WARNING := 1.3
const SPEAR_SPEED := 9.0
const SPEAR_GAP := 5.0
const MARKS := "morvane_marks"

## Meia largura e meio comprimento do salão. Quem põe é o mapa.
var hall := Vector2(21.0, 17.0)

var _turn := 0
var _until_guard := 0.0
## Paredes de lanças: {node, z, way, gap, wait, has_hit}.
var _walls: Array[Dictionary] = []


func _ready() -> void:
	super()
	arena_radius = 25.0
	tone = STONE
	element = "gelo"
	blast_effect = "agua"
	is_fire = false


func _use_special() -> void:
	_turn += 1
	if phase > 0 and _until_guard <= 0.0:
		_until_guard = 34.0
		_visual.cast(1.2)
		for side: float in [-1.0, 1.0]:
			_call_helper("living_statue", _center() + Vector3(side * (hall.x - 5.0), 0, -6.0), 2)
		Sfx.play("rumble", self, 0.0)
		_busy_left = 1.3
		_special_left = 2.8
	elif phase == 2 and _turn % 2 == 0:
		_visual.cast(1.0)
		for i in 3:
			_send_wall(i * 1.7, 1.0 if i % 2 == 0 else -1.0)
		_busy_left = 1.2
		_special_left = 8.4
	else:
		_drop_keys()


## Três faixas de norte a sul: duas são atingidas, e a livre muda a cada vez.
func _drop_keys() -> void:
	_visual.cast(1.0)
	_busy_left = KEY_DELAY
	var free := randi() % 3
	for round_index in (1 if phase == 0 else 2):
		var spared := (free + round_index) % 3
		_after(round_index * 1.9, func() -> void:
			for lane in 3:
				if lane != spared:
					_strike_lane(lane))
	_special_left = 5.0 if phase == 0 else 6.4


func _strike_lane(lane: int) -> void:
	var width := hall.x * 2.0 / 3.0
	var x := _center().x + (lane - 1) * width
	var warning := beam(width - 0.5, hall.y * 2.0, LOW, HIGH)
	warning.top_level = true
	warning.add_to_group(MARKS)
	add_child(warning)
	warning.global_position = Vector3(x, _center().y + 0.12, _center().z + hall.y)
	warning.create_tween().tween_method(func(value: float) -> void: warning.set_instance_shader_parameter("power", value), 0.08, 0.55, KEY_DELAY)
	for i in 3:
		_fall_key(Vector3(x + randf_range(-2.0, 2.0), _center().y, _center().z + (i - 1) * hall.y * 0.62))
	_after(KEY_DELAY, func() -> void:
		warning.queue_free()
		Sfx.play("anvil", self, 2.0, 0.1)
		_player.camera_rig.shake(0.22)
		if absf(_player.global_position.x - x) < width / 2.0 - 0.3:
			_hurt(1.0))


## A chave cai de ponta, finca no chão e se desfaz.
func _fall_key(at: Vector3) -> void:
	var shelf := MeshKit.shelf("morvane_key")
	if shelf.is_empty():
		var tool := MeshKit.begin()
		MeshKit.tube(tool, [Vector3(0, 0, 0), Vector3(0, 3.4, 0)], [0.16, 0.16], 8)
		MeshKit.hoop(tool, Vector3(0, 4.05, 0), 0.62, 0.15)
		for step: Array in [[0.3, 1.1], [0.85, 0.7]]:
			MeshKit.box(tool, Transform3D(Basis.IDENTITY, Vector3(float(step[1]) / 2.0, step[0], 0)), Vector3(step[1], 0.34, 0.24))
		shelf["key"] = tool.commit()
	var key := MeshInstance3D.new()
	key.mesh = shelf["key"]
	key.material_override = ElfKit.gold()
	key.add_to_group(MARKS)
	get_parent().add_child(key)
	key.global_position = at + Vector3.UP * 16.0
	key.rotation = Vector3(randf_range(-0.2, 0.2), randf() * TAU, randf_range(-0.2, 0.2))
	key.hide()
	var tween := key.create_tween()
	tween.tween_interval(KEY_DELAY - 0.35)
	tween.tween_callback(key.show)
	tween.tween_property(key, "global_position", at + Vector3.DOWN * 0.3, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(func() -> void: SkillFx.dust_ring(key, at, 1.6, 10))
	tween.tween_interval(0.7)
	tween.tween_property(key, "global_position", at + Vector3.DOWN * 5.0, 0.5).set_ease(Tween.EASE_IN)
	tween.tween_callback(key.queue_free)


# --- Portas Fechadas -------------------------------------------------------------------------


## Parede de lanças que cruza o salão de uma ponta à outra. "way" 1 vai para o sul.
func _send_wall(wait: float, way: float) -> void:
	var gap := randf_range(-hall.x + SPEAR_GAP, hall.x - SPEAR_GAP)
	var wall := Node3D.new()
	wall.add_to_group(MARKS)
	var shafts := MeshKit.begin()
	var tips := MeshKit.begin()
	var x := -hall.x + 0.5
	while x < hall.x:
		if absf(x - gap) > SPEAR_GAP / 2.0:
			MeshKit.tube(shafts, [Vector3(x, 0, 0), Vector3(x, 1.7, 0)], [0.07, 0.06], 5)
			MeshKit.crystal(tips, Vector3(x, 1.6, 0), Vector3.UP, 0.8, 0.13, Color.WHITE)
		x += 0.85
	MeshKit.instance(wall, shafts, ElfKit.stone())
	MeshKit.instance(wall, tips, MeshKit.matte(Color("#8fd8ff"), 1.4))
	get_parent().add_child(wall)
	wall.global_position = Vector3(_center().x, _center().y - 2.6, _center().z - way * hall.y)
	# A passagem aparece no chão antes de a parede andar.
	var path := beam(SPEAR_GAP, hall.y * 2.0, Color("#1f7a5c"), Color("#c8ffe8"))
	path.top_level = true
	path.add_to_group(MARKS)
	add_child(path)
	path.global_position = Vector3(_center().x + gap, _center().y + 0.1 + _walls.size() * 0.012, _center().z + hall.y)
	path.set_instance_shader_parameter("power", 0.25)
	path.visible = wait <= 0.01
	_walls.append({"node": wall, "path": path, "z": -way * hall.y, "way": way, "gap": gap, "wait": wait + SPEAR_WARNING, "has_hit": false})


func _update_hazards(_from_center: float, delta: float) -> void:
	_until_guard -= delta
	for wall in _walls:
		var node: Node3D = wall["node"]
		wall["wait"] -= delta
		if wall["wait"] < SPEAR_WARNING:
			wall["path"].show()
			node.global_position.y = move_toward(node.global_position.y, _center().y, 3.2 * delta)
		if wall["wait"] > 0.0:
			continue
		wall["z"] += wall["way"] * SPEAR_SPEED * delta
		node.global_position.z = _center().z + wall["z"]
		var offset := _player.global_position - _center()
		if not wall["has_hit"] and absf(offset.z - wall["z"]) < 0.6 and absf(offset.x - wall["gap"]) > SPEAR_GAP / 2.0 and absf(offset.x) < hall.x:
			wall["has_hit"] = _hurt(1.0)
		if absf(wall["z"]) > hall.y:
			node.queue_free()
			wall["path"].queue_free()
			wall["wait"] = -99.0
	_walls = _walls.filter(func(wall: Dictionary) -> bool: return wall["wait"] > -98.0)


# --- Andamento -------------------------------------------------------------------------------


func _engage() -> void:
	_until_guard = 0.0
	super()


func _start_phase(next: int) -> void:
	_pending.clear()
	_clear_marks()
	_turn = 0
	super(next)


func _clear_hazards() -> void:
	super()
	_clear_marks()
	_turn = 0


func _clear_marks() -> void:
	_walls.clear()
	get_tree().call_group(MARKS, "queue_free")
