class_name MapDetail
extends Node3D
## Enche os vazios do mapa: conjuntos grandes, peças médias, miudezas no chão e baús escondidos.
## Só usa lugares a que o herói chega a pé, longe das ruas, dos NPCs e dos portais. A cada visita o resultado é o mesmo.

## Lado da grade de ocupação, em metros.
const CELL := 2.0
const MAX_STEP := 1.1
## Margens de rio e lago: quem diz onde há água é o has_floor do mapa, e não as caixas que barram o caminho.
const SHORE_GROUP := "shores"
## Distância livre que cada peça grande deixa em volta para o caminho não se fechar.
const PASSAGE := 2.2

const THEMES := {
	"valen_bastion": {
		"id": "valen", "stone": Color("#8a7f9e"), "glow": Color("#ff8a4d"), "cloth": Color("#8a2d50"), "snow": false, "moss": false,
		"unique": ["airship", "colossus", "derrick"],
		"large": ["ruin", "derrick", "graves", "camp", "crane", "sunken_gear", "pump", "gateway", "wagon", "column_fallen", "camp", "ruin"],
		"large_count": 26, "small": ["rubble", "stump", "scrap", "mushroom", "rubble", "lantern"], "small_count": 150,
		"scatter": {"pebble": 1500, "tuft": 2600, "bolt": 260, "leaf": 1300}, "leaf": Color("#b8325a"), "tuft": Color("#5b4a86"),
	},
	"sylvara_canopy": {
		"id": "sylvara", "stone": Color("#7b7fa6"), "glow": Color("#5affd8"), "cloth": Color("#5a3f86"), "snow": false, "moss": true,
		"unique": ["colossus", "airship", "rune_ring"],
		"large": ["hollow_log", "rune_ring", "ruin", "hollow_log", "gateway", "graves", "camp", "sunken_gear", "column_fallen", "hollow_log", "pump"],
		"large_count": 34, "small": ["mushroom", "stump", "mushroom", "rubble", "scrap", "lantern"], "small_count": 210,
		"scatter": {"pebble": 1300, "tuft": 3200, "bolt": 160, "leaf": 1500}, "leaf": Color("#a04a9e"), "tuft": Color("#3a5a8a"),
	},
	"frostspire_citadel": {
		"id": "frost", "stone": Color("#9c9cc4"), "glow": Color("#7fd4ff"), "cloth": Color("#5a478f"), "snow": true, "moss": false,
		"unique": ["airship", "colossus", "ice_spikes"],
		"large": ["ice_spikes", "ruin", "wagon", "graves", "sunken_gear", "ice_spikes", "gateway", "camp", "column_fallen", "derrick", "crane"],
		"large_count": 34, "small": ["shard", "rubble", "shard", "stump", "scrap", "lantern"], "small_count": 200,
		"scatter": {"pebble": 1700, "bolt": 220, "tuft": 1500, "shardlet": 1100}, "leaf": Color("#8fa6c4"), "tuft": Color("#8296ab"),
	},
	"crypt_of_embers": {
		"id": "crypt", "stone": Color("#7a6c8c"), "glow": Color("#ff7a35"), "cloth": Color("#7a1c3e"), "snow": false, "moss": false,
		"unique": ["foundry"],
		"large": ["sarcophagi", "cage", "bone_heap", "foundry", "column_fallen", "cage", "sarcophagi", "bone_heap"],
		"large_count": 17, "small": ["bones", "rubble", "scrap", "bones"], "small_count": 34,
		"scatter": {"pebble": 260, "bolt": 60, "ash": 260}, "leaf": Color("#3a3034"), "tuft": Color("#3a3034"),
	},
	"lost_tower": {
		"id": "tower", "stone": Color("#8a8cbc"), "glow": Color("#7fd4ff"), "cloth": Color("#4c4294"), "snow": true, "moss": false,
		"unique": ["sunken_gear"],
		"large": ["ice_spikes", "sunken_gear", "column_fallen", "cage", "ice_spikes", "foundry", "column_fallen", "ice_spikes"],
		"large_count": 16, "small": ["shard", "scrap", "shard", "rubble"], "small_count": 40,
		"scatter": {"pebble": 220, "bolt": 160, "shardlet": 240}, "leaf": Color("#8fa6c4"), "tuft": Color("#8296ab"),
	},
	"tomorrow_ruins": {
		"id": "tomorrow", "stone": Color("#6a6480"), "glow": Color("#a96bff"), "cloth": Color("#8a5a2c"), "snow": false, "moss": false,
		"unique": ["airship", "colossus", "foundry"],
		"large": ["sunken_gear", "ruin", "crane", "graves", "column_fallen", "colossus", "derrick", "camp", "gateway", "cage", "pump", "ruin"],
		"large_count": 34, "small": ["scrap", "rubble", "scrap", "shard", "stump", "rubble"], "small_count": 230,
		"scatter": {"pebble": 2600, "bolt": 900, "ash": 1300, "shardlet": 500}, "leaf": Color("#4a4454"), "tuft": Color("#4a4e6a"),
	},
	"ysmerel_realm": {
		"id": "ysmerel", "stone": Color("#8d8aa6"), "glow": Color("#9a7cff"), "cloth": Color("#4a3c62"), "snow": false, "moss": true,
		"unique": ["rune_ring", "hollow_log", "colossus"],
		"large": ["hollow_log", "ruin", "rune_ring", "graves", "column_fallen", "hollow_log", "camp", "rune_ring", "cage", "column_fallen", "hollow_log", "bone_heap"],
		"large_count": 38, "small": ["mushroom", "shard", "stump", "mushroom", "rubble", "lantern"], "small_count": 260,
		"scatter": {"pebble": 1900, "tuft": 8400, "leaf": 4600, "shardlet": 700}, "leaf": Color("#ffffff"), "tuft": Color("#ffffff"),
	},
	"ithravel_castle": {
		"id": "ithravel", "stone": Color("#7f7aa4"), "glow": Color("#8a6cff"), "cloth": Color("#3f3a78"), "snow": false, "moss": true,
		"unique": ["cage"],
		"large": ["column_fallen", "hollow_log", "cage", "graves", "bone_heap", "sarcophagi"], "gaps": [12.0, 6.0, 1.5], "chest_gap": 16.0,
		"large_count": 24, "small": ["rubble", "shard", "mushroom", "rubble"], "small_count": 90,
		"scatter": {"pebble": 420, "shardlet": 320, "leaf": 520}, "leaf": Color("#5a6a9a"), "tuft": Color("#4a4e7a"),
	},
}
## Quantos baús escondidos cada mapa tem e o nível do que guardam.
const TREASURES := {"valen_bastion": [4, 5], "sylvara_canopy": [5, 14], "frostspire_citadel": [5, 25], "crypt_of_embers": [2, 10], "lost_tower": [2, 28], "tomorrow_ruins": [7, 80], "ysmerel_realm": [7, 95], "ithravel_castle": [3, 100]}
const TILE := 32.0
const AROUND: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]

