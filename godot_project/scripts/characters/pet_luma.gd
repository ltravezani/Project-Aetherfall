class_name PetLuma
extends Node3D
## Luma, a raposa etérea: acompanha o jogador e busca sozinha os itens que caem por perto.

const FOLLOW_OFFSET := Vector3(1.1, 0.0, 1.2)
const COLLECT_RADIUS := 11.0
const REACH := 0.7
const RUN_SPEED := 9.5
const WALK_DISTANCE := 0.4
const TELEPORT_DISTANCE := 24.0
const SIZE := 1.35
## Segundos parada até sentar.
const SIT_AFTER := 2.5

var target: LootDrop

var _player: Player
var _terrain: Terrain3D
var _speed := 0.0
var _phase := 0.0
var _time := 0.0
var _still := 0.0
var _sit := 0.0
var _hop := 0.0
## Esquerda da frente, esquerda de trás, direita da frente e direita de trás.
var _legs: Array[Node3D] = []
var _shins: Array[Node3D] = []
var _ears: Array[Node3D] = []
var _head: Node3D
var _eyes: Array[Node3D] = []
## Do corpo para a ponta.
var _tail: Array[Node3D] = []
var _body: Node3D


## Chame antes de adicionar à cena.
func setup(player: Player, terrain: Terrain3D) -> void:
	_player = player
	_terrain = terrain
	position = player.position + FOLLOW_OFFSET


func _ready() -> void:
	_build_model()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target) or not target.can_be_collected():
		target = _nearest_drop()
	var goal := _resting_point()
	if target != null:
		goal = target.global_position
	var offset := (goal - global_position) * Vector3(1, 0, 1)
	if (_player.global_position - global_position).length() > TELEPORT_DISTANCE:
		global_position = _resting_point()
		reset_physics_interpolation()
		return
	if target != null and offset.length() < REACH:
		target.collect()
		_hop = 1.0
		target = null
		return
	var wanted := 0.0
	if target != null:
		wanted = RUN_SPEED
	elif offset.length() > WALK_DISTANCE:
		wanted = minf(RUN_SPEED, offset.length() * 3.2)
	_speed = move_toward(_speed, wanted, 40.0 * delta)
	if offset.length() > 0.05 and _speed > 0.1:
		global_position += offset.normalized() * minf(_speed * delta, offset.length())
		rotation.y = lerp_angle(rotation.y, atan2(-offset.x, -offset.z), 1.0 - exp(-12.0 * delta))
	global_position.y = _terrain.data.get_height(global_position) if _terrain != null else 0.0
	_animate(delta)


func _resting_point() -> Vector3:
	return _player.global_position + FOLLOW_OFFSET.rotated(Vector3.UP, _player.model.rotation.y)


func _nearest_drop() -> LootDrop:
	var nearest: LootDrop = null
	var best := COLLECT_RADIUS
	for drop: LootDrop in get_tree().get_nodes_in_group("loot"):
		var distance := drop.global_position.distance_to(_player.global_position)
		if drop.can_be_collected() and drop.passes("luma_filter") and distance < best:
			best = distance
			nearest = drop
	return nearest


## Galope com o corpo ondulando; parada, ela respira, olha em volta, abana o rabo e senta. Pula ao pegar um item.
func _animate(delta: float) -> void:
	var run := clampf(_speed / 5.0, 0.0, 1.0)
	_phase = fposmod(_phase + delta * (2.2 + _speed * 2.1), TAU)
	_time += delta
	_still = 0.0 if _speed > 0.3 else _still + delta
	_sit = move_toward(_sit, 1.0 if _still > SIT_AFTER else 0.0, delta * 3.0)
	_hop = maxf(0.0, _hop - delta * 2.6)
	# As patas da frente vão juntas e as de trás respondem meio passo depois.
	for i in _legs.size():
		var is_back := i % 2 == 1
		var swing := sin(_phase + (PI if is_back else 0.0) + (0.45 if i > 1 else 0.0))
		_legs[i].rotation.x = swing * 1.05 * run - (0.95 if is_back else 0.42) * _sit
		_shins[i].rotation.x = maxf(0.0, -cos(_phase + (PI if is_back else 0.0))) * -1.1 * run + (1.5 * _sit if is_back else 0.0)
	var jump := sin(_hop * PI)
	_body.position.y = absf(sin(_phase)) * 0.12 * run + sin(_time * 2.4) * 0.008 + jump * 0.45 + 0.03 * _sit
	_body.rotation = Vector3(sin(_phase + 0.6) * 0.2 * run + 0.42 * _sit + jump * 0.35, 0.0, sin(_phase * 0.5) * 0.05 * run)
	_body.scale = Vector3(1.0, 1.0 + sin(_time * 2.4) * 0.018, 1.0 + sin(_phase) * 0.05 * run)
	var look := sin(_time * 0.7) * sin(_time * 0.31) * 0.8 * (1.0 - run)
	_head.rotation = Vector3(-_body.rotation.x * 0.8 + sin(_time * 1.3) * 0.05, look, sin(_time * 0.9) * 0.12 * (1.0 - run))
	for i in _ears.size():
		var side := -1.0 if i == 0 else 1.0
		var flick := maxf(0.0, sin(_time * 1.7 + i * 2.1) - 0.9) * 4.0
		_ears[i].rotation = Vector3(0.5 * run, 0.0, -side * (0.2 + flick))
	# Pisca de vez em quando, e fecha os olhos aos poucos quando descansa.
	var blink := 1.0 - smoothstep(0.985, 1.0, sin(_time * 1.15)) * 0.9
	for eye in _eyes:
		eye.scale.y = blink * (1.0 - 0.3 * _sit)
	# Cada gomo do rabo atrasa um pouco em relação ao anterior, como um chicote.
	var pace := 5.0 if _still < SIT_AFTER else 2.6
	for i in _tail.size():
		var lift: float = [0.35, -0.2, -0.28, -0.22][i]
		_tail[i].rotation = Vector3(
			lerpf(lift, [0.1, 0.02, -0.04, -0.06][i], run) + sin(_phase - i * 0.8) * 0.16 * run + sin(_time * 1.6 - i * 0.7) * 0.05 + (0.32 if i == 0 else 0.0) * _sit,
			sin(_time * pace - i * 0.75) * lerpf(0.24, 0.12, run) + (0.3 * _sit if i > 0 else 0.0), 0.0)


