class_name MonsterSpawner
extends Node3D
## Mantém uma zona de caça povoada, conforme spawn_zones em maps.json.

signal monster_spawned(monster: Monster)
signal monster_died(monster: Monster)

const MONSTER_SCENE := preload("res://scenes/monsters/monster_base.tscn")
## Chefes têm cena própria, nascem no centro da zona e demoram a voltar.
## São caminhos, e não preload: com preload, o Godot fecha com erro ao importar o projeto pela primeira vez.
const BOSS_SCENES: Dictionary[String, String] = {
	"boss_ignis_cinder_king": "res://scenes/monsters/boss_ignis.tscn",
	"boss_hiberna_winter_regent": "res://scenes/monsters/boss_hiberna.tscn",
	"boss_alaric_thaw_prince": "res://scenes/monsters/boss_alaric.tscn",
	"boss_hand_hours": "res://scenes/monsters/boss_hand_hours.tscn",
	"boss_hand_minutes": "res://scenes/monsters/boss_hand_minutes.tscn",
	"boss_hand_seconds": "res://scenes/monsters/boss_hand_seconds.tscn",
	"boss_meridian": "res://scenes/monsters/boss_meridian.tscn",
	"boss_bell_ringer": "res://scenes/monsters/boss_bell_ringer.tscn",
	"boss_othrael": "res://scenes/monsters/boss_othrael.tscn",
	"boss_castellan": "res://scenes/monsters/boss_castellan.tscn",
	"boss_naevra": "res://scenes/monsters/boss_naevra.tscn",
}
const RESPAWN_TIME := 14.0
const BOSS_RESPAWN_TIME := 240.0
const PLAYER_CLEARANCE := 14.0
const MAX_SLOPE := 0.55
const ATTEMPTS := 40

## Chance de um monstro comum nascer de elite, com um poder. Os testes zeram para não depender da sorte.
static var elite_chance := 0.08

var monster_id := ""
var radius := 20.0
var max_alive := 6

## Regra extra do mapa: recebe um ponto e diz se ele serve. Vazia, todo ponto serve.
var accepts := Callable()
## Nível dos monstros da zona; zero mantém o da espécie.
var level := 0
## Zonas dos capítulos 2 e 3: os monstros acompanham o nível do herói, sem descer abaixo do da espécie.
var follows_hero := false
## Zona vazia por um tempo, como a do lago durante a luta com o chefe.
var is_paused := false:
	set(value):
		if value == is_paused:
			return
		is_paused = value
		for monster in alive():
			monster.queue_free()
		if not is_paused:
			for i in max_alive:
				spawn()
## Chance de elite somada à de sempre.
var more_elites := 0.0

var _terrain: Terrain3D


## Chame antes de adicionar à cena; a posição do nó é o centro da zona.
func setup(zone: Dictionary, terrain: Terrain3D) -> void:
	monster_id = zone["monster_id"]
	radius = zone["radius"]
	max_alive = int(zone["max_alive"])
	follows_hero = zone.has("needs_quest") or zone.get("follows_hero", false)
	_terrain = terrain
	name = "Spawner_%s" % monster_id


## Monstro pronto para entrar na cena. "level" zero mantém o da espécie; "power" faz dele um de elite.
static func create(id: String, home: Vector3, territory: float, level := 0, power := "") -> Monster:
	var scene: PackedScene = load(BOSS_SCENES[id]) if BOSS_SCENES.has(id) else MONSTER_SCENE
	var monster: Monster = scene.instantiate()
	monster.setup(id, home, territory)
	if level > 0:
		monster.scale_to(level)
	if power != "":
		monster.make_elite(power)
	return monster


func _ready() -> void:
	# As colisões do cenário só respondem a consultas depois do primeiro passo de física.
	await get_tree().physics_frame
	await get_tree().physics_frame
	for i in max_alive:
		spawn()


func alive() -> Array[Monster]:
	var found: Array[Monster] = []
	for child in get_children():
		if child is Monster and child.is_alive():
			found.append(child)
	return found


func spawn() -> Monster:
	var is_elite: bool = GameDatabase.get_monster_by_id(monster_id)["tier"] == "normal" and randf() < elite_chance + more_elites
	var wanted := maxi(PlayerSession.level, int(GameDatabase.get_monster_by_id(monster_id)["level"])) if follows_hero else level
	var monster := create(monster_id, global_position, radius, wanted, ElitePower.POWERS.keys().pick_random() if is_elite else "")
	Echoes.prepare(monster)
	monster.died.connect(_on_monster_died)
	monster.position = to_local(_on_ground(global_position) if is_boss() else _free_point())
	add_child(monster)
	monster_spawned.emit(monster)
	return monster


func is_boss() -> bool:
	return BOSS_SCENES.has(monster_id)


func _free_point() -> Vector3:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	for attempt in ATTEMPTS:
		var offset := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * radius
		var point := _on_ground(global_position + Vector3(offset.x, 0.0, offset.y))
		if player != null and point.distance_to(player.global_position) < PLAYER_CLEARANCE:
			continue
		if accepts.is_valid() and not accepts.call(point):
			continue
		if _slope(point) < MAX_SLOPE and _is_clear(point):
			return point + Vector3.UP * 0.1
	return _on_ground(global_position) + Vector3.UP * 0.1


func _on_ground(point: Vector3) -> Vector3:
	point.y = _terrain.data.get_height(point) if _terrain != null else 0.0
	return point


func _slope(point: Vector3) -> float:
	var dx := _on_ground(point + Vector3.RIGHT).y - _on_ground(point + Vector3.LEFT).y
	var dz := _on_ground(point + Vector3.BACK).y - _on_ground(point + Vector3.FORWARD).y
	return Vector2(dx, dz).length() / 2.0


func _is_clear(point: Vector3) -> bool:
	var shape := SphereShape3D.new()
	shape.radius = 0.8
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform.origin = point + Vector3.UP * 1.0
	query.collision_mask = 1 | 8 | 16
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 4):
		if hit["collider"] != _terrain:
			return false
	return true


func _on_monster_died(monster: Monster) -> void:
	monster_died.emit(monster)
	await get_tree().create_timer(BOSS_RESPAWN_TIME if is_boss() else RESPAWN_TIME, false).timeout
	if is_inside_tree() and not is_paused and alive().size() < max_alive:
		spawn()
