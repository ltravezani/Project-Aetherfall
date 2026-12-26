class_name IgnisBoss
extends BossMonster
## Ignis, o Rei Cinza. As três fases e os limites de vida vêm de combat_and_monsters.json:
## 1) círculos de brasas e esqueletos; 2) onda de choque giratória em cruz; 3) meteoros e bordas em chamas.

const EDGE_RADIUS := 23.0
const EDGE_DAMAGE := 26.0
const EDGE_INTERVAL := 0.7
const CIRCLE_RADIUS := 2.8
const CIRCLE_DELAY := 1.15
const CROSS_LENGTH := 14.0
const CROSS_WIDTH := 2.2
const CROSS_WARNING := 1.3
const CROSS_TIME := 5.0
const CROSS_SPEED := 0.75
const CROSS_HIT_INTERVAL := 0.9
const METEOR_INTERVAL := 0.85
const MAX_SKELETONS := 4

var _summon_left := 0.0
var _meteor_left := 0.0
var _edge_left := 0.0
var _cross_age := -1.0
var _cross_hit_left := 0.0
var _cross: Node3D
var _edge: MeshInstance3D


func _ready() -> void:
	super()
	_cross = _create_cross()
	_edge = _create_edge()


func _update_hazards(from_center: float, delta: float) -> void:
	_summon_left -= delta
	_update_cross(delta)
	_update_edge(from_center, delta)
	_update_meteors(delta)


# --- Golpes ----------------------------------------------------------------------------------


func _use_special() -> void:
	_visual.cast(0.9)
	_busy_left = 0.9
	Sfx.play("fire", self, -4.0)
	if phase == 1 and _cross_age < 0.0:
		_cross_age = 0.0
		_cross.rotation.y = randf() * TAU
		_special_left = CROSS_WARNING + CROSS_TIME + 3.0
		return
	if phase == 0 and _summon_left <= 0.0:
		_summon()
	_ember_circles(3 + phase)
	_special_left = 5.0


## O primeiro círculo mira o jogador; os outros cercam as saídas.
func _ember_circles(count: int) -> void:
	for i in count:
		var offset := Vector3.ZERO if i == 0 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(3.0, 6.5)
		_blast(_player.global_position + offset, CIRCLE_RADIUS, CIRCLE_DELAY + i * 0.12, 0.9)


func _summon() -> void:
	_summon_left = 22.0
	for side: float in [-1.0, 1.0]:
		var skeleton := _call_helper("ember_skeleton", global_position + global_basis.x * side * 4.0, MAX_SKELETONS)
		if skeleton != null and skeleton._visual.has_method("rise"):
			skeleton._visual.rise()
			skeleton._enter(State.STUNNED, 1.2)


func _update_meteors(delta: float) -> void:
	if phase < 2:
		return
	_meteor_left -= delta
	if _meteor_left > 0.0:
		return
	_meteor_left = METEOR_INTERVAL
	var point := _player.global_position + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(0.0, 6.0)
	point.y = global_position.y
	_blast(point, 2.2, 1.2, 0.8)
	var rock := MonsterVisual.blob(get_parent(), point + Vector3(3.0, 16.0, -2.0), Vector3.ONE * 1.1, MonsterVisual.ethereal(Color("#d9531e"), Color("#ffd27a"), 1.6))
	var fall := rock.create_tween()
	fall.tween_property(rock, "position", point, 1.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.tween_callback(rock.queue_free)


func _update_cross(delta: float) -> void:
	if _cross_age < 0.0:
		return
	_cross_age += delta
	_cross_hit_left -= delta
	_cross.show()
	_cross.global_position = global_position + Vector3.UP * 0.12
	var active := _cross_age > CROSS_WARNING
	for beam: MeshInstance3D in _cross.get_children():
		beam.set_instance_shader_parameter("power", 1.0 if active else 0.25 + 0.2 * _cross_age / CROSS_WARNING)
	if active:
		_cross.rotation.y += CROSS_SPEED * delta
		var local := _cross.global_transform.affine_inverse() * _player.global_position
		var touched := (absf(local.x) < CROSS_WIDTH / 2.0 or absf(local.z) < CROSS_WIDTH / 2.0) and Vector2(local.x, local.z).length() < CROSS_LENGTH
		if touched and _cross_hit_left <= 0.0 and _hurt(0.75):
			_cross_hit_left = CROSS_HIT_INTERVAL
	if _cross_age > CROSS_WARNING + CROSS_TIME:
		_stop_cross()


func _stop_cross() -> void:
	_cross_age = -1.0
	_cross.hide()


func _update_edge(from_center: float, delta: float) -> void:
	if phase < 2:
		return
	_edge_left -= delta
	if from_center > EDGE_RADIUS and _edge_left <= 0.0 and _player.can_be_hit():
		_edge_left = EDGE_INTERVAL
		_player.health.take_damage(maxf(EDGE_DAMAGE, data["atk"] * 0.39), false, self, true)


# --- Andamento da luta -----------------------------------------------------------------------


func _engage() -> void:
	_summon_left = 0.0
	super()


func _start_phase(next: int) -> void:
	_stop_cross()
	_meteor_left = 1.5
	_edge.visible = next >= 2
	super(next)


func _clear_hazards() -> void:
	super()
	_stop_cross()
	_edge.hide()


func _create_cross() -> Node3D:
	var cross := Node3D.new()
	cross.top_level = true
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/fire_beam.gdshader")
	for i in 2:
		var plane := PlaneMesh.new()
		plane.size = Vector2(CROSS_WIDTH, CROSS_LENGTH * 2.0)
		var beam := MeshInstance3D.new()
		beam.mesh = plane
		beam.material_override = material
		beam.rotation.y = PI / 2.0 * i
		beam.position.y = 0.01 * i
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cross.add_child(beam)
	cross.hide()
	add_child(cross)
	return cross


func _create_edge() -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * arena_radius * 2.4
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/fire_edge.gdshader")
	material.set_shader_parameter("inner_radius", EDGE_RADIUS)
	plane.material = material
	var ring := MeshInstance3D.new()
	ring.mesh = plane
	ring.top_level = true
	ring.position = _home * Vector3(1, 0, 1) + Vector3.UP * 0.09
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.hide()
	add_child(ring)
	return ring
