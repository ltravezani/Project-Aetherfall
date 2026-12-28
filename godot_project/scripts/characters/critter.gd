class_name Critter
extends Node3D
## Bichos das vilas e dos campos, montados por código: galinhas, gatos, cachorros, ovelhas, coelhos, cervos, ratos,
## corvos, pombas, cisnes e os cavalos mecânicos do estábulo. Passeiam, param, comem e fogem quando o herói chega perto.

## tamanho, passo, corrida, distância em que foge (0 não foge), quanto fica parado, altura do salto do passo.
const KINDS := {
	"chicken": {"walk": 0.7, "run": 3.4, "shy": 2.2, "rest": [1.5, 4.5], "bob": 0.03, "eats": true},
	"cat": {"walk": 0.9, "run": 4.6, "shy": 1.5, "rest": [4.0, 11.0], "bob": 0.02, "eats": false},
	"dog": {"walk": 1.6, "run": 4.4, "shy": 0.0, "rest": [2.0, 6.0], "bob": 0.04, "eats": false},
	"wolfhound": {"walk": 1.5, "run": 4.4, "shy": 0.0, "rest": [3.0, 8.0], "bob": 0.04, "eats": false},
	"sheep": {"walk": 0.6, "run": 3.0, "shy": 2.6, "rest": [3.0, 9.0], "bob": 0.03, "eats": true},
	"rabbit": {"walk": 1.6, "run": 5.0, "shy": 4.5, "rest": [1.5, 6.0], "bob": 0.16, "eats": true},
	"deer": {"walk": 1.0, "run": 6.5, "shy": 7.5, "rest": [3.0, 9.0], "bob": 0.05, "eats": true},
	"rat": {"walk": 1.4, "run": 4.8, "shy": 4.0, "rest": [0.6, 3.0], "bob": 0.0, "eats": false},
	"horse": {"walk": 0.8, "run": 2.0, "shy": 0.0, "rest": [4.0, 12.0], "bob": 0.03, "eats": true},
	"stag": {"walk": 0.8, "run": 5.0, "shy": 2.4, "rest": [4.0, 12.0], "bob": 0.05, "eats": true},
	"fawn": {"walk": 1.1, "run": 5.5, "shy": 3.0, "rest": [1.0, 5.0], "bob": 0.1, "eats": true},
	"dove": {"walk": 0.4, "run": 0.4, "shy": 2.6, "rest": [1.0, 3.5], "bob": 0.02, "eats": true},
	"swan": {"walk": 0.6, "run": 1.6, "shy": 0.0, "rest": [2.0, 7.0], "bob": 0.0, "eats": false},
	"crow": {"walk": 0.4, "run": 0.4, "shy": 4.5, "rest": [1.0, 3.5], "bob": 0.02, "eats": true},
}
const FLYERS: PackedStringArray = ["crow", "dove"]
const FOLLOW_DISTANCE := 2.0
const FLY_HEIGHT := 4.6
const FLY_SPEED := 7.0
const AWAY_SECONDS := 16.0

static var _meshes: Dictionary[String, Dictionary] = {}
static var _tints: Dictionary[String, StandardMaterial3D] = {}

var kind := ""
var home := Vector2.ZERO
var reach := 4.0
var leader: Node3D

var _life: VillageLife
var _rules := {}
var _goal := Vector2.INF
var _speed := 0.0
var _rest := 0.0
var _phase := 0.0
var _yaw := 0.0
## Quanto a cabeça está abaixada, de 0 a 1.
var _graze := 0.0
var _flying := 0.0
var _height := 0.0
var _scared := 0.0
var _body: Node3D
var _head: Node3D
var _tail: Node3D
var _legs: Array[Node3D] = []
var _wings: Array[Node3D] = []


static func create(life: VillageLife, new_kind: String, at: Vector2, new_reach: float) -> Critter:
	var critter := Critter.new()
	critter._life = life
	critter.kind = new_kind
	critter._rules = KINDS[new_kind]
	critter.home = at
	critter.reach = new_reach
	return critter


## Bicho parado, só a forma: o cervo que recebe maçã e as fotos.
static func stand_in(new_kind: String) -> Critter:
	var critter := Critter.new()
	critter.kind = new_kind
	critter._rules = KINDS[new_kind]
	critter.set_physics_process(false)
	return critter


