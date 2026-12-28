extends GameMap
## Cidadela de Gelo Eterno: braseiros e máquinas a vapor contra a neve, em volta da catedral de cristal.

const SPAWN_POINT := Vector3(0.0, 0.0, 128.0)
const ICE_SHADER := preload("res://assets/shaders/ice.gdshader")
const ICE := Color("#7fd4ff")
const LAKE := Vector3(125, 0.05, -40)
const LAKE_RADIUS := 41.0
const CATHEDRAL := Vector2(-30, 38)
const TOWER_DOOR := Vector2(0, -252)
## Engrenagens da porta: [lado, altura, raio, dentes, giro depois de aberta].
const DOOR_GEARS := [[0.0, 5.2, 3.6, 20, 0.05], [-4.7, 7.6, 1.4, 12, -0.13], [4.7, 7.6, 1.4, 12, -0.13]]
## Os monstros não nascem em cima de quem conversa com um NPC.
const NPC_CLEARANCE := 13.0
const LAST_QUEST := "q_main_10_promised_spring"

## Chama o chefe final do Capítulo 2.
var horn: LakeHorn


func _init() -> void:
	map_id = "frostspire_citadel"
	music = "frostspire"
	spawn_point = SPAWN_POINT
	stash_spot = Vector2(SPAWN_POINT.x - 5.0, SPAWN_POINT.z + 3.0)


func _build_world() -> void:
	terrain.set_camera(player.camera_rig.camera)
	MapLook.apply(MapLook.FROSTSPIRE, terrain)
	_add_lake()
	_add_cathedral()
	_add_tower_door()
	_add_machines()
	for summon: Dictionary in map["summons"]:
		horn = LakeHorn.create(self, summon)
		add_child(horn)
	if LAST_QUEST in QuestLog.completed:
		_add_flowers()


