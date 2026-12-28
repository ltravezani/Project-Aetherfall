class_name LostTower
extends DungeonMap
## Torre Perdida: um relógio gigante parado no dia da Queda. Três contrapesos soltam o gelo do salão de Hiberna.

const SPAWN_POINT := Vector3(0.0, 0.0, 107.0)
const ABYSS := preload("res://assets/shaders/abyss.gdshader")
const DOOR := preload("res://assets/shaders/ember_door.gdshader")
const CRACK := preload("res://assets/shaders/ember_crack.gdshader")
const ICE := Color("#7fd4ff")
const PALE := Color(0.66, 0.66, 0.9)
const DEEP := Color(0.54, 0.52, 0.84)
const WARM := Color(0.74, 0.7, 0.72)
const ARENA := Vector3(0, 0, -98)
const HALL := Vector3(0, 0, 10)
const DOOR_Z := -58.0
const CHEST_LEVEL := 28
const PRIZE_MOUNT := "mnt_winter_courser"
## Alavanca -> [lugar, giro, nome].
const LEVERS := {
	"tower_lever_west": [Vector3(-82, 0, 8), PI / 2.0, "Contrapeso do oeste"],
	"tower_lever_east": [Vector3(82, 0, 8), -PI / 2.0, "Contrapeso do leste"],
	"tower_lever_gallery": [Vector3(-52, 0, -66), 0.0, "Contrapeso da galeria"],
}
const AMBUSH := 3
## Em um eco, cada contrapeso solto vale tantas derrotas.
const ECHO_LEVER := 3

var boss: HibernaBoss
var braziers: Array[WinterBrazier] = []
## Alavancas já soltas nesta visita.
var released: Array[String] = []
var levers: Dictionary[String, CryptObject] = {}
var ambushers: Array[Monster] = []

var _door: StaticBody3D
var _door_hint_left := 0.0
var _dial_hands: Array[Node3D] = []
var _until_tick := 1.0


func _init() -> void:
	map_id = "lost_tower"
	music = "tower"
	spawn_point = SPAWN_POINT
	flame_color = Color("#8fdcff")
	echo_flame = Color("#ffb45c")


func _build_world() -> void:
	# Sempre a mesma Torre, a cada visita.
	_rng.seed = 12
	_flame_material = MonsterVisual.ethereal(Color("#1f66e0"), Color("#8fdcff"), 1.3)
	if Echoes.is_running():
		# Na lembrança a Torre ainda é quente: fogo cor de latão em vez de gelo.
		flame_color = echo_flame
		own_light = 0.25
		_flame_material = MonsterVisual.ethereal(Color("#d9671a"), Color("#ffe2a0"), 1.4)
	builder.wall_tint = Color(0.6, 0.58, 0.88)
	builder.wall_back = Color(0.28, 0.23, 0.48)
	builder.add_circle(Vector2(0, 104), 19.0, WARM)
	builder.add_room(Vector2(-8, 30), Vector2(8, 90), PALE)
	builder.add_circle(Vector2(HALL.x, HALL.z), 27.0, PALE)
	builder.add_room(Vector2(-44, 2), Vector2(-22, 14), DEEP)
	builder.add_room(Vector2(-88, -18), Vector2(-44, 34), DEEP)
	builder.add_room(Vector2(22, 2), Vector2(44, 14), WARM)
	builder.add_room(Vector2(44, -18), Vector2(88, 34), WARM)
	builder.add_room(Vector2(-8, -66), Vector2(8, -12), PALE)
	builder.add_room(Vector2(-34, -56), Vector2(-8, -46), DEEP)
	builder.add_room(Vector2(-72, -70), Vector2(-34, -34), DEEP)
	builder.add_room(Vector2(58, -38), Vector2(68, -18), WARM)
	builder.add_room(Vector2(46, -66), Vector2(80, -38), WARM)
	builder.add_circle(Vector2(ARENA.x, ARENA.z), 34.0, PALE)
	builder.build(self)
	_add_abyss()
	_add_wall_props()
	_add_columns()
	_add_pendulums()
	_add_breakables()
	_add_details()
	_add_floor_details()
	_add_dial()
	_add_levers()
	_add_chests()
	_add_throne()
	_add_door()
	# Uma patrulha guarda o Grande Mostrador.
	_add_patrol("clockwork_sentry", HALL, 17.0, 4)
	_add_echoes({"light": Color(1.0, 0.72, 0.5), "energy": 0.62, "fog": Color(0.42, 0.2, 0.12), "density": 0.01})


