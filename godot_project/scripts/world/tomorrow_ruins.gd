class_name TomorrowRuins
extends GameMap
## Ruínas do Amanhã: Valen cem anos depois. Vésper, a cidade murada dos refugiados, fica ao sul; a praça do Sineiro, no
## meio; em volta, a Fornalha Negra, o Jardim de Vidro e o Arquivo das Horas, cada um com o próprio ar.

const SPAWN_POINT := Vector3(0.0, 0.0, 236.0)
const CITY := Vector2(0, 205)
const CITY_RADIUS := 64.0
const PLAZA := Vector2(0, 15)
const CRATER := Vector2(0, -372)
const ARCHIVE := Vector2(0, -200)
const LAST_QUEST := "q_main_20_last_hour"
const NPC_CLEARANCE := 13.0
## Arenas e praças que ficam sem peças no caminho: x, z, raio.
const OPEN_GROUND: Array[Vector3] = [
	Vector3(0, 205, 65), Vector3(0, 15, 35), Vector3(-335, -50, 31), Vector3(330, -50, 31), Vector3(130, -285, 31), Vector3(0, -372, 38), Vector3(0, 372, 12),
	Vector3(0, 106, 19), Vector3(-212, 62, 19), Vector3(212, 62, 19), Vector3(0, -106, 18), Vector3(0, -200, 40), Vector3(-215, -156, 11),
]
const EMBER := Color("#ff8a3c")
const SAP := Color("#58f0d4")
const HOUR := Color("#8fb4ff")
const VIOLET := Color("#b07aff")
const LAMP := Color("#ffc07a")
const HAND_BANNERS := {
	"boss_hand_hours": ["Primor, o Ponteiro das Horas", "Fase 2: o mostrador gira. Fique na fatia apagada", "Fase final: a fornalha transborda"],
	"boss_hand_minutes": ["Verdana, o Ponteiro dos Minutos", "Fase 2: a seiva toma o chão", "Fase final: o jardim inteiro floresce"],
	"boss_hand_seconds": ["Instante, o Ponteiro dos Segundos", "Fase 2: ele some entre um tique e outro", "Fase final: o tempo dele acaba com o seu"],
}

## Chama o chefe final do Capítulo 3.
var gong: NoonGong
var square: RingerSquare
var air := BiomeAir.new()

var _rings: Array[Node3D] = []


func _init() -> void:
	map_id = "tomorrow_ruins"
	music = "tomorrow"
	spawn_point = SPAWN_POINT
	stash_spot = Vector2(9.0, 242.0)


func _build_world() -> void:
	terrain.set_camera(player.camera_rig.camera)
	MapLook.apply(MapLook.TOMORROW, terrain)
	_add_air()
	_add_lights()
	_add_machines()
	_add_floor_dial(PLAZA, 25.0, 3, EMBER)
	_add_floor_dial(CRATER, 31.0, 12, VIOLET)
	_add_floating_books()
	for summon: Dictionary in map["summons"]:
		gong = NoonGong.create(self, summon)
		add_child(gong)
	for data: Dictionary in map["world_bosses"]:
		square = RingerSquare.create(self, data)
		add_child(square)


func _add_air() -> void:
	air.setup(self, $Sun)
	air.base = {"fog": Color(0.17, 0.13, 0.26), "ambient": Color(0.44, 0.41, 0.66), "sun": Color(0.78, 0.72, 1.0)}
	air.biomes = [
		{"places": [[Vector2(-268, 62), 105.0], [Vector2(-335, -50), 85.0]], "fog": Color(0.27, 0.12, 0.12), "ambient": Color(0.62, 0.47, 0.52), "sun": Color(1.0, 0.78, 0.66), "sound": "ambient_foundry"},
		{"places": [[Vector2(268, 62), 105.0], [Vector2(330, -50), 85.0]], "fog": Color(0.06, 0.22, 0.24), "ambient": Color(0.34, 0.58, 0.62), "sun": Color(0.68, 0.98, 0.94), "sound": "ambient_garden"},
		{"places": [[ARCHIVE, 90.0], [Vector2(130, -285), 85.0], [CRATER, 75.0]], "fog": Color(0.12, 0.13, 0.34), "ambient": Color(0.42, 0.46, 0.82), "sun": Color(0.74, 0.8, 1.0), "sound": "ambient_archive"},
	]
	add_child(air)


## Cor do bioma em que uma luz está.
func _tone_at(point: Vector2) -> Color:
	for i in air.biomes.size():
		if air.weight_at(i, point) > 0.3:
			return [EMBER, SAP, HOUR][i]
	return LAMP


