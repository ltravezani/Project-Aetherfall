class_name AlaricBoss
extends BossMonster
## Alarico, o Príncipe do Degelo. As três fases e os limites de vida vêm de combat_and_monsters.json:
## 1) fileiras de soldados atravessam o gelo, com uma faixa livre; 2) o gelo racha onde o herói pisa;
## 3) ondas em anel, com uma abertura. O herói o chama com a trompa do lago (LakeHorn).

const TIDE := Color(0.5, 1.0, 0.9, 0.95)
const LANES := 12
const LANE_WIDTH := 4.6
const LANE_LENGTH := 60.0
const MARCH_WARNING := 1.8
const MARCH_SPEED := 18.0
## Metade da grossura da fileira, em metros.
const RANK_DEPTH := 1.5
const CRACK_RADIUS := 2.9
const CRACK_INTERVAL := 0.52
const RING_WARNING := 1.4
const RING_INTERVAL := 1.6
const RING_SPEED := 8.5
const RING_REACH := 31.0
const MARKS := "alaric_marks"

static var _ghost: ArrayMesh
static var _ghost_look: ShaderMaterial

var _summon_left := 0.0
var _turn := 0
## Fileira que atravessa a arena: {place, free, front, has_hit, ranks}, ou vazio.
var _march := {}
var _rings: HazardRings


func _ready() -> void:
	super()
	arena_radius = 28.0
	tone = TIDE
	element = "gelo"
	blast_effect = "agua"
	is_fire = false
	_rings = HazardRings.create(self, RING_REACH, Color(0.12, 0.6, 0.72), Color(0.86, 1.0, 0.96))


func _use_special() -> void:
	_visual.cast(0.9)
	_busy_left = 0.9
	Sfx.play("crystal", self, -4.0)
	_turn += 1
	match phase:
		0:
			if _summon_left <= 0.0:
				_summon()
			_start_march()
			_special_left = 6.4
		1:
			if _turn % 3 == 0:
				_start_march()
				_special_left = 5.8
			else:
				_crack(6)
				_special_left = 5.4
		_:
			if _turn % 2 == 0:
				_crack(4)
				_special_left = 4.2
			else:
				_start_rings(3)
				_busy_left = RING_WARNING
				_special_left = RING_WARNING + RING_INTERVAL * 2.0 + 3.0


func _update_hazards(_from_center: float, delta: float) -> void:
	_summon_left -= delta
	_update_march(delta)
	if _rings.update(delta, _player.global_position):
		_hurt(0.9)


func _summon() -> void:
	_summon_left = 28.0
	for side: float in [-1.0, 1.0]:
		_call_helper("thawed_soldier", global_position + global_basis.x * side * 4.5, 2)


# --- Marcha ----------------------------------------------------------------------------------


## Todas as faixas do lago se acendem, menos uma, perto do herói. Depois a fileira passa.
func _start_march() -> void:
	if not _march.is_empty():
		return
	var place := Transform3D(Basis(Vector3.UP, randf() * TAU), Vector3(_home.x, global_position.y, _home.z))
	var here := _lane_of(place.affine_inverse() * _player.global_position)
	var options := [-2, -1, 1, 2].map(func(step: int) -> int: return here + step).filter(func(lane: int) -> bool: return lane > 0 and lane < LANES - 1)
	var free: int = options.pick_random()
	for lane in LANES:
		if lane == free:
			continue
		var mark := beam(LANE_WIDTH - 0.3, LANE_LENGTH, Color("#1f8fa8"), Color("#d6fff2"))
		_put_mark(mark, place * Transform3D(Basis(), Vector3(_lane_x(lane), 0.12, LANE_LENGTH / 2.0)))
		var light := func(value: float) -> void: mark.set_instance_shader_parameter("power", value)
		light.call(0.1)
		mark.create_tween().tween_method(light, 0.1, 0.5, MARCH_WARNING)
	Sfx.play("bell", self, 0.0, 0.0)
	_after(MARCH_WARNING, func() -> void:
		Sfx.play("roar", self, -6.0)
		var ranks := _create_ranks(free)
		_put_mark(ranks, place)
		_march = {"place": place, "free": free, "front": -LANE_LENGTH / 2.0, "has_hit": false, "ranks": ranks}
		_move_ranks())


func _update_march(delta: float) -> void:
	if _march.is_empty():
		return
	_march["front"] += MARCH_SPEED * delta
	_move_ranks()
	var local: Vector3 = (_march["place"] as Transform3D).affine_inverse() * _player.global_position
	if not _march["has_hit"] and _lane_of(local) != _march["free"] and absf(local.z - _march["front"]) < RANK_DEPTH:
		_march["has_hit"] = _hurt(1.1)
	if _march["front"] > LANE_LENGTH / 2.0:
		_march = {}
		get_tree().call_group(MARKS + "_march", "queue_free")