var pieces: Array[SetPiece] = []
## Retângulo, em x e z, que contém tudo a que se chega a pé.
var bounds := Rect2()
var chests: Array[CryptObject] = []

var _map: GameMap
var _look := {}
var _origin := Vector3.ZERO
var _rng := RandomNumberGenerator.new()
## Células a que o herói chega -> altura do chão.
var _open: Dictionary[Vector2i, float] = {}
## Células ocupadas pelo cenário que já existia ou pelas peças novas.
var _taken: Dictionary[Vector2i, bool] = {}
## Folga de cada célula livre, em células.
var _room: Dictionary[Vector2i, int] = {}
var _spots: Array[Vector2i] = []

static var _small_meshes: Dictionary[String, Mesh] = {}


func setup(map: GameMap) -> void:
	name = "MapDetail"
	_map = map
	_look = THEMES[map.map_id]
	_rng.seed = hash(map.map_id)
	_origin = map.detail_origin()
	_mark_obstacles()
	_flood()
	_measure_room()
	_spots.assign(_open.keys())
	for i in range(_spots.size() - 1, 0, -1):
		var other := _rng.randi_range(0, i)
		var swap := _spots[i]
		_spots[i] = _spots[other]
		_spots[other] = swap
	_place_large()
	_place_chests()
	_place_small()
	_scatter()


# --- Onde dá para construir ------------------------------------------------------------------


## Células a que o herói chega a pé; cada uma tem CELL metros de lado.
func reached() -> Array[Vector2i]:
	return _open.keys()


## Verdadeiro se o herói chega a esse ponto e nada ocupa o lugar.
func is_open(at: Vector2) -> bool:
	var cell := _cell_of(at.x, at.y)
	return _open.has(cell) and not _taken.has(cell)