func _add_lights() -> void:
	const GLOWS := {
		"VesObelisk": [Vector3(0, 5, 2.4), VIOLET, 13.0, 2.0], "VesGenerator": [Vector3(0, 1.8, 1.4), VIOLET, 9.0, 1.8], "VesGate": [Vector3(0, 6.0, 3.2), VIOLET, 14.0, 1.6],
		"VesForge": [Vector3(-1.6, 1.4, 0.6), EMBER, 10.0, 2.2], "VesShelter": [Vector3(0, 1.8, 1.4), LAMP, 6.0, 1.0], "VesTower": [Vector3(0, 10.6, 0), LAMP, 12.0, 1.6],
		"FdyCrucible": [Vector3(0, 3.0, 3.0), EMBER, 12.0, 2.4], "FdyChimney": [Vector3(0, 1.4, 3.6), EMBER, 9.0, 1.8], "FdyFurnace": [Vector3(0, 4.0, 4.5), EMBER, 22.0, 3.2],
		"FdyChannel": [Vector3(0, 0.9, 0), EMBER, 7.0, 1.6], "FdyHall": [Vector3(1.5, 4.2, 2.2), EMBER, 13.0, 2.0],
		"GdnDome": [Vector3(0, 2.4, 0), SAP, 12.0, 1.8], "GdnMother": [Vector3(0, 5.4, 1.8), SAP, 20.0, 2.8], "GdnTube": [Vector3(0, 1.9, 1.0), SAP, 5.5, 1.0], "GdnTreeA": [Vector3(0, 4.4, 0), SAP, 7.0, 0.9],
		"ArqArch": [Vector3(0, 8.4, 1.6), HOUR, 13.0, 1.8], "ArqHourglass": [Vector3(0, 2.6, 1.4), HOUR, 6.5, 1.2], "ArqClock": [Vector3(0, 3.0, 2.6), HOUR, 9.0, 1.4],
		"MerRib": [Vector3(0, 4.0, 1.8), VIOLET, 11.0, 1.7],
	}
	for area in $Dressing.get_children():
		for piece: Node in area.get_children():
			if not piece is Node3D:
				continue
			# O Godot numera os repetidos: "VesLamp2" é outro "VesLamp".
			var kind := String(piece.name).rstrip("0123456789")
			if kind == "VesLamp":
				_add_glow(piece, Vector3(0, 3.2, 0.9), _tone_at(Vector2(piece.position.x, piece.position.z)), 10.0, 1.9)
			elif GLOWS.has(kind):
				_add_glow(piece, GLOWS[kind][0], GLOWS[kind][1], GLOWS[kind][2], GLOWS[kind][3])