## A primavera que chega à margem do lago com o fim do Capítulo 2.
func _add_flowers() -> void:
	var stems := MeshKit.begin()
	var petals := MeshKit.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for i in 150:
		var way := Vector2.from_angle(rng.randf() * TAU) * (LAKE_RADIUS + rng.randf_range(3.5, 9.0))
		var at := ground_point([LAKE.x + way.x, 0.0, LAKE.z + way.y])
		if is_nan(at.y) or absf(at.y) > 1.5:
			continue
		var color: Color = [Color("#ff9ad5"), Color("#ffe27a"), Color("#c9a4ff"), Color("#ffffff")][rng.randi() % 4]
		for k in 4:
			var foot := at + Vector3(rng.randf_range(-0.6, 0.6), -0.03, rng.randf_range(-0.6, 0.6))
			var tip := foot + Vector3(rng.randf_range(-0.07, 0.07), rng.randf_range(0.25, 0.5), rng.randf_range(-0.07, 0.07))
			MeshKit.tube(stems, [foot, tip], [0.018, 0.012], 3)
			MeshKit.lathe(petals, [Vector2(0.0, -0.03), Vector2(0.11, 0.04), Vector2(0.0, 0.02)], 5, color, tip)
	MeshKit.instance(self, stems, MeshKit.matte(Color("#4fbf6a"), 0.1)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var look := MeshKit.matte(Color.WHITE, 0.0)
	look.vertex_color_use_as_albedo = true
	MeshKit.instance(self, petals, look).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_lake() -> void:
	var tool := MeshKit.begin()
	tool.set_normal(Vector3.UP)
	for i in 48:
		for corner: Vector2 in [Vector2(0, 0), Vector2(i, 1), Vector2(i + 1, 1)]:
			var angle := TAU * corner.x / 48.0
			var reach := (LAKE_RADIUS + sin(angle * 5.0) * 1.6 + sin(angle * 3.0 + 1.0) * 2.2) * corner.y
			tool.set_uv(Vector2(corner.y, 0))
			tool.add_vertex(LAKE + Vector3(cos(angle), 0, sin(angle)) * reach)
	var material := ShaderMaterial.new()
	material.shader = ICE_SHADER
	MeshKit.instance(self, tool, material).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Colunas de cristal que se curvam até se encontrarem no alto, como as costelas de uma nave.
func _add_cathedral() -> void:
	var root := Node3D.new()
	root.name = "Cathedral"
	root.position = ground_point([CATHEDRAL.x, 0.0, CATHEDRAL.y])
	add_child(root)
	var stone := MeshKit.begin()
	var ice := MeshKit.begin()
	var glow := MeshKit.begin()
	var brass := MeshKit.begin()
	for i in 5:
		var z := 20.0 - i * 9.0
		for side: float in [-1.0, 1.0]:
			var foot := Vector3(side * 8.6, -0.3, z)
			MeshKit.lathe(stone, [Vector2(1.25, 0.0), Vector2(1.25, 0.7), Vector2(0.9, 1.0), Vector2(0.75, 1.5), Vector2(0.0, 1.5)], 8, Color.WHITE, foot)
			MeshKit.lathe(brass, [Vector2(0.72, 1.45), Vector2(0.9, 1.6), Vector2(0.72, 1.8)], 12, Color.WHITE, foot)
			MeshKit.tube(ice, [foot + Vector3.UP * 1.4, foot + Vector3(side * 0.3, 4.5, 0), foot + Vector3(side * -0.8, 8.0, 0), foot + Vector3(side * -4.0, 11.5, 0), Vector3(side * 0.4, 14.0, z)], [0.62, 0.5, 0.42, 0.32, 0.2], 6)
			for k in 3:
				MeshKit.crystal(glow, foot + Vector3(side * (0.9 + k * 0.2), 0.2, -0.7 + k * 0.7), Vector3(side * 0.5, 1.0, (k - 1) * 0.35).normalized(), 1.9 - k * 0.3, 0.24, Color.WHITE)
			_add_pillar_body(root, foot)
	# O fundo da nave: vitral redondo de cristal preso em um aro de latão.
	for i in 24:
		var angle := TAU * i / 24.0
		var next := TAU * (i + 1) / 24.0
		MeshKit.tube(brass, [Vector3(cos(angle) * 4.2, 5.4 + sin(angle) * 4.2, -22.0), Vector3(cos(next) * 4.2, 5.4 + sin(next) * 4.2, -22.0)], [0.28, 0.28], 6)
	for i in 12:
		var way := Vector3(cos(TAU * i / 12.0), sin(TAU * i / 12.0), 0)
		MeshKit.crystal(glow, Vector3(0, 5.4, -22.0) + way * 0.8, way, 3.2, 0.42, Color.WHITE)
	for side: float in [-1.0, 1.0]:
		MeshKit.tube(ice, [Vector3(side * 4.4, -0.3, -22), Vector3(side * 5.2, 6.0, -22), Vector3(side * 3.0, 11.0, -22), Vector3(0, 13.4, -22)], [0.8, 0.55, 0.4, 0.15], 6)
		_add_pillar_body(root, Vector3(side * 4.6, 0, -22))
	MeshKit.instance(root, stone, Surface.create("tijolo", Color("#5d6c86")))
	MeshKit.instance(root, ice, MeshKit.matte(Color("#6fa9d8"), 0.12))
	MeshKit.instance(root, glow, MeshKit.matte(ICE, 0.75))
	MeshKit.instance(root, brass, Steampunk.metal_material(Steampunk.BRASS))
	for z: float in [-17.0, 0.0, 16.0]:
		_add_glow(root, Vector3(0, 3.5, z), ICE, 13.0, 2.0)


func _add_pillar_body(parent: Node3D, at: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = 1.0
	shape.shape.height = 4.0
	shape.position = at + Vector3.UP * 2.0
	body.add_child(shape)
	parent.add_child(body)


## Porta da Torre Perdida: engrenagem gigante parada pelo gelo, no alto da escadaria.
func _add_tower_door() -> void:
	var root := Node3D.new()
	root.name = "TowerDoor"
	root.position = ground_point([TOWER_DOOR.x, 0.0, TOWER_DOOR.y])
	add_child(root)
	var stone := MeshKit.begin()
	var ice := MeshKit.begin()
	var steps := MeshKit.begin()
	MeshKit.box(stone, Transform3D(Basis(), Vector3(0, 5.0, -3.4)), Vector3(15.0, 11.0, 2.4))
	for side: float in [-1.0, 1.0]:
		MeshKit.lathe(stone, [Vector2(2.3, -0.5), Vector2(2.3, 0.9), Vector2(1.9, 1.3), Vector2(1.7, 9.0), Vector2(2.3, 10.0), Vector2(2.3, 11.4), Vector2(0.0, 14.5)], 10, Color(0.86, 0.88, 0.95), Vector3(side * 7.6, 0, -2.2))
		_add_pillar_body(root, Vector3(side * 7.6, 0, -2.2))
		for k in 4:
			MeshKit.crystal(ice, Vector3(side * (4.6 + k * 0.9), 0.0, -1.2 + k * 0.2), Vector3(side * 0.25, 1.0, 0.25).normalized(), 3.6 - k * 0.5, 0.45, Color.WHITE)
	for step in 17:
		var z := 12.6 + step * 1.05
		var height := ground_point([TOWER_DOOR.x, 0.0, TOWER_DOOR.y + z]).y - root.position.y
		MeshKit.box(steps, Transform3D(Basis(), Vector3(0, height - 0.42, z)), Vector3(9.6, 1.0, 1.05), Color.WHITE.darkened(0.42 * (step % 2)))
	MeshKit.instance(root, stone, Surface.create("tijolo", Color("#55637d")))
	MeshKit.instance(root, steps, MapLook.stone_material(Color("#dbe6f7")))
	MeshKit.instance(root, ice, MeshKit.matte(ICE, 0.45))
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(15, 6, 2.4)
	shape.position = Vector3(0, 3, -3.4)
	body.add_child(shape)
	root.add_child(body)
	_add_glow(root, Vector3(0, 4.0, 1.0), ICE, 14.0, 2.2)


func _add_glow(parent: Node3D, at: Vector3, color: Color, reach: float, energy: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.light_specular = 0.2
	light.omni_range = reach
	light.position = at
	light.distance_fade_enabled = true
	light.distance_fade_begin = 45.0
	light.distance_fade_length = 15.0
	parent.add_child(light)


func _add_machines() -> void:
	var machines := Steampunk.new()
	machines.name = "Machines"
	add_child(machines)
	for post in $Dressing.find_children("LampPost*", "", true, false):
		machines.light_lamp(post)
	for spot: Vector3 in [Vector3(38.0, 119.0, -0.6), Vector3(-12.0, 101.0, 0.0), Vector3(-17.0, 40.0, -1.5), Vector3(13.0, -200.0, 0.4)]:
		machines.add_boiler(Transform3D(Basis(Vector3.UP, spot.z), ground_point([spot.x, 0.0, spot.y])))
	machines.add_pipe(ground_point([14.0, 0.0, 101.0]) + Vector3.UP * 0.6, ground_point([26.0, 0.0, 99.6]) + Vector3.UP * 0.6)
	for spot: Vector2 in [Vector2(20, 104), Vector2(-6, 108), Vector2(-24, 66)]:
		machines.add_vent(ground_point([spot.x, 0.0, spot.y]))
	var door := ground_point([TOWER_DOOR.x, 0.0, TOWER_DOOR.y])
	var gears: Array[Node3D] = []
	for info: Array in DOOR_GEARS:
		var gear := machines.add_gear(info[2], info[3], 0.5 if info[2] > 2.0 else 0.4, Steampunk.BRASS if info[2] > 2.0 else Steampunk.COPPER, 0.0)
		gear.position = door + Vector3(info[0], info[1], -2.0)
		gears.append(gear)
	var turn := func() -> void:
		for i in gears.size():
			machines.set_speed(gears[i], DOOR_GEARS[i][4] if is_tower_open() else 0.0)
	QuestLog.changed.connect(turn)
	tree_exiting.connect(func() -> void: QuestLog.changed.disconnect(turn))
	turn.call()


## O maquinismo da porta destrava com a última missão da Cidadela.
func is_tower_open() -> bool:
	return "q_main_04_frozen_wings" in QuestLog.completed


func _on_quest_completed(quest: Dictionary) -> void:
	super(quest)
	if quest["id"] == "q_main_04_frozen_wings":
		hud.show_banner("Ao norte, a porta da Torre Perdida destravou")
	elif quest["id"] == LAST_QUEST:
		_add_flowers()


func _is_spawn_point(point: Vector3) -> bool:
	for npc: Dictionary in map["npcs"]:
		if Vector2(npc["pos"][0], npc["pos"][2]).distance_to(Vector2(point.x, point.z)) < NPC_CLEARANCE:
			return false
	return true


func _add_spawner(zone: Dictionary) -> MonsterSpawner:
	var spawner := super(zone)
	spawner.accepts = _is_spawn_point
	return spawner


## O lago congelado e a nave da catedral ficam abertos.
func is_passage(point: Vector2) -> bool:
	return point.distance_to(Vector2(LAKE.x, LAKE.z)) < LAKE_RADIUS + 4.0 or point.distance_to(CATHEDRAL) < 26.0
