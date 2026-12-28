class_name VillageLife
extends Node3D
## Moradores e bichos do mapa, lidos de village_life.json. Quem está longe do herói some e para de se mexer.

const VILLAGER_SCENE := preload("res://scenes/characters/villager.tscn")
## Um pouco além do que a câmera mostra.
const SIGHT := 34.0
const CHATTER_REACH := 13.0
## Tempo por quadro para procurar caminhos, em microssegundos. Cada trecho só é procurado uma vez.
const PATH_BUDGET := 600
## As paradas de cada morador ficam perto umas das outras; além disto, a parada está bloqueada.
const MAX_CELLS := 5000
## O que cada ato procura por perto: [começo do nome da peça, distância].
const FOCUS := {
	"hammer": ["anvil", 5.0], "train": ["dummy", 6.0], "shoot": ["dummy", 16.0], "warm": ["fire|brazier|cauldron", 7.0], "kneel": ["flower|fern|bush", 5.0],
	"work": ["workbench|stall|table|whetstone|wagon|barrel|crate|bucket", 4.5], "pick": ["farmcrate|crate|stall|table|barrel|bag|bucket", 4.5],
}

var path_budget := PATH_BUDGET
var villagers: Array[Villager] = []
var critters: Array[Critter] = []

var _map: GameMap
var _routes: Dictionary[String, PackedVector2Array] = {}
## Trechos na fila: [chave, de, até].
var _wanted: Array[Array] = []
var _finder: PathFinder
var _until_check := 0.0
var _until_chatter := 6.0
## Peças do cenário que servem de alvo para os atos: [nome, nó].
var _props: Array[Array] = []
var _taken_seats: Dictionary[Node3D, Villager] = {}


func setup(map: GameMap) -> void:
	name = "VillageLife"
	_map = map


func _ready() -> void:
	for node: Node3D in _map.find_children("*", "Node3D", true, false):
		if node.get_parent() is Node3D and _is_useful(node.name.to_lower()):
			_props.append([node.name.to_lower(), node])
	var life: Dictionary = GameDatabase.village_life.get(_map.map_id, {})
	var by_name := {}
	for data: Dictionary in life.get("villagers", []):
		if data.get("needs_quest", "") != "" and not data["needs_quest"] in QuestLog.completed or data.has("follows") and not by_name.has(data["follows"]):
			continue
		var villager: Villager = VILLAGER_SCENE.instantiate()
		villager.leader = by_name.get(data.get("follows", ""))
		villager.setup(self, data)
		add_child(villager)
		villagers.append(villager)
		by_name[data["name"]] = villager
	for group: Dictionary in life.get("critters", []):
		for i in int(group["count"]):
			var critter := Critter.create(self, group["kind"], Vector2(group["at"][0], group["at"][1]), group["reach"])
			critter.leader = by_name.get(group.get("follows", ""))
			add_child(critter)
			critters.append(critter)
	_update_sight()


static func _is_useful(prop: String) -> bool:
	if prop.begins_with("bench"):
		return true
	for act: String in FOCUS:
		for start: String in (FOCUS[act][0] as String).split("|"):
			if prop.begins_with(start):
				return true
	return false


func _physics_process(delta: float) -> void:
	_search_routes()
	_until_check -= delta
	if _until_check <= 0.0:
		_until_check = 0.4
		_update_sight()
	_until_chatter -= delta
	if _until_chatter <= 0.0:
		_until_chatter = randf_range(7.0, 14.0)
		_chatter()


func _update_sight() -> void:
	for being: Node3D in villagers + critters:
		var near := is_close(being, SIGHT)
		if being.visible != near:
			being.visible = near
			being.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED


func is_close(being: Node3D, distance: float) -> bool:
	return Vector2(being.global_position.x, being.global_position.z).distance_to(hero_point()) < distance


func hero_point() -> Vector2:
	return Vector2(_map.player.global_position.x, _map.player.global_position.z)


func on_ground(point: Vector2) -> Vector3:
	return _map.ground_point([point.x, 0.0, point.y])


func later(seconds: float, action: Callable) -> void:
	_map.player.combat.after(seconds, action)


# --- Caminhos --------------------------------------------------------------------------------