func _add_glow(parent: Node3D, at: Vector3, color: Color, reach: float, energy: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.light_specular = 0.2
	light.omni_range = reach
	light.position = at
	light.distance_fade_enabled = true
	light.distance_fade_begin = 38.0
	light.distance_fade_length = 12.0
	parent.add_child(light)


func _add_machines() -> void:
	var machines := Steampunk.new()
	machines.name = "Machines"
	add_child(machines)
	for area in $Dressing.get_children():
		for piece: Node in area.get_children():
			if String(piece.name).begins_with("FdyChimney"):
				Steampunk.add_plume(piece, Vector3(0, 14.6, 0), true)
			elif String(piece.name).begins_with("VesForge"):
				Steampunk.add_plume(piece, Vector3(-1.6, 7.7, -2.0), true)
	for spot: Vector3 in [Vector3(52.0, 187.0, -1.2), Vector3(-54.0, 188.0, 1.2), Vector3(-256.0, 82.0, 0.6), Vector3(-284.0, 38.0, 2.0)]:
		machines.add_boiler(Transform3D(Basis(Vector3.UP, spot.z), ground_point([spot.x, 0.0, spot.y])))
	for spot: Vector2 in [Vector2(30, 192), Vector2(-28, 182), Vector2(-8, 168), Vector2(-262, 52), Vector2(-292, 40), Vector2(-240, 58), Vector2(-318, -30), Vector2(-350, -58)]:
		machines.add_vent(ground_point([spot.x, 0.0, spot.y]))
	# Engrenagens que ainda giram, muito devagar, nas paredes da fornalha e na torre do portão norte.
	for info: Array in [[Vector3(-262.0, 6.4, 77.6), 1.9, 16, 0.12, 0.0], [Vector3(-259.4, 4.6, 77.6), 1.1, 11, -0.2, 0.0], [Vector3(-3.4, 12.2, 141.8), 1.0, 12, 0.3, 0.0], [Vector3(3.4, 12.2, 141.8), 1.0, 12, -0.3, 0.0]]:
		var gear := machines.add_gear(info[1], info[2], 0.3, Steampunk.BRASS, info[3])
		gear.position = info[0]


## Mostrador de bronze embutido no piso: aro duplo e marcas acesas.
func _add_floor_dial(center: Vector2, radius: float, marks: int, color: Color) -> void:
	var middle := ground_point([center.x, 0.0, center.y])
	var bronze := MeshKit.begin()
	var glow := MeshKit.begin()
	const STEPS := 96
	for ring: Array in [[radius, 0.55], [radius * 0.72, 0.22]]:
		for i in STEPS:
			var corners: Array[Vector3] = []
			for corner: Array in [[i, 0.0], [i + 1, 0.0], [i + 1, 1.0], [i, 1.0]]:
				var way: Vector2 = Vector2.from_angle(TAU * corner[0] / STEPS) * (ring[0] + ring[1] * corner[1])
				corners.append(ground_point([center.x + way.x, 0.0, center.y + way.y]) - middle + Vector3.UP * 0.08)
			MeshKit.quad(bronze, corners[3], corners[2], corners[1], corners[0])
	for i in marks:
		var angle := TAU * i / marks
		var way := Vector2(sin(angle), -cos(angle)) * radius * 0.87
		var at := ground_point([center.x + way.x, 0.0, center.y + way.y]) - middle + Vector3.UP * 0.07
		MeshKit.box(glow, Transform3D(Basis(Vector3.UP, -angle), at), Vector3(0.55 if marks > 4 else 1.3, 0.06, radius * (0.1 if i % 3 != 0 else 0.17)))
	var dial := Node3D.new()
	dial.name = "FloorDial"
	dial.position = middle
	add_child(dial)
	MeshKit.instance(dial, bronze, Surface.metal(Color("#7a5a36"))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	MeshKit.instance(dial, glow, MeshKit.matte(color, 1.1)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## No Arquivo, livros e lascas de pedra flutuam em anéis lentos por cima das estantes.
func _add_floating_books() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for ring in 5:
		var books := MeshKit.begin()
		var pages := MeshKit.begin()
		var radius := 9.0 + ring * 6.5
		for i in 9 + ring * 3:
			var angle := TAU * i / (9 + ring * 3) + rng.randf() * 0.3
			var at := Vector3(cos(angle) * radius, rng.randf_range(-1.6, 1.6), sin(angle) * radius)
			var turn := Basis.from_euler(Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.6, 0.6)))
			var size := rng.randf_range(0.8, 1.5)
			MeshKit.box(books, Transform3D(turn, at), Vector3(0.6, 0.16, 0.8) * size, Color.WHITE.darkened(rng.randf() * 0.4))
			MeshKit.box(pages, Transform3D(turn, at + turn * Vector3(0.03, 0, 0) * size), Vector3(0.6, 0.11, 0.74) * size)
		var node := Node3D.new()
		node.name = "FloatingBooks%d" % (ring + 1)
		node.position = ground_point([ARCHIVE.x, 0.0, ARCHIVE.y]) + Vector3.UP * (7.5 + ring * 1.3)
		add_child(node)
		MeshKit.instance(node, books, Surface.wood(Color("#5c4058")))
		MeshKit.instance(node, pages, MeshKit.matte(Color("#c9d6ff"), 0.5))
		_rings.append(node)


func _process(delta: float) -> void:
	super(delta)
	for i in _rings.size():
		_rings[i].rotate_y(delta * (0.05 if i % 2 == 0 else -0.035))


func _on_monster_spawned(monster: Monster) -> void:
	if not monster is BossMonster:
		return
	var boss := monster as BossMonster
	var banners: Array = HAND_BANNERS[boss.monster_id]
	boss.engaged.connect(func() -> void:
		GameAudio.play_music("hands")
		hud.track_boss(boss)
		hud.show_banner(banners[0]))
	boss.phase_changed.connect(func(phase: int) -> void: hud.show_banner(banners[phase]))
	boss.disengaged.connect(_calm)
	boss.died.connect(func(_monster: Monster) -> void: _calm())


func _calm() -> void:
	hud.hide_boss()
	GameAudio.play_music(music)


func _is_spawn_point(point: Vector3) -> bool:
	var at := Vector2(point.x, point.z)
	for npc: Dictionary in map["npcs"]:
		if Vector2(npc["pos"][0], npc["pos"][2]).distance_to(at) < NPC_CLEARANCE:
			return false
	for site: Dictionary in map["skirmishes"]:
		if Vector2(site["pos"][0], site["pos"][2]).distance_to(at) < 17.0:
			return false
	return true


func _add_spawner(zone: Dictionary) -> MonsterSpawner:
	var spawner := super(zone)
	spawner.accepts = _is_spawn_point
	return spawner


func is_passage(point: Vector2) -> bool:
	return OPEN_GROUND.any(func(place: Vector3) -> bool: return point.distance_to(Vector2(place.x, place.y)) < place.z)