static func _cell_of(x: float, z: float) -> Vector2i:
	return Vector2i(roundi(x / CELL), roundi(z / CELL))


func _block(x: float, z: float, reach: float) -> void:
	var from := _cell_of(x - reach, z - reach)
	var to := _cell_of(x + reach, z + reach)
	for cx in range(from.x, to.x + 1):
		for cz in range(from.y, to.y + 1):
			if Vector2(cx * CELL - x, cz * CELL - z).length() <= reach + CELL * 0.5:
				_taken[Vector2i(cx, cz)] = true


func _mark_obstacles() -> void:
	for shape: CollisionShape3D in _map.find_children("*", "CollisionShape3D", true, false):
		var body := shape.get_parent() as StaticBody3D
		if body == null or body.collision_layer & 17 == 0 or shape.shape is HeightMapShape3D or body.is_in_group(SHORE_GROUP):
			continue
		var place := shape.global_transform
		var box := shape.shape as BoxShape3D
		if box != null:
			if _map.terrain == null and box.size.y * 0.5 + place.origin.y < 0.3:
				continue
			# Caixas compridas, como as muralhas, são marcadas ao longo do comprimento.
			var steps := ceili(maxf(box.size.x, box.size.z) / CELL)
			var is_wide := box.size.x > box.size.z
			var reach := minf(box.size.x, box.size.z) / 2.0
			for i in steps + 1:
				var along := (float(i) / steps - 0.5) * maxf(box.size.x, box.size.z)
				var point := place * (Vector3(along, 0, 0) if is_wide else Vector3(0, 0, along))
				_block(point.x, point.z, reach)
		else:
			var size := shape.shape.get_debug_mesh().get_aabb().size * place.basis.get_scale() if shape.shape is not CylinderShape3D else Vector3.ONE * (shape.shape as CylinderShape3D).radius * 2.0
			_block(place.origin.x, place.origin.z, minf(maxf(size.x, size.z) / 2.0, 8.0))


## Parte da chegada e marca tudo a que se chega a pé.
func _flood() -> void:
	var start := _cell_of(_origin.x, _origin.z)
	var queue: Array[Vector2i] = [start]
	_open[start] = _height(start)
	bounds = Rect2(Vector2(start) * CELL, Vector2.ZERO)
	var next := 0
	while next < queue.size():
		var cell := queue[next]
		next += 1
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var other := cell + step
			if _open.has(other) or _taken.has(other) or not _map.has_floor(Vector2(other) * CELL):
				continue
			var height := _height(other)
			if absf(height - _open[cell]) > MAX_STEP:
				continue
			_open[other] = height
			bounds = bounds.expand(Vector2(other) * CELL)
			queue.append(other)


func _height(cell: Vector2i) -> float:
	return _map.ground_point([cell.x * CELL, 0.0, cell.y * CELL]).y


## Ruas de pedra, trilhas, rocha, água e corredores ficam livres.
func _is_road(cell: Vector2i) -> bool:
	if _map.is_passage(Vector2(cell) * CELL):
		return true
	if _map.terrain == null:
		return false
	var texture := _map.terrain.data.get_texture_id(Vector3(cell.x * CELL, 0.0, cell.y * CELL))
	return int(texture.y if texture.z > 0.5 else texture.x) in [1, 2, 3]


## Quantas células livres há entre cada ponto e o obstáculo ou a rua mais próxima.
func _measure_room() -> void:
	var queue: Array[Vector2i] = []
	for cell in _open:
		if _taken.has(cell) or _is_road(cell):
			_room[cell] = 0
			queue.append(cell)
			continue
		for step in AROUND:
			if not _open.has(cell + step):
				_room[cell] = 1
				queue.append(cell)
				break
	queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _room[a] < _room[b])
	var next := 0
	while next < queue.size():
		var cell := queue[next]
		next += 1
		for step in AROUND:
			var other := cell + step
			if _open.has(other) and _room.get(other, 9999) > _room[cell] + 1:
				_room[other] = _room[cell] + 1
				queue.append(other)


func _is_flat(cell: Vector2i, reach: float) -> bool:
	var cells := ceili(reach / CELL)
	var low := INF
	var high := -INF
	for x in range(-cells, cells + 1):
		for z in range(-cells, cells + 1):
			var height: float = _open.get(cell + Vector2i(x, z), low)
			low = minf(low, height)
			high = maxf(high, height)
	return high - low < 0.8 + reach * 0.16