## Caminho entre duas paradas da rotina; vazio enquanto ainda está sendo procurado.
func route(villager: Villager, from: int, to: int) -> PackedVector2Array:
	var key := "%s %d" % [villager.person["name"], from]
	if _routes.has(key):
		return _routes[key]
	if not _wanted.any(func(entry: Array) -> bool: return entry[0] == key):
		var stops: Array = villager.person["stops"]
		_wanted.append([key, Vector2(stops[from]["at"][0], stops[from]["at"][1]), Vector2(stops[to]["at"][0], stops[to]["at"][1])])
	return []


func _search_routes() -> void:
	if _finder == null:
		if _wanted.is_empty():
			return
		_finder = PathFinder.new(_map, _wanted[0][1], _wanted[0][2], 0.6)
		_finder.max_cells = MAX_CELLS
	_finder.advance(path_budget)
	if _finder.finished:
		var path := _finder.path
		if path.size() < 2:
			path = [_wanted[0][1], _wanted[0][1] + Vector2(0.2, 0.0)]
		_routes[_wanted[0][0]] = path
		_wanted.pop_front()
		_finder = null


## "to", se der para ir reto até lá; senão, INF.
func free_point(from: Vector2, to: Vector2) -> Vector2:
	if not _map.has_floor(to):
		return Vector2.INF
	var start := on_ground(from) + Vector3.UP * 0.35
	var end := on_ground(to) + Vector3.UP * 0.35
	if absf(end.y - start.y) > from.distance_to(to) * 0.55 + 0.1:
		return Vector2.INF
	var way := (end - start).normalized() * 0.35
	var query := PhysicsRayQueryParameters3D.create(start, end + way, PathFinder.MASK)
	query.exclude = [_map.player.get_rid()]
	return to if get_world_3d().direct_space_state.intersect_ray(query).is_empty() else Vector2.INF


# --- Atos ------------------------------------------------------------------------------------


## Ponto para onde o morador se vira ao fazer alguma coisa.
func focus_of(villager: Villager, act: String) -> Vector3:
	if act == "talk":
		var other := _nearest(villager.global_position, 6.0, (villagers + _map.npcs.values()).filter(func(node: Node3D) -> bool: return node != villager))
		return other.global_position if other != null else Vector3.INF
	if not FOCUS.has(act):
		return Vector3.INF
	var starts: PackedStringArray = (FOCUS[act][0] as String).split("|")
	var found := _nearest(villager.global_position, FOCUS[act][1], _props.filter(func(entry: Array) -> bool:
		return Array(starts).any(func(start: String) -> bool: return (entry[0] as String).begins_with(start))).map(func(entry: Array) -> Node3D: return entry[1]))
	return found.global_position if found != null else Vector3.INF


func _nearest(from: Vector3, reach: float, nodes: Array) -> Node3D:
	var best: Node3D = null
	for node: Node3D in nodes:
		var distance := node.global_position.distance_to(from)
		if distance < reach:
			reach = distance
			best = node
	return best


## Senta no banco mais próximo, do lado de onde veio. Falso se não há banco livre.
func sit_down(villager: Villager) -> bool:
	for bench: Node3D in _taken_seats.keys():
		if _taken_seats[bench] == villager:
			_taken_seats.erase(bench)
	var bench := _nearest(villager.global_position, 3.5, _props.filter(func(entry: Array) -> bool:
		return (entry[0] as String).begins_with("bench") and not _taken_seats.has(entry[1])).map(func(entry: Array) -> Node3D: return entry[1]))
	if bench == null:
		return false
	_taken_seats[bench] = villager
	var side := bench.global_basis.z.normalized()
	# Banco com encosto tem um lado só.
	var has_back := bench.scene_file_path.contains("ysm_bench")
	if not has_back and side.dot(villager.global_position - bench.global_position) < 0.0:
		side = -side
	villager.sit_at(bench.global_position + side * 0.12, atan2(side.x, side.z))
	return true


# --- Conversas -------------------------------------------------------------------------------


## De vez em quando, alguém por perto comenta alguma coisa.
func _chatter() -> void:
	var around := villagers.filter(func(villager: Villager) -> bool: return is_close(villager, CHATTER_REACH) and not villager.is_talking())
	if not around.is_empty() and _map.player.input_enabled:
		(around.pick_random() as Villager).say()


## Resposta a um cumprimento do herói: também vai para o chat.
func spoke(villager: Villager, line: String) -> void:
	_map.hud.chat.add_dialogue(villager.person["name"], line)