## As peças vêm de LumaShape; aqui elas viram juntas que se mexem, com coleira de latão e gema de éter.
func _build_model() -> void:
	var root := Node3D.new()
	root.scale = Vector3.ONE * SIZE
	add_child(root)
	_body = LumaShape.piece(root, LumaShape.body())
	_head = LumaShape.piece(_body, LumaShape.head(), Vector3(0, 0.6, -0.33))
	_add_face()
	for side: float in [-1.0, 1.0]:
		_ears.append(LumaShape.piece(_head, LumaShape.ear(), Vector3(side * 0.068, 0.085, 0.015)))
		for front: float in [-0.17, 0.2]:
			var leg := LumaShape.piece(_body, LumaShape.thigh(front > 0.0), Vector3(side * (0.062 if front > 0.0 else 0.058), 0.285, front))
			_legs.append(leg)
			_shins.append(LumaShape.piece(leg, LumaShape.shin(), Vector3(0, -0.13, 0)))
	var parent := _body
	var at := Vector3(0, 0.4, 0.29)
	for i in LumaShape.TAIL.size():
		parent = LumaShape.piece(parent, LumaShape.tail(i), at)
		at = Vector3(0, 0, LumaShape.TAIL[i][2])
		_tail.append(parent)
	_add_collar()
	_add_sparks(parent)


func _add_face() -> void:
	var dark := MeshKit.matte(Color("#0d1022"))
	var iris := MeshKit.matte(Color("#ffc04a"), 1.5)
	MonsterVisual.blob(_head, Vector3(0, -0.036, -0.232), Vector3(0.03, 0.024, 0.024), dark)
	for side: float in [-1.0, 1.0]:
		var eye := Node3D.new()
		eye.position = Vector3(side * 0.068, 0.034, -0.097)
		eye.rotation = Vector3(0.12, side * -0.62, side * 0.32)
		_head.add_child(eye)
		MonsterVisual.blob(eye, Vector3.ZERO, Vector3(0.052, 0.036, 0.022), dark)
		MonsterVisual.blob(eye, Vector3(0, 0.0, -0.005), Vector3(0.042, 0.03, 0.02), iris)
		MonsterVisual.blob(eye, Vector3(0, 0.0, -0.0105), Vector3(0.013, 0.026, 0.012), dark)
		_eyes.append(eye)
	var gem := MeshKit.begin()
	MeshKit.crystal(gem, Vector3(0, 0.055, -0.088), Vector3(0, 0.75, -0.35).normalized(), 0.05, 0.012, Color.WHITE)
	MeshKit.instance(_head, gem, MeshKit.matte(LumaShape.SPARK, 1.6))


func _add_collar() -> void:
	var collar := Node3D.new()
	collar.position = Vector3(0, 0.505, -0.277)
	collar.rotation.x = -0.42
	_body.add_child(collar)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.082
	torus.outer_radius = 0.108
	torus.rings = 24
	torus.ring_segments = 8
	ring.mesh = torus
	ring.material_override = Steampunk.metal_material(Steampunk.BRASS)
	collar.add_child(ring)
	var gear := MeshInstance3D.new()
	gear.mesh = Steampunk.gear_mesh(0.042, 10, 0.014)
	gear.material_override = Steampunk.metal_material(Steampunk.COPPER)
	gear.position = Vector3(0, -0.035, -0.118)
	gear.rotation.x = 0.42
	collar.add_child(gear)
	MonsterVisual.blob(gear, Vector3(0, 0, -0.008), Vector3(0.036, 0.036, 0.022), MeshKit.matte(LumaShape.SPARK, 1.8))


## Centelhas de éter que se soltam da ponta do rabo.
func _add_sparks(tip: Node3D) -> void:
	var sparks := GPUParticles3D.new()
	sparks.amount = 14
	sparks.lifetime = 1.3
	sparks.local_coords = false
	sparks.position = Vector3(0, 0, 0.12)
	sparks.visibility_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0)
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	motion.emission_sphere_radius = 0.1
	motion.direction = Vector3.UP
	motion.spread = 40.0
	motion.initial_velocity_min = 0.15
	motion.initial_velocity_max = 0.45
	motion.gravity = Vector3(0, 0.25, 0)
	motion.scale_min = 0.5
	motion.scale_max = 1.2
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0.2))
	fade.add_point(Vector2(0.25, 1.0))
	fade.add_point(Vector2(1, 0.0))
	motion.scale_curve = CurveTexture.new()
	motion.scale_curve.curve = fade
	sparks.process_material = motion
	var mote := SphereMesh.new()
	mote.radius = 0.016
	mote.height = 0.032
	mote.radial_segments = 6
	mote.rings = 3
	mote.material = MeshKit.matte(LumaShape.SPARK, 2.2)
	sparks.draw_pass_1 = mote
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tip.add_child(sparks)