## Longe de quem conversa, dos portais, da chegada e do centro dos lugares importantes.
func _is_quiet(at: Vector2, reach: float) -> bool:
	if at.distance_to(Vector2(_origin.x, _origin.z)) < reach + 7.0:
		return false
	for list: String in ["npcs", "portals", "pois"]:
		for entry: Dictionary in _map.map[list]:
			if at.distance_to(Vector2(entry["pos"][0], entry["pos"][2])) < reach + (8.0 if list == "portals" else 6.0):
				return false
	return _map.stash_spot == Vector2.INF or at.distance_to(_map.stash_spot) > reach + 4.0


# --- Peças -----------------------------------------------------------------------------------


func _place_large() -> void:
	var wanted: Array = _look["unique"].duplicate()
	while wanted.size() < _look["large_count"]:
		wanted.append(_look["large"][wanted.size() % _look["large"].size()])
	var number := 0
	var from := 0
	for kind: String in wanted:
		var reach: float = SetPiece.REACH[kind]
		# As peças grandes ficam espalhadas: primeiro com folga, depois onde couber.
		var found := Vector2i.MAX
		for gap: float in _look.get("gaps", [24.0, 15.0, 9.0, 4.0] if _map.terrain != null else [12.0, 6.0]):
			for i in _spots.size():
				var cell := _spots[(from + i) % _spots.size()]
				var at := Vector2(cell) * CELL
				if _map.accepts_detail(kind, at) and _room[cell] * CELL > reach * (1.0 if gap > 9.0 else 0.75) + PASSAGE and _is_spaced(at, reach, gap) and _is_flat(cell, reach) and _is_quiet(at, reach):
					found = cell
					from += i + 1
					break
			if found != Vector2i.MAX:
				break
		if found == Vector2i.MAX:
			continue
		var piece := SetPiece.create(kind, _look, number % 3)
		number += 1
		piece.position = Vector3(found.x * CELL, _lowest(found, reach * 0.6) - 0.05, found.y * CELL)
		# Quase sempre de frente para a câmera, que olha do sul.
		piece.rotation.y = _rng.randf_range(-0.6, 0.6)
		add_child(piece)
		pieces.append(piece)
		_block(piece.position.x, piece.position.z, reach)
		_add_breakables(piece)


## Barris, caixas e vasos ao lado das peças: quebram e às vezes soltam ouro.
func _add_breakables(piece: SetPiece) -> void:
	for i in _rng.randi_range(0, 3):
		var side := Vector2.from_angle(_rng.randf_range(0.2, 2.9)) * (SetPiece.REACH[piece.kind] + _rng.randf_range(-0.3, 0.6))
		var at := Vector3(piece.position.x + side.x, 0, piece.position.z + side.y)
		var cell := _cell_of(at.x, at.z)
		if _open.has(cell) and _room[cell] > 0:
			_map.add_child(Breakable.create(["barrel", "crate", "vase", "barrel2"][_rng.randi() % 4], _map.ground_point([at.x, 0.0, at.z]), _rng.randf() * TAU))


func _is_spaced(at: Vector2, reach: float, gap: float) -> bool:
	for other in pieces:
		if at.distance_to(Vector2(other.position.x, other.position.z)) < reach + SetPiece.REACH[other.kind] + gap:
			return false
	return true


func _lowest(cell: Vector2i, reach: float) -> float:
	var cells := ceili(reach / CELL)
	var low := INF
	for x in range(-cells, cells + 1):
		for z in range(-cells, cells + 1):
			low = minf(low, _open.get(cell + Vector2i(x, z), INF))
	return low


## Os baús ficam atrás das peças mais distantes da chegada.
func _place_chests() -> void:
	var info: Array = TREASURES[_map.map_id]
	var start := Vector3(_origin.x, 0, _origin.z)
	var hosts := pieces.duplicate()
	hosts.sort_custom(func(a: SetPiece, b: SetPiece) -> bool: return a.position.distance_to(start) > b.position.distance_to(start))
	for host: SetPiece in hosts:
		if chests.size() >= info[0]:
			return
		var is_near := chests.any(func(chest: CryptObject) -> bool: return chest.position.distance_to(host.position) < _look.get("chest_gap", 28.0))
		if is_near:
			continue
		for i in 12:
			var angle := -PI / 2.0 + (ceili(i / 2.0) * 0.45) * (1 if i % 2 == 0 else -1)
			var at: Vector2 = Vector2(host.position.x, host.position.z) + Vector2.from_angle(angle) * (SetPiece.REACH[host.kind] + 1.2)
			var cell := _cell_of(at.x, at.y)
			if not _open.has(cell) or _is_road(cell) or not _has_way(cell):
				continue
			var number := chests.size()
			var level: int = info[1]
			var spot := _map.ground_point([cell.x * CELL, 0.0, cell.y * CELL])
			chests.append(_map.add_chest("tesouro_%s_%d" % [_map.map_id, number], spot, 0.0, func() -> Array[Dictionary]: return _treasure(level)))
			_block(spot.x, spot.z, 1.0)
			break