## Corredores, salões redondos, alavancas e a frente dos baús ficam livres.
func is_passage(point: Vector2) -> bool:
	for lever: Array in LEVERS.values():
		if point.distance_to(Vector2(lever[0].x, lever[0].z)) < 7.0:
			return true
	return absf(point.x) < 9.5 and point.y < 90.0 or point.distance_to(Vector2(ARENA.x, ARENA.z)) < 35.0 \
			or point.distance_to(Vector2(HALL.x, HALL.z)) < 28.0 or point.distance_to(Vector2(0, 104)) < 14.0 \
			or absf(point.y - 8.0) < 7.0 and absf(point.x) < 52.0 or absf(point.y + 51.0) < 6.0 and point.x > -42.0 and point.x < 0.0 \
			or absf(point.x - 63.0) < 6.0 and point.y < -10.0 and point.y > -46.0 or point.distance_to(Vector2(63, -62)) < 6.0


func _add_spawner(zone: Dictionary) -> MonsterSpawner:
	var spawner := super(zone)
	spawner.accepts = _is_spawn_point
	if Echoes.is_running():
		spawner.level = PlayerSession.echo["level"]
		spawner.more_elites = Echoes.value("elite_chance")
	return spawner


func _is_spawn_point(point: Vector3) -> bool:
	return builder.is_floor(point, 1.6) and absf(point.x) > 24.0


## Zona de caça que não está em maps.json: uma segunda, da mesma espécie.
func _add_patrol(id: String, at: Vector3, reach: float, count: int) -> void:
	var spawner := MonsterSpawner.new()
	spawner.setup({"monster_id": id, "radius": reach, "max_alive": count}, null)
	spawner.position = at
	spawner.accepts = func(point: Vector3) -> bool: return builder.is_floor(point, 1.6) and point.distance_to(at) > 8.0
	spawner.monster_died.connect(_on_monster_died)
	spawner.monster_spawned.connect(_on_monster_spawned)
	add_child(spawner)
	spawner.name = "Patrulha"
	spawners[id + "_patrol"] = spawner


func _process(delta: float) -> void:
	super(delta)
	_door_hint_left -= delta
	if is_door_closed() and _door_hint_left <= 0.0 and player.global_position.distance_to(_door.global_position) < 5.0:
		_door_hint_left = 5.0
		hud.show_notice("Selo intacto. Faltam %d derrotas; cada contrapeso solto vale %d" % [maxi(0, int(echo_rules()["kills"]) - echo_kills), ECHO_LEVER] if Echoes.is_running() else "O gelo não cede. Contrapesos soltos: %d de 3" % released.size())
	_until_tick -= delta
	if _until_tick <= 0.0:
		_until_tick = 1.0
		_tick()


# --- Cenário ---------------------------------------------------------------------------------


## Lá embaixo, névoa e as engrenagens do relógio, grandes como casas.
func _add_abyss() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(420, 420)
	var material := ShaderMaterial.new()
	material.shader = ABYSS
	plane.material = material
	var abyss := MeshInstance3D.new()
	abyss.name = "Abismo"
	abyss.mesh = plane
	abyss.position = Vector3(0, -22.0, -10)
	add_child(abyss)
	var works := Steampunk.new()
	works.name = "Maquinismo"
	add_child(works)
	# [x, z, fundura, raio, dentes, cor, giro]
	for info: Array in [
		[-34, 78, -9, 17.0, 26, Steampunk.BRASS, 0.05], [37, 74, -11, 20.0, 30, Steampunk.COPPER, -0.042], [-36, 46, -13, 13.0, 20, Steampunk.IRON, -0.066],
		[34, -34, -10, 15.0, 24, Steampunk.BRASS, 0.055], [-30, -30, -12, 14.0, 22, Steampunk.COPPER, -0.06], [62, 62, -14, 18.0, 28, Steampunk.IRON, 0.05],
		[-68, 58, -10, 18.0, 28, Steampunk.COPPER, -0.05], [-60, -100, -11, 21.0, 32, Steampunk.BRASS, 0.04], [62, -102, -12, 23.0, 34, Steampunk.COPPER, -0.038],
		[108, 10, -12, 17.0, 26, Steampunk.BRASS, 0.05], [-110, 6, -13, 18.0, 28, Steampunk.IRON, 0.05], [100, -52, -10, 14.0, 22, Steampunk.COPPER, -0.06],
	]:
		var gear := works.add_gear(info[3], info[4], 1.6, (info[5] as Color).lerp(Color(0.2, 0.3, 0.5), 0.35), info[6])
		gear.position = Vector3(info[0], info[2], info[1])
		gear.rotation.x = -PI / 2.0
		(gear as MeshInstance3D).visibility_range_end = 90.0