func _move_ranks() -> void:
	var stride := absf(sin(Time.get_ticks_msec() * 0.012)) * 0.14
	(_march["ranks"] as Node3D).global_position = (_march["place"] as Transform3D) * Vector3(0, stride, _march["front"])


func _lane_x(lane: int) -> float:
	return (lane - (LANES - 1) / 2.0) * LANE_WIDTH


func _lane_of(local: Vector3) -> int:
	return clampi(roundi(local.x / LANE_WIDTH + (LANES - 1) / 2.0), 0, LANES - 1)


## Marca da marcha no chão: some com a fileira ou com a luta.
func _put_mark(node: Node3D, at: Transform3D) -> void:
	node.top_level = true
	add_child(node)
	node.global_transform = at
	node.add_to_group(MARKS)
	node.add_to_group(MARKS + "_march")


## Soldados de água, dois por faixa e em duas linhas, com um só desenho.
func _create_ranks(free: int) -> MultiMeshInstance3D:
	if _ghost == null:
		_make_ghost()
	var crowd := MultiMesh.new()
	crowd.transform_format = MultiMesh.TRANSFORM_3D
	crowd.mesh = _ghost
	crowd.instance_count = (LANES - 1) * 4
	var index := 0
	for lane in LANES:
		if lane == free:
			continue
		for k in 4:
			var at := Vector3(_lane_x(lane) + (-1.1 if k % 2 == 0 else 1.1), 0, 0.7 if k < 2 else -0.9)
			crowd.set_instance_transform(index, Transform3D(Basis(Vector3.UP, randf_range(-0.1, 0.1)).scaled(Vector3.ONE * randf_range(1.1, 1.3)), at))
			index += 1
	var node := MultiMeshInstance3D.new()
	node.multimesh = crowd
	node.material_override = _ghost_look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Elmo, capa, escudo e lança, virados para +Z, que é para onde a fileira anda.
static func _make_ghost() -> void:
	var tool := MeshKit.begin()
	MeshKit.lathe(tool, [Vector2(0.42, 0.0), Vector2(0.3, 0.6), Vector2(0.34, 1.25), Vector2(0.16, 1.45), Vector2(0.0, 1.46)], 9)
	MeshKit.lathe(tool, [Vector2(0.15, 1.4), Vector2(0.19, 1.55), Vector2(0.16, 1.75), Vector2(0.0, 1.88)], 9)
	MeshKit.box(tool, Transform3D(Basis(), Vector3(0, 1.88, -0.03)), Vector3(0.04, 0.2, 0.3))
	MeshKit.plate(tool, PackedVector2Array([Vector2(-0.3, 1.25), Vector2(-0.3, 0.7), Vector2(0.0, 0.35), Vector2(0.3, 0.7), Vector2(0.3, 1.25)]), 0.06, 0.02, Transform3D(Basis(), Vector3(-0.1, 0, 0.42)))
	MeshKit.tube(tool, [Vector3(0.38, 1.1, -0.7), Vector3(0.38, 1.2, 1.5)], [0.03, 0.03], 5)
	MeshKit.crystal(tool, Vector3(0.38, 1.2, 1.45), Vector3(0, 0.03, 1).normalized(), 0.5, 0.08, Color.WHITE)
	_ghost = tool.commit()
	_ghost_look = MonsterVisual.ethereal(Color("#1f8fa8"), Color("#d6fff2"), 1.3)


# --- Gelo rachado ----------------------------------------------------------------------------


## O gelo estoura onde o herói pisa, várias vezes seguidas: é preciso continuar andando.
func _crack(times: int) -> void:
	for i in times:
		_after(0.25 + i * CRACK_INTERVAL, func() -> void:
			SkillFx.burst(self, _player.global_position, "shard", TIDE, 6)
			_blast(_player.global_position, CRACK_RADIUS, 0.95, 0.85))


# --- Maré ------------------------------------------------------------------------------------


func _start_rings(count: int) -> void:
	_rings.start_series(global_position, _player.global_position, count, RING_INTERVAL, RING_WARNING, RING_SPEED)
	Sfx.play("thunder", self, -4.0)


# --- Andamento da luta -----------------------------------------------------------------------


func _engage() -> void:
	_summon_left = 0.0
	_turn = 0
	super()


func _start_phase(next: int) -> void:
	_pending.clear()
	_clear_marks()
	_turn = 0
	super(next)


func _clear_hazards() -> void:
	super()
	_clear_marks()


func _clear_marks() -> void:
	_march = {}
	_rings.clear()
	get_tree().call_group(MARKS, "queue_free")