## O baú precisa de chão livre ao lado.
func _has_way(cell: Vector2i) -> bool:
	var ways := 0
	for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
		if _open.has(cell + step) and not _taken.has(cell + step):
			ways += 1
	return ways >= 2 and not _taken.has(cell)


static func _treasure(level: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	var drops: Array[Dictionary] = [LootTable.gold_drop(level * rng.randi_range(18, 26))]
	drops.append(LootTable.material_drop(["gem_bless", "gem_soul"][rng.randi() % 2]))
	drops.append(LootTable.random_equipment(level, {"magic": 60, "rare": 40}, rng))
	return drops


func _place_small() -> void:
	var left: int = _look["small_count"]
	var kinds: Array = _look["small"]
	for i in _spots.size():
		if left <= 0:
			break
		var cell := _spots[i]
		if _room[cell] < 2 or _taken.has(cell) or not _is_quiet(Vector2(cell) * CELL, 0.0):
			continue
		var at := Vector3(cell.x * CELL, _open[cell] - 0.03, cell.y * CELL)
		var fitting := kinds.filter(func(one: String) -> bool: return _map.accepts_detail(one, Vector2(at.x, at.z)))
		if fitting.is_empty():
			continue
		_add_small(fitting[left % fitting.size()], at)
		_taken[cell] = true
		left -= 1


## Peças médias, sem colisão: o herói e os monstros passam por elas.
func _add_small(kind: String, at: Vector3) -> void:
	var variation := _rng.randi() % 4
	var key := "%s|%d|%s" % [kind, variation, _look["id"]]
	if not _small_meshes.has(key):
		_small_meshes[key] = _build_small(kind)
	var node := MeshInstance3D.new()
	node.mesh = _small_meshes[key]
	node.position = at
	node.rotation.y = _rng.randf() * TAU
	node.scale = Vector3.ONE * _rng.randf_range(0.85, 1.25)
	node.visibility_range_end = 48.0
	add_child(node)
	if kind == "lantern":
		Steampunk.add_halo(self, at + Vector3.UP * 0.55, _look["glow"], 2.2)
	elif kind in ["mushroom", "shard"]:
		Steampunk.add_halo(self, at + Vector3.UP * 0.4, _look["glow"], 1.7)


func _build_small(kind: String) -> Mesh:
	var body := MeshKit.begin()
	var glow := MeshKit.begin()
	var metal := MeshKit.begin()
	var stone := MeshKit.begin()
	var used := {"body": false, "glow": false, "metal": false, "stone": false}
	match kind:
		"rubble":
			used["stone"] = true
			for i in 7:
				var wide := _rng.randf_range(0.2, 0.62)
				MeshKit.box(stone, Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf() * TAU, _rng.randf_range(-0.4, 0.4))), Vector3(_rng.randf_range(-0.9, 0.9), wide * 0.2, _rng.randf_range(-0.9, 0.9))), Vector3(wide * 1.3, wide * 0.7, wide), Color.WHITE.darkened(_rng.randf() * 0.35))
		"stump":
			used["body"] = true
			MeshKit.lathe(body, [Vector2(0.62, -0.1), Vector2(0.44, 0.25), Vector2(0.4, 0.62), Vector2(0.34, 0.62)], 9, Color("#4c3a30"))
			MeshKit.lathe(body, [Vector2(0.36, 0.61), Vector2(0.0, 0.63)], 9, Color("#93714f"))
			for i in 4:
				var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 4.0 + _rng.randf() * 0.6)
				MeshKit.tube(body, [way * 0.3 + Vector3.UP * 0.2, way * 0.8 + Vector3.UP * 0.05, way * 1.15 + Vector3.DOWN * 0.1], [0.16, 0.1, 0.03], 5, Color("#46352c"))
			if _look["snow"]:
				MeshKit.lathe(body, [Vector2(0.44, 0.6), Vector2(0.36, 0.74), Vector2(0.0, 0.8)], 9, Color("#b9cbe4"))
		"scrap":
			used["metal"] = true
			metal.append_from(Steampunk.gear_mesh(0.55, 10, 0.14), 0, Transform3D(Basis.from_euler(Vector3(-1.2, 0.4, 0)), Vector3(0, 0.18, 0)))
			metal.append_from(Steampunk.gear_mesh(0.3, 8, 0.1), 0, Transform3D(Basis.from_euler(Vector3(-1.5, 0, 0)), Vector3(0.75, 0.06, 0.3)))
			MeshKit.tube(metal, [Vector3(-0.9, 0.12, 0.5), Vector3(0.1, 0.1, 0.8), Vector3(0.4, 0.3, 0.8)], [0.11, 0.11, 0.13], 7)
		"mushroom", "shard":
			used["glow"] = true
			used["body"] = kind == "mushroom"
			for i in 6:
				var spot := Vector3(_rng.randf_range(-0.6, 0.6), -0.03, _rng.randf_range(-0.6, 0.6))
				var tall := _rng.randf_range(0.2, 0.55)
				if kind == "shard":
					MeshKit.crystal(glow, spot, Vector3(spot.x * 0.7, 1.0, spot.z * 0.7).normalized(), tall * 2.0, 0.09, Color.WHITE)
				else:
					MeshKit.tube(body, [spot, spot + Vector3.UP * tall], [tall * 0.13, tall * 0.1], 5, Color("#a9b3a6"))
					MeshKit.lathe(glow, [Vector2(tall * 0.1, 0.0), Vector2(tall * 0.5, -tall * 0.08), Vector2(tall * 0.36, tall * 0.18), Vector2(0.0, tall * 0.28)], 8, Color.WHITE, spot + Vector3.UP * tall)
		"lantern":
			used["glow"] = true
			used["metal"] = true
			MeshKit.lathe(metal, [Vector2(0.24, 0.0), Vector2(0.24, 0.1), Vector2(0.16, 0.16)], 8)
			MeshKit.lathe(glow, [Vector2(0.13, 0.16), Vector2(0.17, 0.4), Vector2(0.12, 0.62)], 8)
			MeshKit.lathe(metal, [Vector2(0.24, 0.6), Vector2(0.12, 0.78), Vector2(0.0, 0.82)], 8)
			for i in 4:
				var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 4.0) * 0.19
				MeshKit.tube(metal, [way + Vector3.UP * 0.1, way + Vector3.UP * 0.64], [0.022, 0.022], 4)
		"bones":
			used["body"] = true
			for i in 8:
				var spot := Vector3(_rng.randf_range(-0.6, 0.6), 0.05, _rng.randf_range(-0.6, 0.6))
				var way := Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU) * _rng.randf_range(0.15, 0.35)
				MeshKit.tube(body, [spot - way, spot - way * 0.8, spot + way * 0.8, spot + way], [0.07, 0.035, 0.035, 0.07], 5, Color("#cdbf9f").darkened(_rng.randf() * 0.3))
			MeshKit.lathe(body, [Vector2(0.0, 0.0), Vector2(0.13, 0.05), Vector2(0.17, 0.18), Vector2(0.1, 0.3), Vector2(0.0, 0.33)], 8, Color("#cdbf9f"), Vector3(0.2, 0, 0.1))
	var mesh := ArrayMesh.new()
	if used["body"]:
		body.set_material(Surface.wood(Color.WHITE))
		body.commit(mesh)
	if used["glow"]:
		glow.set_material(MeshKit.matte(_look["glow"], 1.5))
		glow.commit(mesh)
	if used["metal"]:
		metal.set_material(Steampunk.metal_material(SetPiece.RUST))
		metal.commit(mesh)
	if used["stone"]:
		stone.set_material(MapLook.stone_material(_look["stone"], 0.34))
		stone.commit(mesh)
	return mesh