## Tochas de fogo azul, vitrais de gelo e engrenagens paradas ao longo das paredes.
func _add_wall_props() -> void:
	var machines := Steampunk.new()
	machines.name = "Machines"
	add_child(machines)
	var frame := MeshKit.begin()
	var pane := MeshKit.begin()
	var icicles := MeshKit.begin()
	for wall in builder.walls:
		var from: Vector3 = wall["from"]
		var to: Vector3 = wall["to"]
		var length := from.distance_to(to)
		if wall["side"] == "s" or length < 6.0:
			continue
		var inward: Vector3 = wall["inward"]
		var yaw := atan2(inward.x, inward.z)
		var facing := Basis(Vector3.UP, yaw)
		var height := DungeonBuilder.wall_height(wall["side"])
		var count := maxi(1, floori(length / 7.0))
		for i in count:
			var point := from.lerp(to, (i + 0.5) / count)
			match i % 3:
				0:
					_add_torch(point + inward * 0.3 + Vector3.UP * 2.1, yaw)
				1:
					_add_window(frame, pane, Transform3D(facing, point + inward * 0.16 + Vector3.UP * (height - 2.0)))
				2:
					var gear := machines.add_gear(1.15, 14, 0.2, Steampunk.BRASS, 0.0 if i % 2 == 0 else 0.3)
					gear.transform = Transform3D(facing, point + inward * 0.35 + Vector3.UP * 2.2)
		# Pingentes de gelo no alto da parede.
		for i in floori(length * 1.1):
			var at := from.lerp(to, _rng.randf()) + inward * _rng.randf_range(0.02, 0.2) + Vector3.UP * (height + 0.05)
			MeshKit.crystal(icicles, at, Vector3.DOWN, _rng.randf_range(0.3, 1.1), _rng.randf_range(0.05, 0.12), Color.WHITE)
		machines.add_wall_pipe(from + inward * 0.4 + Vector3.UP * 0.9, to + inward * 0.4 + Vector3.UP * 0.9)
	MeshKit.instance(self, frame, Steampunk.metal_material(Steampunk.BRASS)).name = "Vitrais"
	MeshKit.instance(self, pane, MeshKit.matte(ICE, 0.9))
	MeshKit.instance(self, icicles, MeshKit.matte(Color("#a9d6f5"), 0.25)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for spot: Vector3 in [Vector3(-15, 0, 110), Vector3(15, 0, 110), Vector3(85.5, 0, 28), Vector3(85.5, 0, -12), Vector3(-85.5, 0, -12)]:
		machines.add_boiler(Transform3D(Basis(Vector3.UP, -signf(spot.x) * PI / 2.0), spot), 1.2)
	for spot: Vector3 in [Vector3(4, 0, 94), Vector3(54, 0, 20), Vector3(70, 0, -4), Vector3(3, 0, -30)]:
		machines.add_vent(spot)


## Rosácea de gelo em aro de latão, como a da Catedral.
func _add_window(frame: SurfaceTool, pane: SurfaceTool, place: Transform3D) -> void:
	MeshKit.hoop(frame, place.origin, 1.15, 0.1, 0.0, TAU, place.basis)
	MeshKit.hoop(frame, place.origin, 0.3, 0.07, 0.0, TAU, place.basis)
	for i in 8:
		var way := place.basis * Vector3(sin(TAU * i / 8.0), cos(TAU * i / 8.0), 0.0)
		MeshKit.crystal(pane, place.origin + way * 0.3, way, 0.82, 0.19, Color.WHITE if i % 2 == 0 else Color(0.72, 0.62, 1.0))


func _add_columns() -> void:
	for z: float in [82, 70, 58, 46, -20, -34, -62]:
		for side: float in [-6.6, 6.6]:
			_add_column("column2", Vector3(side, 0, z))
	for i in 8:
		var angle := TAU * (i + 0.5) / 8.0
		_add_column("column", HALL + Vector3(sin(angle) * 21.0, 0, cos(angle) * 21.0))
	for i in 12:
		var angle := TAU * (i + 0.5) / 12.0
		_add_column("column", ARENA + Vector3(sin(angle) * 29.0, 0, cos(angle) * 29.0))
	for corner: Vector2 in [Vector2(-80, -10), Vector2(-52, -10), Vector2(-80, 26), Vector2(-52, 26), Vector2(80, -10), Vector2(52, -10), Vector2(80, 26), Vector2(52, 26), Vector2(-66, -40), Vector2(-40, -40), Vector2(-66, -64), Vector2(-40, -64), Vector2(52, -44), Vector2(74, -44)]:
		_add_column("column2", Vector3(corner.x, 0, corner.y))


## Quatro pêndulos no corredor da entrada e um guardando o cofre.
func _add_pendulums() -> void:
	for info: Array in [[Vector3(0, 0, 76), 0.0], [Vector3(0, 0, 64), 0.9], [Vector3(0, 0, 52), 1.8], [Vector3(0, 0, 40), 2.7], [Vector3(63, 0, -29), 0.0]]:
		var pendulum := ClockPendulum.new()
		pendulum.position = info[0]
		pendulum.phase = info[1]
		add_child(pendulum)


func _add_breakables() -> void:
	const KINDS: PackedStringArray = ["barrel", "barrel2", "crate", "vase"]
	const GROUPS := [
		[-86, 32, 1, -1], [-46, 32, -1, -1], [-86, -16, 1, 1], [46, 32, 1, -1], [86, 32, -1, -1], [46, -16, 1, 1], [70, 32, -1, -1],
		[-70, -36, 1, -1], [-36, -36, -1, -1], [78, -64, -1, 1], [48, -64, 1, 1], [78, -40, -1, -1], [6, -40, -1, 1], [-6, -26, 1, 1],
	]
	for group: Array in GROUPS:
		for i in 4:
			var offset := Vector3((i % 2) * 1.35 * group[2], 0, floori(i / 2.0) * 1.35 * group[3])
			if i < 3 or _rng.randf() < 0.5:
				var kind := KINDS[_rng.randi() % KINDS.size()]
				add_child(Breakable.create(Breakable.SUPPLIES if i == 0 and GROUPS.find(group) % 4 == 1 else kind, Vector3(group[0], 0, group[1]) + offset, _rng.randf() * TAU))


## Braseiros quentes onde se pode descansar e cristais que brotaram junto às paredes.
func _add_details() -> void:
	for at: Vector3 in [Vector3(-10, 0, 96), Vector3(11, 0, 96), Vector3(-66, 0, 22), Vector3(66, 0, 22), Vector3(-46, 0, -44), Vector3(63, 0, -50)]:
		_piece("woodfire", at, _rng.randf() * TAU).scale = Vector3.ONE * 1.3
		_add_box(at, Vector3(0.9, 0.8, 0.9))
		_add_light(at + Vector3.UP * 1.4, 12.0, 2.3, Color("#ffa050"))
	for i in 4:
		var angle := TAU * (i + 0.5) / 4.0
		var brazier := WinterBrazier.create(ARENA + Vector3(sin(angle) * 18.0, 0, cos(angle) * 18.0))
		add_child(brazier)
		braziers.append(brazier)
	var ice := MeshKit.begin()
	var frozen := MeshKit.begin()
	for i in 420:
		var at := Vector3(_rng.randf_range(-88, 88), 0, _rng.randf_range(-132, 122))
		# Só na beirada: chão perto, mas não em volta toda.
		if not builder.is_floor(at, 0.8) or builder.is_floor(at, 2.6):
			continue
		for k in 3 + _rng.randi() % 3:
			var way := Vector3(_rng.randf_range(-0.6, 0.6), 1.0, _rng.randf_range(-0.6, 0.6)).normalized()
			MeshKit.crystal(ice if i % 4 else frozen, at + Vector3(_rng.randf_range(-0.4, 0.4), -0.1, _rng.randf_range(-0.4, 0.4)), way, _rng.randf_range(0.5, 1.7), _rng.randf_range(0.1, 0.24), Color.WHITE)
	MeshKit.instance(self, ice, MeshKit.matte(Color("#6fb0dd"), 0.2))
	MeshKit.instance(self, frozen, MeshKit.matte(ICE, 0.7))


## Rachaduras com luz fria, engrenagens embutidas e montes de neve que entraram pelos vitrais.
func _add_floor_details() -> void:
	var crack := ShaderMaterial.new()
	crack.shader = CRACK
	crack.set_shader_parameter("color", Color("#3a9dff"))
	crack.set_shader_parameter("hot", Color("#d8f4ff"))
	var snow := MeshKit.begin()
	for i in 150:
		var at := Vector3(_rng.randf_range(-88, 88), 0.02 + i * 0.0002, _rng.randf_range(-132, 122))
		var side := _rng.randf_range(6.0, 11.0)
		if i < 75 and builder.is_floor(at, side * 0.42):
			var plane := PlaneMesh.new()
			plane.size = Vector2.ONE * side
			plane.material = crack
			_add_flat(plane, at)
		elif i >= 75 and builder.is_floor(at, 1.0) and not builder.is_floor(at, 3.6):
			# Só junto às paredes: três montinhos que se misturam.
			for k in 3:
				var radius := _rng.randf_range(0.7, 1.5)
				var foot := Vector3(at.x + _rng.randf_range(-0.9, 0.9), 0, at.z + _rng.randf_range(-0.9, 0.9))
				MeshKit.lathe(snow, [Vector2(radius, -0.03), Vector2(radius * 0.8, 0.1), Vector2(radius * 0.45, 0.24), Vector2(0.0, 0.3)], 11, Color.WHITE.darkened(0.1 * k), foot)
	MeshKit.instance(self, snow, MeshKit.matte(Color("#aebfdc"))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for spot: Array in [[Vector3(0, 0, 104), 6.0], [Vector3(-66, 0, 8), 5.0], [Vector3(66, 0, 8), 5.4], [Vector3(-53, 0, -52), 4.4], [Vector3(63, 0, -54), 4.0], [Vector3(0, 0, -40), 3.0]]:
		_add_floor_gear(spot[0], spot[1])


func _add_floor_gear(at: Vector3, radius: float) -> void:
	for ring: Array in [[1.0, Color(0.23, 0.23, 0.27), 24, 0.012], [0.62, Steampunk.BRASS, 14, 0.03]]:
		var gear := _add_flat(Steampunk.gear_mesh(radius * ring[0], ring[2], 0.05), at + Vector3.UP * ring[3])
		gear.rotation = Vector3(-PI / 2.0, _rng.randf() * TAU, 0.0)
		gear.material_override = Steampunk.metal_material((ring[1] as Color).darkened(0.35))


## Mostrador de relógio no chão: aros, doze marcas e dois ponteiros. O do salão central anda; o da arena está parado.
func _add_dial() -> void:
	for face: Array in [[HALL, 15.0], [ARENA, 25.0]]:
		var center: Vector3 = face[0]
		var radius: float = face[1]
		var brass := MeshKit.begin()
		var glow := MeshKit.begin()
		for share: float in [1.0, 0.86, 0.3]:
			_flat_ring(brass, radius * share, 0.22 if share > 0.9 else 0.12)
		for i in 60:
			var is_hour := i % 5 == 0
			var basis := Basis(Vector3.UP, -TAU * i / 60.0)
			var size := Vector3(0.42, 0.03, radius * 0.1) if is_hour else Vector3(0.1, 0.03, radius * 0.035)
			MeshKit.box(glow if is_hour else brass, Transform3D(basis, basis * Vector3(0, 0.035, -radius * 0.93)), size)
		var root := Node3D.new()
		root.position = center
		add_child(root)
		MeshKit.instance(root, brass, Steampunk.metal_material(Steampunk.BRASS)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		MeshKit.instance(root, glow, MeshKit.matte(ICE, 0.8)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for hand: Array in [[radius * 0.8, 0.34, 0.075], [radius * 0.5, 0.5, 0.05]]:
			var tool := MeshKit.begin()
			var length: float = hand[0]
			var width: float = hand[1]
			for k in 6:
				var share := k / 6.0
				MeshKit.box(tool, Transform3D(Basis(), Vector3(0, 0, -length * (share + 0.083))), Vector3(width * (1.0 - share * 0.75) * (1.7 if k == 4 else 1.0), 0.04, length / 6.0 + 0.02))
			var pointer := MeshKit.instance(root, tool, Steampunk.metal_material(Steampunk.BRASS.lightened(0.25)))
			pointer.position.y = hand[2]
			pointer.rotation.y = _rng.randf() * TAU
			pointer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if center == HALL:
				_dial_hands.append(pointer)


func _flat_ring(tool: SurfaceTool, radius: float, width: float) -> void:
	const SIDES := 72
	for i in SIDES:
		var a := Vector3(sin(TAU * i / SIDES), 0, cos(TAU * i / SIDES))
		var b := Vector3(sin(TAU * (i + 1) / SIDES), 0, cos(TAU * (i + 1) / SIDES))
		var lift := Vector3.UP * 0.03
		MeshKit.quad(tool, a * (radius - width) + lift, b * (radius - width) + lift, b * (radius + width) + lift, a * (radius + width) + lift)


## O relógio emperra: o ponteiro treme e volta. Com cada contrapeso solto, ele anda um pouco mais.
func _tick() -> void:
	var step := TAU / 60.0
	for i in _dial_hands.size():
		var hand := _dial_hands[i]
		var from := hand.rotation.y
		var tween := hand.create_tween()
		tween.tween_property(hand, "rotation:y", from - step * (1.0 if i == 0 else 0.2), 0.09)
		if released.is_empty():
			tween.tween_property(hand, "rotation:y", from, 0.25)
	if player.global_position.distance_to(HALL) < 26.0:
		Sfx.play("tick", _dial_hands[0], -14.0, 0.02)


# --- Contrapesos -----------------------------------------------------------------------------


func _add_levers() -> void:
	for id: String in LEVERS:
		var info: Array = LEVERS[id]
		var lever := CryptObject.create(id, "soltar o contrapeso", info[0], Vector3(1.6, 2.2, 1.6))
		lever.rotation.y = info[1]
		add_child(lever)
		levers[id] = lever
		var iron := MeshKit.begin()
		MeshKit.box(iron, Transform3D(Basis(), Vector3(0, 0.25, 0)), Vector3(1.7, 0.5, 1.2))
		for side: float in [-1.0, 1.0]:
			MeshKit.box(iron, Transform3D(Basis(), Vector3(side * 0.62, 1.5, -0.35)), Vector3(0.24, 3.0, 0.3))
		MeshKit.box(iron, Transform3D(Basis(), Vector3(0, 3.05, -0.35)), Vector3(1.6, 0.26, 0.36))
		MeshKit.instance(lever, iron, Steampunk.metal_material(Steampunk.IRON))
		var gear := MeshInstance3D.new()
		gear.name = "Roda"
		gear.mesh = Steampunk.gear_mesh(0.62, 14, 0.16)
		gear.material_override = Steampunk.metal_material(Steampunk.BRASS)
		gear.position = Vector3(0, 2.2, -0.32)
		lever.add_child(gear)
		# O peso: cilindro de latão preso por uma corrente, congelado no alto.
		var weight := MeshKit.begin()
		MeshKit.tube(weight, [Vector3(0, 1.5, 0), Vector3(0, 0.55, 0)], [0.05, 0.05], 6)
		MeshKit.lathe(weight, [Vector2(0.0, -0.45), Vector2(0.24, -0.36), Vector2(0.34, -0.2), Vector2(0.34, 0.4), Vector2(0.2, 0.52), Vector2(0.0, 0.55)], 14)
		var hung := MeshKit.instance(lever, weight, Steampunk.metal_material(Steampunk.COPPER))
		hung.name = "Peso"
		hung.position = Vector3(0, 1.75, 0.05)
		var arm := MeshKit.begin()
		MeshKit.tube(arm, [Vector3.ZERO, Vector3(0, 0.95, 0)], [0.05, 0.04], 7)
		MeshKit.lathe(arm, [Vector2(0.0, 1.12), Vector2(0.1, 1.04), Vector2(0.1, 0.96), Vector2(0.0, 0.9)], 10)
		var handle := MeshKit.instance(lever, arm, Steampunk.metal_material(Color("#c4cede")))
		handle.name = "Cabo"
		handle.position = Vector3(0.62, 0.5, 0.45)
		handle.rotation.x = -0.6
		var ice := MeshKit.begin()
		for k in 7:
			var way := Vector3(sin(TAU * k / 7.0) * 0.55, 1.0, cos(TAU * k / 7.0) * 0.55).normalized()
			MeshKit.crystal(ice, Vector3(sin(TAU * k / 7.0) * 0.6, 0.4, cos(TAU * k / 7.0) * 0.4), way, 0.9 + 0.35 * (k % 2), 0.13, Color.WHITE)
		MeshKit.instance(lever, ice, MeshKit.matte(ICE, 0.7)).name = "Gelo"
		var front := Basis(Vector3.UP, info[1]) * Vector3(0, 2.4, 1.6)
		_add_light(info[0] + front, 8.0, 2.2, ICE)
		var label := Label3D.new()
		label.name = "Nome"
		label.text = info[2]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = UiStyle.font_size(42)
		label.outline_size = 14
		label.pixel_size = 0.007
		label.modulate = Color("#a8e6ff")
		label.position.y = 3.8
		label.visibility_range_end = 26.0
		lever.add_child(label)
		lever.used.connect(release.bind(id))


## Solta um contrapeso: o relógio bate e as sentinelas em volta acordam.
func release(id: String) -> void:
	if id in released:
		return
	released.append(id)
	var lever := levers[id]
	lever.set_usable(false)
	(lever.get_node("Nome") as Label3D).modulate = Color("#ffd9a0")
	lever.get_node("Gelo").queue_free()
	Vfx.shockwave(self, lever.position, 5.0, Color(0.6, 0.9, 1.0, 0.95), 0.5)
	Sfx.play("break", lever, -4.0)
	Sfx.play_ui("bell", self, -8.0)
	var tween := lever.create_tween().set_parallel()
	tween.tween_property(lever.get_node("Cabo"), "rotation:x", 0.7, 0.3).set_trans(Tween.TRANS_BACK)
	tween.tween_property(lever.get_node("Peso"), "position:y", 0.95, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE)
	tween.tween_property(lever.get_node("Roda"), "rotation:z", TAU * 2.0, 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	hud.show_banner("Contrapeso solto: %d de 3" % released.size())
	player.camera_rig.shake(0.25)
	_ambush(lever)
	if Echoes.is_running():
		_count_for_echo(ECHO_LEVER)
	elif released.size() == LEVERS.size():
		_open_door()


func _ambush(lever: CryptObject) -> void:
	for i in AMBUSH:
		var way := (lever.basis.z).rotated(Vector3.UP, (i - 1) * 0.8)
		var monster := MonsterSpawner.create("clockwork_sentry", lever.position + lever.basis.z * 8.0, 20.0, PlayerSession.echo.get("level", 0))
		Echoes.prepare(monster)
		monster.hunt(24.0)
		monster.position = lever.position + way * 8.0 + Vector3.UP * 0.1
		monster.died.connect(_on_ambusher_died)
		add_child(monster)
		ambushers.append(monster)
		Vfx.shockwave(self, monster.position, 1.8, Color(1.0, 0.75, 0.35, 0.95), 0.5)


func _on_ambusher_died(monster: Monster) -> void:
	ambushers.erase(monster)
	_on_monster_died(monster)


# --- Baús, selo e chefe ----------------------------------------------------------------------


func _add_chests() -> void:
	add_chest("chest_tower_vault", Vector3(63, 0, -62), 0.0, func() -> Array[Dictionary]:
		return [LootTable.gold_drop(2600), LootTable.material_drop("gem_chaos"), LootTable.material_drop("mat_star_crystal"), LootTable.random_equipment(CHEST_LEVEL, {"excellent": 1.0}, _rng)], true, true)
	_add_hoard(Vector3(63, 0, -62), 0.0)
	add_chest("chest_tower_counterweights", Vector3(-66, 0, 31), PI, func() -> Array[Dictionary]:
		return [LootTable.gold_drop(1800), LootTable.material_drop("gem_soul"), LootTable.material_drop("mat_protection"), LootTable.random_equipment(CHEST_LEVEL, {"rare": 0.7, "excellent": 0.3}, _rng)])
	# A bancada do Isidro, a dos autômatos e a da galeria.
	_add_table(Vector3(-12, 0, 107), 0.3, ["candles", "keyring"])
	_add_table(Vector3(58, 0, 27), -0.2, ["keyring", "candles"])
	_add_table(Vector3(-58, 0, -62), 0.5, ["candles", "plate_food"])
	for spot: Array in [[Vector3(85.6, 0, 20), -PI / 2.0], [Vector3(13, 0, 114), -0.8]]:
		_salvage("keg_decorated", spot[0], spot[1], 0.72)
		_add_box(spot[0], Vector3(1.6, 1.4, 1.6))


## Trono vazio no fundo do salão, com uma engrenagem parada atrás.
func _add_throne() -> void:
	var root := Node3D.new()
	root.name = "Trono"
	root.position = ARENA + Vector3(0, 0, -29.5)
	add_child(root)
	var stone := MeshKit.begin()
	MeshKit.box(stone, Transform3D(Basis(), Vector3(0, 0.2, 1.0)), Vector3(6.0, 0.4, 4.2))
	MeshKit.box(stone, Transform3D(Basis(), Vector3(0, 0.55, 0.4)), Vector3(4.2, 0.4, 2.8))
	MeshKit.box(stone, Transform3D(Basis(), Vector3(0, 1.3, 0.2)), Vector3(2.0, 1.2, 1.6))
	MeshKit.box(stone, Transform3D(Basis(Vector3.RIGHT, -0.08), Vector3(0, 3.0, -0.75)), Vector3(2.2, 4.4, 0.5))
	for side: float in [-1.0, 1.0]:
		MeshKit.box(stone, Transform3D(Basis(), Vector3(side * 1.05, 1.9, 0.2)), Vector3(0.3, 0.9, 1.6))
	MeshKit.instance(root, stone, MapLook.stone_material(Color("#7f8fb4"), 0.4))
	var ice := MeshKit.begin()
	for i in 11:
		var angle := (i - 5) * 0.27
		MeshKit.crystal(ice, Vector3(sin(angle) * 1.2, 4.2 + cos(angle) * 0.7, -0.8), Vector3(sin(angle), cos(angle), 0.0), 3.2 - absf(i - 5) * 0.32, 0.26, Color.WHITE)
	for side: float in [-1.0, 1.0]:
		for k in 4:
			MeshKit.crystal(ice, Vector3(side * (2.2 + k * 0.5), 0.2, 1.4 - k * 0.6), Vector3(side * 0.35, 1.0, 0.15).normalized(), 2.4 - k * 0.35, 0.26, Color.WHITE)
	MeshKit.instance(root, ice, MeshKit.matte(ICE, 0.65))
	var gear := MeshInstance3D.new()
	gear.mesh = Steampunk.gear_mesh(3.4, 22, 0.35)
	gear.material_override = Steampunk.metal_material(Steampunk.BRASS)
	gear.position = Vector3(0, 4.6, -1.5)
	root.add_child(gear)
	_add_box(root.position + Vector3(0, 0, 0.2), Vector3(4.4, 5.0, 3.4))
	_add_light(root.position + Vector3(0, 4.0, 3.0), 16.0, 2.6, ICE)
	for x: float in [-24.0, 24.0]:
		_add_light(ARENA + Vector3(x, 3.4, 0), 16.0, 1.5, ICE)


func _add_door() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(16, 5)
	var material := ShaderMaterial.new()
	material.shader = DOOR
	material.set_shader_parameter("low", Color("#1f5fd0"))
	material.set_shader_parameter("high", Color("#d6f4ff"))
	quad.material = material
	var veil := MeshInstance3D.new()
	veil.mesh = quad
	veil.position.y = 2.5
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_door = _add_box(Vector3(0, 0, DOOR_Z), Vector3(16, 9, 0.8))
	_door.name = "Selo"
	_door.collision_layer |= DungeonBuilder.WALL_LAYER
	_door.add_child(veil)
	var ice := MeshKit.begin()
	for i in 22:
		var x := -7.6 + i * 0.72
		MeshKit.crystal(ice, Vector3(x, -0.2, _rng.randf_range(-0.25, 0.25)), Vector3(_rng.randf_range(-0.2, 0.2), 1.0, 0.0).normalized(), _rng.randf_range(1.2, 3.6), _rng.randf_range(0.2, 0.36), Color.WHITE)
	MeshKit.instance(_door, ice, MeshKit.matte(ICE, 0.4)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func is_door_closed() -> bool:
	return _door.visible


func _open_door() -> void:
	if not is_door_closed():
		return
	_door.hide()
	_door.collision_layer = 0
	hud.show_banner("O relógio bate. O Salão da Regente se abriu")
	Sfx.play_ui("crystal", self)


func _on_monster_spawned(monster: Monster) -> void:
	if monster is not HibernaBoss:
		return
	boss = monster
	boss.braziers = braziers
	boss.engaged.connect(func() -> void:
		GameAudio.play_music("hiberna")
		hud.track_boss(boss)
		hud.show_banner("Hiberna, a Regente do Inverno"))
	boss.disengaged.connect(func() -> void:
		GameAudio.play_music(music)
		hud.hide_boss()
		weather.set_strong(false)
		_track_echo())
	boss.phase_changed.connect(func(phase: int) -> void:
		if phase == 2:
			weather.set_strong(true)
		hud.show_banner(["", "Fase 2: os ponteiros andam a cada tique", "Fase final: corra para o braseiro aceso"][phase]))
	boss.died.connect(_on_boss_died)


func _on_boss_died(_monster: Monster) -> void:
	GameAudio.play_music(music)
	hud.hide_boss()
	weather.set_strong(false)
	if PRIZE_MOUNT in Inventory.mounts:
		hud.show_banner("Hiberna foi derrotada")
	else:
		hud.show_banner("Hiberna foi derrotada\nO Corcel do Inverno agora segue você")
		Inventory.add_mount(PRIZE_MOUNT)
	if Echoes.is_running():
		_finish_echo("boss_hiberna_winter_regent", ARENA + Vector3(0, 0, 9), ARENA + Vector3(-9, 0, 13))
	# Atalho de volta, para não atravessar a Torre inteira.
	if not has_node("Atalho"):
		_add_portal({"to_map": "frostspire_citadel", "label": "Voltar à Cidadela", "pos": [0, 0, -78]})
		get_child(-1).name = "Atalho"