func _ready() -> void:
	add_to_group("critters")
	if not _meshes.has(kind):
		_meshes[kind] = CritterShapes.build(kind)
	_assemble(_meshes[kind])
	if _life == null:
		set_physics_process(false)
		return
	_rest = randf() * 3.0
	_phase = randf() * TAU
	_yaw = randf() * TAU
	rotation.y = _yaw
	position = _life.on_ground(home + _random_step(reach * 0.8))
	scale = Vector3.ONE * randf_range(0.92, 1.1)


func _assemble(shape: Dictionary) -> void:
	_body = Node3D.new()
	add_child(_body)
	var tones: Array = shape["tones"]
	var tone: Color = tones[randi() % tones.size()]
	_piece(_body, shape["body"], Vector3.ZERO, tone)
	_head = _piece(_body, shape["head"], shape["head_at"], tone)
	if shape.has("tail"):
		_tail = _piece(_body, shape["tail"], shape["tail_at"], tone)
	for at: Vector3 in shape["legs_at"]:
		_legs.append(_piece(_body, shape["leg"], at, tone))
	if shape.has("wing"):
		for side: float in [-1.0, 1.0]:
			_wings.append(_piece(_body, shape["wing"], Vector3(side * shape["wing_at"].x, shape["wing_at"].y, shape["wing_at"].z), tone))
		_set_wings(0.0, 0.28)
	if shape.has("metal"):
		var metal := MeshInstance3D.new()
		metal.mesh = shape["metal"]
		metal.material_override = Steampunk.metal_material(Steampunk.BRASS)
		_body.add_child(metal)