# --- Miudezas --------------------------------------------------------------------------------


## Seixos, tufos, folhas e parafusos em lotes de 32 m: milhares de peças em poucas chamadas de desenho.
func _scatter() -> void:
	for kind: String in _look["scatter"]:
		var tiles: Dictionary[Vector2i, Array] = {}
		for i in int(_look["scatter"][kind]):
			var cell := _spots[_rng.randi() % _spots.size()]
			var center := Vector2(cell) * CELL + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1))
			if _map.terrain != null and _room[cell] == 0 and (kind != "leaf" or _rng.randf() < 0.7):
				continue
			if not _map.accepts_detail(kind, center):
				continue
			# Em grupinhos, como o vento e a chuva deixam.
			for k in 3:
				var at := center + Vector2(_rng.randf_range(-0.7, 0.7), _rng.randf_range(-0.7, 0.7))
				var ground := _map.ground_point([at.x, 0.0, at.y])
				if is_nan(ground.y) or not _map.has_floor(at):
					continue
				var turn := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.6, 1.4))
				var tile := Vector2i((at / TILE).floor())
				if not tiles.has(tile):
					tiles[tile] = []
				tiles[tile].append(Transform3D(turn, ground))
		var mesh := _scatter_mesh(kind)
		for tile in tiles:
			var middle := Vector3((tile.x + 0.5) * TILE, 0, (tile.y + 0.5) * TILE)
			middle.y = (tiles[tile][0] as Transform3D).origin.y
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.use_colors = true
			batch.mesh = mesh
			batch.instance_count = tiles[tile].size()
			for i in tiles[tile].size():
				var place: Transform3D = tiles[tile][i]
				place.origin -= middle
				batch.set_instance_transform(i, place)
				var spot := place.origin + middle
				batch.set_instance_color(i, _map.detail_tint(kind, Vector2(spot.x, spot.z)).darkened(_rng.randf() * 0.45))
			var node := MultiMeshInstance3D.new()
			node.multimesh = batch
			node.position = middle
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.visibility_range_end = 46.0
			add_child(node)