func _piece(parent: Node3D, mesh: ArrayMesh, at: Vector3, tone: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = _tinted(tone)
	# Sombra só do corpo: a das pernas e das asas mal aparece e custaria uma passada a mais para cada peça.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if parent == _body and _head == null else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


## Os cavalos são de metal; os outros, de pelo ou pena.
func _tinted(tone: Color) -> StandardMaterial3D:
	var key := "%s %s" % [kind == "horse", tone]
	if not _tints.has(key):
		_tints[key] = Steampunk.metal_material(tone) if kind == "horse" else MeshKit.matte(tone)
	return _tints[key]


func _physics_process(delta: float) -> void:
	if _flying > 0.0:
		_fly(delta)
		return
	var here := Vector2(position.x, position.z)
	var hero := _life.hero_point()
	_scared = maxf(0.0, _scared - delta)
	if _rules["shy"] > 0.0 and here.distance_to(hero) < _rules["shy"] and _scared <= 0.0:
		_flee(here, hero)
		if _flying > 0.0:
			return
	var wanted := 0.0
	if leader != null and here.distance_to(Vector2(leader.position.x, leader.position.z)) > FOLLOW_DISTANCE:
		var to := Vector2(leader.position.x, leader.position.z)
		_goal = to
		wanted = clampf(here.distance_to(to) * 1.3, _rules["walk"], _rules["run"])
		_rest = randf_range(_rules["rest"][0], _rules["rest"][1])
	elif _goal != Vector2.INF:
		wanted = _rules["run"] if _scared > 0.0 else _rules["walk"]
	else:
		_rest -= delta
		if _rest <= 0.0:
			_goal = _life.free_point(here, (home if leader == null else here) + _random_step(reach if leader == null else 1.8))
	_speed = move_toward(_speed, wanted, 9.0 * delta)
	if _goal != Vector2.INF:
		var way := _goal - here
		if way.length() < 0.15 or leader != null and way.length() < FOLLOW_DISTANCE * 0.8:
			_goal = Vector2.INF
			_rest = randf_range(_rules["rest"][0], _rules["rest"][1])
		else:
			_yaw = atan2(way.x, way.y)
			position = _life.on_ground(here + way.normalized() * minf(_speed * delta, way.length()))
	rotation.y = lerp_angle(rotation.y, _yaw, 1.0 - exp(-9.0 * delta))
	_animate(delta)


func _random_step(length: float) -> Vector2:
	return Vector2.from_angle(randf() * TAU) * length * sqrt(randf())


func _flee(here: Vector2, hero: Vector2) -> void:
	_scared = 1.6
	if kind in FLYERS:
		_take_off()
		return
	var away := (here - hero).normalized().rotated(randf_range(-0.7, 0.7))
	_goal = _life.free_point(here, here + away * randf_range(3.0, 5.0))
	# Encurralado: tenta voltar para casa.
	if _goal == Vector2.INF:
		_goal = _life.free_point(here, home + _random_step(reach))


func _animate(delta: float) -> void:
	var stride: float = clampf(_speed / 1.4, 0.0, 1.0)
	_phase += delta * (2.0 + _speed * (9.0 if _legs.size() == 2 else 6.0) / maxf(_legs[0].position.y * 2.4 if not _legs.is_empty() else 0.5, 0.5))
	if kind == "swan":
		_float(stride)
		return
	for i in _legs.size():
		_legs[i].rotation.x = sin(_phase + (PI if i in [1, 2] else 0.0)) * 0.65 * stride
	_body.position.y = absf(sin(_phase * 0.5)) * _rules["bob"] * stride
	_graze = move_toward(_graze, 1.0 if _rules["eats"] and _speed < 0.05 and fmod(_phase, 9.0) < 5.5 else 0.0, delta * 2.2)
	# Bicada rápida para as aves; os outros mastigam devagar.
	var nibble := absf(sin(_phase * (4.0 if _legs.size() == 2 else 1.4))) * (0.5 if _legs.size() == 2 else 0.08)
	_head.rotation.x = _graze * ((0.75 if _legs.size() == 2 else 0.95) + nibble) + sin(_phase * 0.35) * 0.06 * (1.0 - _graze)
	_head.rotation.y = sin(_phase * 0.23) * 0.45 * (1.0 - _graze) * (1.0 - stride)
	if _tail != null:
		_tail.rotation.y = sin(_phase * (5.0 if kind in ["dog", "wolfhound"] else 0.9)) * (0.5 if kind in ["dog", "wolfhound", "cat"] else 0.15)


## O cisne desliza na água, com o corpo balançando e o pescoço que se curva de vez em quando.
func _float(stride: float) -> void:
	_body.position.y = sin(_phase * 0.6) * 0.02
	_body.rotation.z = sin(_phase * 0.45) * 0.03
	_head.rotation.x = maxf(0.0, sin(_phase * 0.12 + get_index())) * 0.35 * (1.0 - stride)
	_head.rotation.y = sin(_phase * 0.2) * 0.4


# --- Voo dos corvos --------------------------------------------------------------------------


func _take_off() -> void:
	_flying = AWAY_SECONDS + randf_range(-3.0, 4.0)
	_goal = Vector2.INF
	_height = 0.0
	if randf() < 0.4:
		Sfx.play("swing", self, -26.0, 0.2)


## Sobe, dá voltas sobre a praça e pousa outra vez quando o herói se afasta.
func _fly(delta: float) -> void:
	_flying -= delta
	_phase += delta
	var landing := _flying < 2.5
	if landing and _life.hero_point().distance_to(home) < _rules["shy"] + 1.5:
		_flying = 4.0
		landing = false
	var here := Vector2(position.x, position.z)
	var turn := _phase * 0.55 + float(get_index())
	var target := home + (Vector2.ZERO if landing else Vector2.from_angle(turn) * (7.0 + get_index() % 4))
	var way := target - here
	var step := way.normalized() * minf(FLY_SPEED * delta, way.length())
	if step.length() > 0.001:
		_yaw = atan2(step.x, step.y)
	_height = lerpf(_height, 0.0 if landing else FLY_HEIGHT + sin(_phase * 0.7 + get_index()) * 1.2, 1.0 - exp(-(1.9 if landing else 1.3) * delta))
	position = _life.on_ground(here + step) + Vector3.UP * _height
	rotation.y = lerp_angle(rotation.y, _yaw, 1.0 - exp(-6.0 * delta))
	var gliding := not landing and fmod(_phase + get_index(), 5.0) > 3.4
	_set_wings(0.12 if gliding else sin(_phase * 16.0) * 0.8, 1.0)
	if _flying <= 0.0 or landing and _height < 0.12:
		_flying = 0.0
		_height = 0.0
		_scared = 1.0
		position = _life.on_ground(here)
		_set_wings(0.0, 0.28)


## Asas batendo com o ângulo "flap"; "spread" as fecha junto ao corpo.
func _set_wings(flap: float, spread: float) -> void:
	for i in _wings.size():
		var side := -1.0 if i == 0 else 1.0
		_wings[i].basis = Basis(Vector3.BACK, side * flap) * Basis.from_scale(Vector3(side * spread, 1.0, 1.0))