func _scatter_mesh(kind: String) -> Mesh:
	var tool := MeshKit.begin()
	var material: Material
	match kind:
		"pebble":
			for i in 3:
				var wide := 0.07 + i * 0.035
				MeshKit.lathe(tool, [Vector2(wide, -0.02), Vector2(wide * 0.8, wide * 0.6), Vector2(0.0, wide * 0.8)], 6, Color.WHITE.darkened(i * 0.12), Vector3(i * 0.24 - 0.2, 0, (i % 2) * 0.22))
			material = MeshKit.matte((_look["stone"] as Color).darkened(0.25))
		"tuft":
			for i in 6:
				var way := Vector3.RIGHT.rotated(Vector3.UP, i * 1.05)
				var side := way.cross(Vector3.UP) * 0.035
				var tip := way * 0.2 + Vector3.UP * (0.3 + 0.07 * (i % 3))
				MeshKit.triangle(tool, side, tip, -side, Color.WHITE.darkened(0.1 * (i % 3)))
				MeshKit.triangle(tool, -side, tip, side, Color.WHITE.darkened(0.1 * (i % 3)))
			material = MeshKit.matte(_look["tuft"])
		"leaf", "ash":
			for i in 4:
				var at := Vector3(cos(i * 1.7) * 0.25, 0.03, sin(i * 1.7) * 0.25)
				var way := Vector3.RIGHT.rotated(Vector3.UP, i * 2.1) * 0.09
				var side := way.cross(Vector3.UP) * 0.55
				MeshKit.quad(tool, at - way, at - side + Vector3.UP * 0.02, at + way, at + side + Vector3.UP * 0.02, Color.WHITE.darkened(0.12 * i))
				MeshKit.quad(tool, at + side + Vector3.UP * 0.02, at + way, at - side + Vector3.UP * 0.02, at - way, Color.WHITE.darkened(0.12 * i))
			material = MeshKit.matte(_look["leaf"])
		"bolt":
			tool.append_from(Steampunk.gear_mesh(0.13, 8, 0.05), 0, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.2), Vector3(0, 0.05, 0)))
			MeshKit.tube(tool, [Vector3(0.2, 0.04, 0), Vector3(0.42, 0.04, 0.08)], [0.03, 0.03], 5)
			material = Steampunk.metal_material(Steampunk.BRASS.darkened(0.3))
		"shardlet":
			for i in 3:
				MeshKit.crystal(tool, Vector3(i * 0.12 - 0.1, -0.02, 0), Vector3(0.4 * (i - 1), 1.0, 0.2).normalized(), 0.3 + 0.08 * i, 0.035, Color.WHITE)
			material = MeshKit.matte(Color("#6fb4e0"), 0.3)
	tool.set_material(material)
	return tool.commit()
