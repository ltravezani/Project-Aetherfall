class_name IthravelCastle
extends DungeonMap
## Ithravel, o Castelo Caído. Três selos guardam o Salão dos Estandartes: a Torre das Luas pede espelhos, o Jardim sem Luz
## pede lampiões e a Galeria dos Guardas pede calma. Depois do Castelão, a rainha espera no Trono sem Aurora.

const ABYSS := preload("res://assets/shaders/abyss.gdshader")
const DOOR := preload("res://assets/shaders/ember_door.gdshader")
const PIECE := "res://scenes/world/buildings/%s.tscn"
const CARPET := preload("res://assets/environment/materials/ysmerel_pano.tres")
const FOLK := preload("res://scenes/characters/npc_base.tscn")
const SPAWN_POINT := Vector3(0, 0, 124)
const COURT := Vector3(0, 0, 52)
const TOWER := Vector3(-66, 0, 52)
const GARDEN := Vector3(68, 0, 52)
const GALLERY := Vector3(-38, 0, -10)
const LIBRARY := Vector3(38, 0, -10)
const HALL := Vector3(0, 0, -53)
const THRONE := Vector3(0, 0, -112)
const SEAL_DOOR_Z := 14.0
const HALL_DOOR_Z := -78.0
const CHEST_LEVEL := 100
## Em um eco, cada selo quebrado vale tantas derrotas.
const ECHO_SEAL := 4
const MOON := Color("#a9c4ff")
const NIGHT := Color("#8a6cff")
const DAWN := Color("#ffcf94")
const DEW := Color("#9cf5d0")
const PALE := Color(0.3, 0.31, 0.43)
const DEEP := Color(0.23, 0.21, 0.36)
const MOSS := Color(0.2, 0.3, 0.3)
const LAST_QUEST := "q_main_27_dawnless_queen"
const SEALS := {"ithravel_seal_moon": MOON, "ithravel_seal_garden": DEW, "ithravel_seal_gallery": NIGHT}
## Lampiões do Jardim sem Luz, na ordem do caminho. O primeiro nunca apaga.
const GARDEN_PATH: Array[Vector2] = [Vector2(50, 52), Vector2(55, 61), Vector2(63, 68), Vector2(71, 61), Vector2(66, 51), Vector2(63, 40), Vector2(72, 34), Vector2(81, 40)]
const GARDEN_BURN := 11.0
const CAPTIVES := {
	"ithravel_cage_isaura": ["captive_isaura", "A menina da ponte disse que alguém vinha. Eu não acreditei nela. Vou pedir desculpas."],
	"ithravel_cage_davin": ["captive_davin", "Cem anos lendo a mesma estante. O final é triste, se quiser saber."],
	"ithravel_cage_lume": ["captive_lume", "Você tem luz no peito! Posso ver de perto? Só um pouquinho."],
}

var slabs: MoonSlabs
var mirrors: MoonMirrors
var guards: GalleryGuards
var garden_dark: DarkFloor
var garden_lamps: Array[GlowLamp] = []
var throne_dark: DarkFloor
var throne_lamps: Array[GlowLamp] = []
var seals: Dictionary[String, CryptObject] = {}
var cages: Dictionary[String, CryptObject] = {}
## Selos já quebrados nesta visita ou em outra.
var broken: Array[String] = []
var boss: BossMonster

var _seal_door: StaticBody3D
var _hall_door: StaticBody3D
var _door_gems: Dictionary[String, MeshInstance3D] = {}
var _hint_left := 0.0
var _until_cold := 0.0


func _init() -> void:
	map_id = "ithravel_castle"
	music = "ithravel"
	spawn_point = SPAWN_POINT
	flame_color = Color("#a08cff")
	echo_flame = Color("#ffb870")


static func is_healed() -> bool:
	return LAST_QUEST in QuestLog.completed


func _build_world() -> void:
	# Sempre o mesmo castelo, a cada visita.
	_rng.seed = 41
	_flame_material = MonsterVisual.ethereal(Color("#4a30c8"), Color("#c8b4ff"), 1.3)
	if Echoes.is_running():
		# Na lembrança é a noite da queda: os candelabros ainda ardem.
		flame_color = echo_flame
		own_light = 0.35
		_flame_material = MonsterVisual.ethereal(Color("#d9772a"), Color("#ffe6b0"), 1.4)
	else:
		for id: String in SEALS:
			if id in PlayerSession.opened:
				broken.append(id)
	builder.wall_tint = Color(0.36, 0.38, 0.56)
	builder.wall_back = Color(0.2, 0.17, 0.36)
	builder.is_polished = true
	builder.inlay = ElfKit.silver()
	_lay_rooms()
	builder.build(self)
	_add_abyss()
	_add_wall_props()
	_add_columns()
	_add_roots()
	_add_carpets()
	_add_gatehouse()
	_add_court()
	_add_tower()
	_add_garden()
	_add_gallery()
	_add_library()
	_add_hall()
	_add_throne()
	_add_doors()
	_add_chests()
	_add_breakables()
	_add_echoes({"light": Color(1.0, 0.76, 0.56), "energy": 0.66, "fog": Color(0.4, 0.22, 0.16), "density": 0.01})
	if is_healed() and not Echoes.is_running():
		$Moon.light_color = Color(1.0, 0.82, 0.66)
		$Moon.light_energy = 0.95


func _lay_rooms() -> void:
	builder.add_room(Vector2(-12, 112), Vector2(12, 136), PALE)
	builder.add_room(Vector2(-6, 80), Vector2(6, 112), PALE)
	builder.dig(Vector2(-6, 80), Vector2(6, 112))
	builder.add_circle(Vector2(COURT.x, COURT.z), 28.0, PALE)
	builder.add_room(Vector2(-48, 46), Vector2(-24, 58), DEEP)
	builder.add_circle(Vector2(TOWER.x, TOWER.z), 22.0, Color(0.25, 0.32, 0.48))
	builder.add_room(Vector2(24, 46), Vector2(48, 58), DEEP)
	builder.add_room(Vector2(46, 24), Vector2(90, 80), MOSS)
	builder.add_room(Vector2(-22, 6), Vector2(-14, 36), DEEP)
	builder.add_room(Vector2(-66, -28), Vector2(-10, 8), PALE)
	builder.add_room(Vector2(14, 6), Vector2(22, 36), DEEP)
	builder.add_room(Vector2(10, -28), Vector2(66, 8), Color(0.34, 0.27, 0.35))
	builder.add_room(Vector2(-6, -36), Vector2(6, 28), PALE)
	builder.add_room(Vector2(-24, -72), Vector2(24, -34), PALE)
	builder.add_room(Vector2(-6, -88), Vector2(6, -72), DEEP)
	builder.add_circle(Vector2(THRONE.x, THRONE.z), 28.0, Color(0.25, 0.23, 0.42))


## Corredores, arenas e quebra-cabeças ficam livres de enfeites soltos.
func is_passage(point: Vector2) -> bool:
	if absf(point.x) < 8.0 and point.y < 30.0 or absf(point.y - 52.0) < 7.5 and absf(point.x) < 50.0:
		return true
	if absf(absf(point.x) - 18.0) < 5.0 and point.y > 2.0 and point.y < 40.0:
		return true
	for place: Vector3 in [Vector3(COURT.x, COURT.z, 26), Vector3(TOWER.x, TOWER.z, 20), Vector3(THRONE.x, THRONE.z, 28), Vector3(0, 124, 12)]:
		if point.distance_to(Vector2(place.x, place.y)) < place.z:
			return true
	# No jardim, só o caminho entre os lampiões.
	for i in GARDEN_PATH.size() - 1:
		if point.distance_to(Geometry2D.get_closest_point_to_segment(point, GARDEN_PATH[i], GARDEN_PATH[i + 1])) < 3.5:
			return true
	return absf(point.x) < 24.0 and point.y < -34.0 or absf(point.x - GALLERY.x) < 27.0 and absf(point.y - GALLERY.z) < 17.0 \
			or absf(point.x) < 7.0 and point.y > 78.0


## Na ponte, a caminhada automática vai pela fileira do meio: trocar de fileira quebra o ritmo das placas.
func is_path(point: Vector2) -> bool:
	if slabs == null or not slabs.is_over(point) or absf(point.x) < 1.6:
		return true
	return absf(player.global_position.x) >= 1.6 and slabs.is_over(Vector2(player.global_position.x, player.global_position.z))


## As lajes somem: a caminhada automática espera por elas.
func may_step(here: Vector2, ahead: Vector2) -> bool:
	return slabs == null or slabs.may_step(here, ahead)


func _process(delta: float) -> void:
	super(delta)
	_hint_left -= delta
	if _hint_left <= 0.0:
		if is_door_closed() and player.global_position.distance_to(_seal_door.global_position) < 6.0:
			_hint_left = 5.0
			hud.show_notice("Selo intacto. Faltam %d derrotas; cada selo quebrado vale %d" % [maxi(0, int(echo_rules()["kills"]) - echo_kills), ECHO_SEAL] if Echoes.is_running() else "As raízes não cedem. Selos quebrados: %d de %d" % [broken.size(), SEALS.size()])
		elif _hall_door.visible and player.global_position.distance_to(_hall_door.global_position) < 6.0:
			_hint_left = 5.0
			hud.show_notice("Só o Castelão tem a chave desta porta")
	_chill(delta)


# --- Construção ------------------------------------------------------------------------------


func _add_abyss() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(460, 460)
	var material := ShaderMaterial.new()
	material.shader = ABYSS
	material.set_shader_parameter("deep", Color("#0b0a20"))
	material.set_shader_parameter("mist", Color("#4a3f86") if not is_healed() else Color("#a86a72"))
	plane.material = material
	var abyss := MeshInstance3D.new()
	abyss.name = "Abismo"
	abyss.mesh = plane
	abyss.position = Vector3(0, -22, 0)
	add_child(abyss)
	# Pedaços do castelo que nunca terminaram de cair.
	var stone := MeshKit.begin()
	for i in 46:
		var angle := _rng.randf() * TAU
		var reach := _rng.randf_range(40.0, 130.0)
		var at := Vector3(cos(angle) * reach, _rng.randf_range(-13.0, -7.0), sin(angle) * reach)
		var turn := Basis.from_euler(Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf() * TAU, _rng.randf_range(-0.5, 0.5)))
		var wide := _rng.randf_range(2.0, 6.0)
		MeshKit.box(stone, Transform3D(turn, at), Vector3(wide, _rng.randf_range(0.8, 2.4), wide * _rng.randf_range(0.5, 1.0)), Color(0.7, 0.72, 0.9).darkened(_rng.randf() * 0.3))
		MeshKit.crystal(stone, at, turn * Vector3.DOWN, wide * 0.9, wide * 0.32, Color(0.4, 0.38, 0.6))
	MeshKit.instance(self, stone, ElfKit.stone(true)).name = "Destroços"


## Janelas altas de luar, estandartes rasgados e candeias ao longo das paredes.
func _add_wall_props() -> void:
	var frame := MeshKit.begin()
	var pane := MeshKit.begin()
	var cloth := MeshKit.begin()
	var trim := MeshKit.begin()
	var patches := MeshKit.begin()
	for wall in builder.walls:
		var from: Vector3 = wall["from"]
		var to: Vector3 = wall["to"]
		var length := from.distance_to(to)
		if wall["side"] == "s" or length < 4.0:
			continue
		var inward: Vector3 = wall["inward"]
		var yaw := atan2(inward.x, inward.z)
		var facing := Basis(Vector3.UP, yaw)
		var height := DungeonBuilder.wall_height(wall["side"])
		var count := maxi(1, floori(length / 5.6))
		for i in count:
			var point := from.lerp(to, (i + 0.5) / count)
			match i % 3:
				0:
					_add_sconce(point + inward * 0.12, facing)
				1:
					_add_window(frame, pane, Transform3D(facing, point + inward * 0.12), height - 0.7)
					_add_patch(patches, point + inward * 1.2, inward)
				2:
					_add_banner(cloth, trim, Transform3D(facing, point + inward * 0.22 + Vector3.UP * (height - 0.5)))
	MeshKit.instance(self, frame, ElfKit.silver()).name = "Caixilhos"
	MeshKit.instance(self, pane, MeshKit.matte(DAWN if is_healed() else Color("#86a8ff"), 0.9)).name = "Vitrais"
	MeshKit.instance(self, cloth, MeshKit.matte(Color.WHITE)).name = "Estandartes"
	MeshKit.instance(self, trim, ElfKit.gold())
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.vertex_color_use_as_albedo = true
	glow.albedo_color = (DAWN if is_healed() else MOON) * Color(1, 1, 1, 0.34)
	MeshKit.instance(self, patches, glow).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Contorno em folha: reto embaixo e fechado em ponta.
static func _leaf_arch(wide: float, tall: float) -> PackedVector2Array:
	return [Vector2(-wide, 0), Vector2(wide, 0), Vector2(wide * 1.06, tall * 0.55), Vector2(wide * 0.72, tall * 0.8), Vector2(0, tall), Vector2(-wide * 0.72, tall * 0.8), Vector2(-wide * 1.06, tall * 0.55)]


func _add_window(frame: SurfaceTool, pane: SurfaceTool, place: Transform3D, tall: float) -> void:
	var foot := Vector3.UP * 0.7
	var outline := _leaf_arch(0.92, tall - 0.8)
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	for point in outline:
		points.append(place * (foot + Vector3(point.x, point.y, 0.05)))
		radii.append(0.09)
	points.append(points[0])
	radii.append(0.09)
	MeshKit.tube(frame, points, radii, 6)
	MeshKit.tube(frame, [place * (foot + Vector3(0, 0, 0.05)), place * (foot + Vector3(0, tall - 0.8, 0.05))], [0.05, 0.05], 5)
	# Dois galhos de prata sobem pelo vidro.
	for side: float in [-1.0, 1.0]:
		MeshKit.tube(frame, [place * (foot + Vector3(0, 0.5, 0.05)), place * (foot + Vector3(side * 0.5, 1.2, 0.05)), place * (foot + Vector3(side * 0.62, tall * 0.42, 0.05)), place * (foot + Vector3(0, tall * 0.62, 0.05))], [0.04, 0.05, 0.05, 0.03], 5)
	var colors: Array[Color] = [Color.WHITE, Color(0.72, 0.64, 1.0), Color(0.62, 0.84, 1.0)]
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var low := (tall - 0.8) * k / 3.0
			var high := (tall - 0.8) * (k + 1) / 3.0
			var reach := [0.88, 0.94, 0.7, 0.05]
			var a := place * (foot + Vector3(0, low, 0))
			var b := place * (foot + Vector3(side * reach[k], low, 0))
			var c := place * (foot + Vector3(side * reach[k + 1], high, 0))
			var d := place * (foot + Vector3(0, high, 0))
			# Um vidro em cada nove caiu faz tempo.
			var tint := colors[(k + (1 if side > 0.0 else 0)) % 3].darkened(0.75 if _rng.randf() < 0.11 else 0.0)
			if side > 0.0:
				MeshKit.quad(pane, a, d, c, b, tint)
			else:
				MeshKit.quad(pane, a, b, c, d, tint)


## O desenho da janela no chão, esticado para dentro da sala.
func _add_patch(tool: SurfaceTool, at: Vector3, inward: Vector3) -> void:
	var side := inward.cross(Vector3.UP)
	var slant := (inward + side * 0.35).normalized()
	for half: float in [-1.0, 1.0]:
		var near := at + side * half * 0.5 + Vector3.UP * 0.05
		var corners: Array[Vector3] = [near - side * 0.42, near + side * 0.42, near + side * 0.6 + slant * 4.6, near - side * 0.6 + slant * 4.6]
		if not builder.is_floor(corners[2], 0.2) or not builder.is_floor(corners[3], 0.2):
			continue
		tool.set_normal(Vector3.UP)
		for i: int in [0, 1, 2, 0, 2, 3]:
			tool.set_color(Color(1, 1, 1, 0.9 if i < 2 else 0.0))
			tool.add_vertex(corners[i])
		for i: int in [0, 2, 1, 0, 3, 2]:
			tool.set_color(Color(1, 1, 1, 0.9 if i < 2 else 0.0))
			tool.add_vertex(corners[i])


## Estandarte comprido, com a barra desfiada e a lua crescente em ouro.
func _add_banner(cloth: SurfaceTool, trim: SurfaceTool, place: Transform3D) -> void:
	var color: Color = [Color("#4a3f8c"), Color("#2f5a78"), Color("#6a3a6e")][_rng.randi() % 3]
	const FOLDS := 6
	for i in FOLDS:
		var x0 := -0.75 + 1.5 * i / FOLDS
		var x1 := -0.75 + 1.5 * (i + 1) / FOLDS
		var z0 := 0.07 * (i % 2)
		var z1 := 0.07 * ((i + 1) % 2)
		var low := -2.5 - _rng.randf() * 0.9
		MeshKit.quad(cloth, place * Vector3(x0, 0, z0), place * Vector3(x1, 0, z1), place * Vector3(x1, low + _rng.randf() * 0.3, z1), place * Vector3(x0, low, z0), color.darkened(0.12 * (i % 2)))
	MeshKit.tube(trim, [place * Vector3(-0.95, 0.03, 0.05), place * Vector3(0.95, 0.03, 0.05)], [0.05, 0.05], 6)
	MeshKit.plate(trim, ElfKit.crescent(0.36, 0.31), 0.05, 0.01, place * Transform3D(Basis.IDENTITY, Vector3(0, -1.15, 0.12)))


func _add_sconce(at: Vector3, facing: Basis) -> void:
	var shelf := MeshKit.shelf("ithravel_sconce")
	if shelf.is_empty():
		var arm := MeshKit.begin()
		var light := MeshKit.begin()
		MeshKit.tube(arm, [Vector3(0, 2.2, 0), Vector3(0, 2.75, 0.2), Vector3(0, 2.95, 0.5), Vector3(0, 2.75, 0.66)], [0.07, 0.06, 0.05, 0.03], 6)
		for side: float in [-1.0, 1.0]:
			ElfKit.blade(arm, Vector3(0, 2.2, 0.05), Vector3(side * 0.6, 0.8, 0).normalized(), Vector3.BACK, 0.9, 0.3)
		ElfKit.lantern(light, arm, Vector3(0, 2.7, 0.66), 0.32)
		shelf["arm"] = arm.commit()
		shelf["light"] = light.commit()
	for part: Array in [["arm", ElfKit.silver()], ["light", ElfKit.glow(flame_color.lightened(0.25), 1.8)]]:
		var node := MeshInstance3D.new()
		node.mesh = shelf[part[0]]
		node.material_override = part[1]
		node.transform = Transform3D(facing, at)
		node.visibility_range_end = 48.0
		add_child(node)
	_add_light(at + facing * Vector3(0, 2.3, 1.3), 9.0, 1.7)


func _add_columns() -> void:
	var spots: Array[Vector3] = []
	for i in 10:
		var angle := TAU * (i + 0.5) / 10.0
		spots.append(COURT + Vector3(sin(angle), 0, cos(angle)) * 23.0)
	for i in 12:
		var angle := TAU * (i + 0.5) / 12.0
		spots.append(THRONE + Vector3(sin(angle), 0, cos(angle)) * 24.5)
	for z: float in [-41, -53, -65]:
		for x: float in [-21.6, 21.6]:
			spots.append(Vector3(x, 0, z))
	for corner: Vector2 in [Vector2(-9.6, 114.6), Vector2(9.6, 114.6), Vector2(13, -25), Vector2(63, -25), Vector2(13, 5), Vector2(63, 5), Vector2(-63, -25), Vector2(-13, -25)]:
		spots.append(Vector3(corner.x, 0, corner.y))
	var shelf := MeshKit.shelf("ithravel_column")
	if shelf.is_empty():
		var stone := MeshKit.begin()
		var leaf := MeshKit.begin()
		MeshKit.lathe(stone, [Vector2(0.85, 0.0), Vector2(0.85, 0.24), Vector2(0.62, 0.42), Vector2(0.44, 0.7), Vector2(0.38, 3.1), Vector2(0.46, 3.5), Vector2(0.72, 3.95), Vector2(0.82, 4.15), Vector2(0.0, 4.2)], 10)
		for i in 7:
			var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 7.0)
			MeshKit.crystal(stone, way * 0.36 + Vector3.UP * 0.6, Vector3.UP, 2.7, 0.1, Color.WHITE.darkened(0.12))
			ElfKit.blade(leaf, way * 0.4 + Vector3.UP * 3.2, (way * 0.6 + Vector3.UP).normalized(), way, 1.1, 0.42, Color.WHITE, 0.3)
		shelf["stone"] = stone.commit()
		shelf["leaf"] = leaf.commit()
	for spot in spots:
		for part: Array in [["stone", ElfKit.stone(true)], ["leaf", ElfKit.silver()]]:
			var node := MeshInstance3D.new()
			node.mesh = shelf[part[0]]
			node.material_override = part[1]
			node.position = spot
			node.rotation.y = _rng.randf() * TAU
			node.visibility_range_end = 60.0
			add_child(node)
		_add_box(spot, Vector3(1.1, 4.0, 1.1))


## Raízes que racharam o piso e cacos de vidro de noite, sempre junto às paredes.
func _add_roots() -> void:
	var wood := MeshKit.begin()
	var glass := MeshKit.begin()
	var buds := MeshKit.begin()
	for i in 900:
		var at := Vector3(_rng.randf_range(-88, 90), 0, _rng.randf_range(-140, 136))
		if not builder.is_floor(at, 0.6) or builder.is_floor(at, 2.4) or absf(at.x) < 7.5 and at.z > 78.0:
			continue
		if i % 3 == 0:
			var way := Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU)
			var line := PackedVector3Array()
			var here := at + Vector3.DOWN * 0.2
			for k in 5:
				line.append(here)
				way = way.rotated(Vector3.UP, _rng.randf_range(-0.8, 0.8))
				here = at + (here - at) * Vector3(1, 0, 1) + way * 0.75 + Vector3.UP * (0.34 * sin(PI * (k + 1) / 5.0) - 0.06)
			ElfKit.braid(wood, ElfKit.curve(line, 3), _rng.randf_range(0.12, 0.24), 2, 5.0, 0.3)
			if i % 2 == 0:
				ElfKit.gem(buds, line[2] + Vector3.UP * 0.22, 0.34, 0.09)
		else:
			for k in 3:
				var way := Vector3(_rng.randf_range(-0.6, 0.6), 1.0, _rng.randf_range(-0.6, 0.6)).normalized()
				MeshKit.crystal(glass, at + Vector3(_rng.randf_range(-0.4, 0.4), -0.1, _rng.randf_range(-0.4, 0.4)), way, _rng.randf_range(0.4, 1.4), _rng.randf_range(0.08, 0.2), Color.WHITE.darkened(_rng.randf() * 0.4))
	MeshKit.instance(self, wood, ElfKit.bark(true)).name = "Raizes"
	MeshKit.instance(self, glass, MeshKit.matte(Color("#3c3170"), 0.18)).name = "Vidros"
	MeshKit.instance(self, buds, ElfKit.glow(NIGHT, 1.4)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Tapete gasto do portão ao trono, e os aros de prata no piso das salas redondas.
func _add_carpets() -> void:
	var cloth := MeshKit.begin()
	var trim := MeshKit.begin()
	for run: Array in [[-34.5, 26.0, 2.2], [-88.0, -36.0, 2.2], [-134.0, -95.0, 2.2]]:
		var z: float = run[0]
		while z < run[1]:
			var next := minf(z + 2.6, run[1])
			# Faltam pedaços, que o tempo levou.
			if _rng.randf() > 0.1:
				var tear := _rng.randf_range(0.0, 0.5)
				_floor_quad(cloth, Rect2(-run[2] + tear, z, run[2] * 2.0 - tear * _rng.randf_range(1.0, 2.0), next - z), 0.02, Color("#64304e").darkened(_rng.randf() * 0.18))
				for side: float in [-1.0, 1.0]:
					if _rng.randf() > 0.25:
						_floor_quad(trim, Rect2(side * (run[2] - 0.42) - 0.07, z, 0.14, next - z), 0.028, Color.WHITE)
			z = next
	MeshKit.instance(self, cloth, CARPET).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gold := MeshKit.begin()
	for z: float in [20, 5, -7, -22, -44, -53, -62, -90, -99, -125]:
		MeshKit.plate(gold, ElfKit.crescent(0.9, 0.78), 0.02, 0.005, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.03, z)))
		for side: float in [-1.0, 1.0]:
			_leaf_mark(gold, Vector3(side * 1.25, 0.035, z), side)
	MeshKit.instance(self, gold, ElfKit.gold()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ring: Array in [[COURT, 18.0], [COURT, 9.0], [TOWER, 18.5], [TOWER, 4.0], [THRONE, 21.0], [THRONE, 8.0]]:
		_ring(trim, ring[0], ring[1], 0.16)
		_ring(trim, ring[0], ring[1] - 0.6, 0.06)
	for center: Vector3 in [COURT, THRONE, TOWER]:
		for i in 8:
			var turn := Basis(Vector3.UP, TAU * i / 8.0) * Basis(Vector3.RIGHT, -PI / 2.0)
			MeshKit.plate(trim, ElfKit.crescent(1.0, 0.86), 0.03, 0.005, Transform3D(turn, center + Vector3.UP * 0.03 + turn * Vector3(0, 13.5 if center != TOWER else 15.5, 0)))
	MeshKit.instance(self, trim, ElfKit.silver()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Par de folhas bordadas ao lado da lua.
func _leaf_mark(tool: SurfaceTool, at: Vector3, side: float) -> void:
	for lean: float in [-0.7, 0.0, 0.7]:
		var way := Vector3(side, 0, 0).rotated(Vector3.UP, lean)
		var across := way.cross(Vector3.UP) * 0.13
		MeshKit.quad(tool, at, at + way * 0.32 - across, at + way * 0.72, at + way * 0.32 + across)
		MeshKit.quad(tool, at, at + way * 0.32 + across, at + way * 0.72, at + way * 0.32 - across)


func _floor_quad(tool: SurfaceTool, area: Rect2, y: float, color: Color) -> void:
	MeshKit.quad(tool, Vector3(area.position.x, y, area.position.y), Vector3(area.end.x, y, area.position.y), Vector3(area.end.x, y, area.end.y), Vector3(area.position.x, y, area.end.y), color)


func _ring(tool: SurfaceTool, center: Vector3, radius: float, width: float) -> void:
	const SIDES := 72
	for i in SIDES:
		var a := Vector3(sin(TAU * i / SIDES), 0, cos(TAU * i / SIDES))
		var b := Vector3(sin(TAU * (i + 1) / SIDES), 0, cos(TAU * (i + 1) / SIDES))
		var foot := center + Vector3.UP * 0.03
		MeshKit.quad(tool, a * (radius - width) + foot, b * (radius - width) + foot, b * (radius + width) + foot, a * (radius + width) + foot)


## Uma das construções de Ysmerel, com a colisão dela.
func _place(piece: String, at: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	var node: Node3D = (load(PIECE % piece) as PackedScene).instantiate()
	node.position = at
	node.rotation.y = yaw
	node.scale = Vector3.ONE * size
	add_child(node)
	return node


# --- Barbacã, ponte e pátio ------------------------------------------------------------------


func _add_gatehouse() -> void:
	slabs = MoonSlabs.create(Vector3(0, 0, 112), player)
	add_child(slabs)
	for side: float in [-1.0, 1.0]:
		_place("ysm_lamp", Vector3(side * 7.6, 0, 117.5), -side * PI / 2.0, 0.8)
		_add_light(Vector3(side * 6.4, 2.4, 118.0), 11.0, 2.0, DAWN)
	_place("ysm_tent", Vector3(-8.8, 0, 129.5), 1.0, 0.8)
	_add_table(Vector3(8.6, 0, 127.5), -0.3, ["candles", "plate_food"])
	_place("smb_cache", Vector3(9.4, 0, 132.6), -0.6, 0.8)


## Fonte seca: a bacia rachou, e a lua de prata que ficava no alto está caída do lado.
func _add_court() -> void:
	var stone := MeshKit.begin()
	MeshKit.lathe(stone, [Vector2(4.6, 0.0), Vector2(4.6, 0.55), Vector2(4.2, 0.7), Vector2(3.9, 0.62), Vector2(3.7, 0.12), Vector2(0.0, 0.1)], 22)
	MeshKit.lathe(stone, [Vector2(0.9, 0.1), Vector2(0.6, 0.6), Vector2(0.45, 1.7), Vector2(1.5, 2.2), Vector2(1.6, 2.4), Vector2(1.1, 2.3), Vector2(0.4, 2.2), Vector2(0.32, 3.0), Vector2(0.0, 3.05)], 14)
	for i in 5:
		MeshKit.box(stone, Transform3D(Basis.from_euler(Vector3(_rng.randf(), _rng.randf() * TAU, _rng.randf())), Vector3(3.8 + i * 0.5, 0.2, 3.0 - i * 0.7)), Vector3(0.9, 0.5, 0.6), Color.WHITE.darkened(0.1))
	var root := Node3D.new()
	root.name = "FonteSeca"
	root.position = COURT
	add_child(root)
	MeshKit.instance(root, stone, ElfKit.stone(true))
	var silver := MeshKit.begin()
	MeshKit.plate(silver, ElfKit.crescent(1.5, 1.3), 0.24, 0.05, Transform3D(Basis.from_euler(Vector3(-1.1, 0.5, 0.3)), Vector3(-3.4, 1.0, 2.6)))
	MeshKit.instance(root, silver, ElfKit.silver())
	var wood := MeshKit.begin()
	for i in 6:
		var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 6.0 + 0.3)
		ElfKit.braid(wood, ElfKit.curve([way * 1.0 + Vector3.UP * 0.1, way * 2.6 + Vector3.UP * 0.9, way * 4.4 + Vector3.UP * 0.75, way * 6.4 + Vector3.UP * 0.1], 5), 0.22, 3, 7.0, 0.35)
	MeshKit.instance(root, wood, ElfKit.bark(true))
	_add_box(COURT, Vector3(6.6, 2.0, 9.0))
	_add_box(COURT, Vector3(9.0, 2.0, 6.6))
	_add_light(COURT + Vector3(0, 3.4, 2.0), 14.0, 1.8, MOON)
	for spot: Array in [[Vector3(-15, 0, 35), 0.4], [Vector3(16, 0, 68), 2.2], [Vector3(-17, 0, 67), -0.6]]:
		_place("brk_tree_a" if spot[1] > 0.0 else "brk_tree_b", spot[0], spot[1], 0.7)
	for spot: Array in [[Vector3(14, 0, 37), 0.9, "rui_wall"], [Vector3(-10, 0, 71), -0.3, "rui_column"], [Vector3(20, 0, 60), 1.8, "rui_column"]]:
		_place(spot[2], spot[0], spot[1], 0.75)


# --- Selos -----------------------------------------------------------------------------------


func _add_seal(id: String, at: Vector3, verb: String) -> CryptObject:
	var color: Color = SEALS[id]
	var seal := CryptObject.create(id, verb, at, Vector3(2.0, 2.4, 2.0))
	add_child(seal)
	seals[id] = seal
	var stone := MeshKit.begin()
	MeshKit.lathe(stone, [Vector2(1.5, 0.0), Vector2(1.5, 0.2), Vector2(1.1, 0.34), Vector2(0.6, 0.7), Vector2(0.72, 0.95), Vector2(0.0, 1.0)], 14)
	MeshKit.instance(seal, stone, ElfKit.stone(true))
	var claws := MeshKit.begin()
	for i in 6:
		var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 6.0)
		ElfKit.braid(claws, ElfKit.curve([way * 1.35 + Vector3.UP * 0.1, way * 1.15 + Vector3.UP * 1.1, way * 0.8 + Vector3.UP * 2.0, way * 0.25 + Vector3.UP * 2.5], 4), 0.1, 2, 6.0, 0.3)
	MeshKit.instance(seal, claws, ElfKit.bark(true)).name = "Garras"
	var flower := MeshKit.begin()
	ElfKit.gem(flower, Vector3(0, 1.75, 0), 1.5, 0.36)
	for i in 6:
		var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 6.0)
		MeshKit.crystal(flower, Vector3(0, 1.3, 0) + way * 0.22, (way * 0.55 + Vector3.UP).normalized(), 0.95, 0.13, Color(0.85, 0.8, 1.0))
	MeshKit.instance(seal, flower, MeshKit.matte(color, 1.3)).name = "Flor"
	var light := _add_light(at + Vector3(0, 2.2, 1.4), 10.0, 2.4, color)
	light.name = "Luz_" + id
	var label := Label3D.new()
	label.name = "Nome"
	for info: Dictionary in map["seals"]:
		if info["id"] == id:
			label.text = info["name"]
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = UiStyle.font_size(42)
	label.outline_size = 14
	label.pixel_size = 0.007
	label.modulate = color.lightened(0.35)
	label.position.y = 3.3
	label.visibility_range_end = 26.0
	seal.add_child(label)
	if id in broken:
		_show_broken(id)
	return seal


func _show_broken(id: String) -> void:
	var seal := seals[id]
	seal.set_usable(false)
	seal.get_node("Garras").hide()
	seal.get_node("Flor").hide()
	(seal.get_node("Nome") as Label3D).modulate = Color("#8f97a8")
	(get_node("Luz_" + id) as OmniLight3D).light_energy = 0.7


func break_seal(id: String) -> void:
	if id in broken:
		return
	broken.append(id)
	var seal := seals[id]
	_show_broken(id)
	var top := seal.global_position + Vector3.UP * 1.8
	SkillFx.burst(self, top, "shard", SEALS[id], 26, 2.0)
	SkillFx.burst(self, top, "star", SEALS[id], 18, 2.2)
	Vfx.shockwave(self, seal.global_position, 9.0, Color(SEALS[id], 0.9), 0.8)
	Sfx.play("break", seal, -2.0)
	Sfx.play_ui("bloom", self, -8.0)
	player.camera_rig.shake(0.3)
	(_door_gems[id] as MeshInstance3D).show()
	hud.show_banner("Selo quebrado: %d de %d" % [broken.size(), SEALS.size()])
	if Echoes.is_running():
		_count_for_echo(ECHO_SEAL)
		return
	PlayerSession.opened.append(id)
	QuestLog.notify("seal", "any")
	if broken.size() == SEALS.size():
		_open_door()


func _add_tower() -> void:
	mirrors = MoonMirrors.new()
	mirrors.position = TOWER
	mirrors.is_solved = "ithravel_seal_moon" in broken
	add_child(mirrors)
	var seal := _add_seal("ithravel_seal_moon", TOWER, "examinar o selo")
	seal.used.connect(func() -> void: hud.show_notice("O selo só cede ao luar. Gire os espelhos até a luz chegar aqui"))
	mirrors.solved.connect(break_seal.bind("ithravel_seal_moon"))
	# A janela por onde a lua entra.
	var silver := MeshKit.begin()
	var glow := MeshKit.begin()
	var at := TOWER + Vector3(MoonMirrors.WINDOW.x, 0, MoonMirrors.WINDOW.y - 0.4)
	MeshKit.hoop(silver, at + Vector3.UP * MoonMirrors.HEIGHT, 1.0, 0.12)
	MeshKit.lathe(silver, [Vector2(0.8, 0.0), Vector2(0.5, 0.3), Vector2(0.3, 0.8), Vector2(0.0, 0.85)], 10, Color.WHITE, at)
	var disc := PackedVector2Array()
	for k in 20:
		disc.append(Vector2.from_angle(TAU * k / 20.0) * 0.94)
	MeshKit.plate(glow, disc, 0.08, 0.02, Transform3D(Basis.IDENTITY, at + Vector3.UP * MoonMirrors.HEIGHT))
	MeshKit.instance(self, silver, ElfKit.silver())
	MeshKit.instance(self, glow, ElfKit.glow(MOON, 2.4))
	_add_light(at + Vector3(0, 2.4, 1.6), 12.0, 2.6, MOON)
	_add_light(TOWER + Vector3(12, 2.8, 4), 13.0, 1.4, MOON)
	_add_light(TOWER + Vector3(-10, 2.8, 12), 13.0, 1.4, NIGHT)
	for spot: Vector3 in [Vector3(-14, 0, 10), Vector3(0, 0, 17), Vector3(16, 0, 3)]:
		_place("brk_glass", TOWER + spot, _rng.randf() * TAU, 0.8)


func _add_garden() -> void:
	var is_open := "ithravel_seal_garden" in broken
	for i in GARDEN_PATH.size():
		var lamp := GlowLamp.create(Vector3(GARDEN_PATH[i].x, 0, GARDEN_PATH[i].y), player, 5.4, 0.0 if i == 0 or is_open else GARDEN_BURN)
		add_child(lamp)
		lamp.set_lit(i == 0 or is_open)
		garden_lamps.append(lamp)
	var seal := _add_seal("ithravel_seal_garden", Vector3(84, 0, 52), "quebrar o selo")
	seal.used.connect(break_seal.bind("ithravel_seal_garden"))
	seal.used.connect(_light_garden)
	garden_dark = DarkFloor.create(GARDEN, Vector2(21.6, 27.6))
	garden_dark.lamps = garden_lamps
	garden_dark.visible = not is_open
	add_child(garden_dark)
	for spot: Array in [[Vector3(50, 0, 30), 0.0, "brk_tree_a", 0.9], [Vector3(86, 0, 74), 2.0, "brk_tree_b", 0.9], [Vector3(52, 0, 75), 1.0, "brk_tree_b", 0.8], [Vector3(86, 0, 29), 4.0, "brk_tree_a", 0.8], [Vector3(76, 0, 48), 0.5, "brk_tree_b", 0.75],
			[Vector3(58, 0, 50), 0.2, "brk_thorns", 1.0], [Vector3(64, 0, 60), 0.9, "brk_thorns", 1.0], [Vector3(73, 0, 43), 1.4, "brk_thorns", 1.0], [Vector3(78, 0, 66), 2.0, "brk_thorns", 1.1], [Vector3(56, 0, 33), 0.4, "brk_thorns", 1.0],
			[Vector3(67, 0, 75), 0.0, "rui_arch", 0.8], [Vector3(80, 0, 58), 0.0, "ysm_planter", 1.0], [Vector3(80, 0, 46), 0.0, "ysm_planter", 1.0]]:
		_place(spot[2], spot[0], spot[1], spot[3])
	_add_light(Vector3(84, 3.0, 47), 9.0, 1.2, DEW)


func _light_garden() -> void:
	garden_dark.hide()
	for lamp in garden_lamps:
		lamp.burn_time = 0.0
		lamp.set_lit(true)
	hud.show_notice("Os vaga-lumes voltaram ao jardim", UiStyle.GOOD)


## No jardim apagado o frio morde quem sai do círculo dos lampiões.
func _chill(delta: float) -> void:
	_until_cold -= delta
	if not garden_dark.visible or _until_cold > 0.0 or player.health.is_dead() or garden_dark.is_safe(player.global_position):
		return
	_until_cold = 1.0
	if _hint_left <= 0.0:
		_hint_left = 7.0
		hud.show_notice("O escuro morde. Corra de lampião em lampião", UiStyle.BAD)
	if player.can_be_hit():
		var loss := minf(player.health.maximum * 0.04, player.health.current - 1.0)
		if loss > 0.0:
			player.health.take_damage(loss * (100.0 + player.health.defense) / 100.0)
		SkillFx.burst(self, player.global_position + Vector3.UP, "shard", NIGHT, 6, 0.8)


func _add_gallery() -> void:
	guards = GalleryGuards.create(GALLERY, player, [[19, -15, 15, 0.2], [12, -15, 15, 0.8], [5, -15, 1, 0.5], [5, 4, 15, 0.5], [-2, -15, 15, 0.35], [-9, -15, 15, 0.7], [-15, -15, 0, 0.3], [-15, 3, 15, 0.6]])
	add_child(guards)
	guards.is_awake = not "ithravel_seal_gallery" in broken
	var seal := _add_seal("ithravel_seal_gallery", Vector3(-60, 0, -10), "quebrar o selo")
	seal.used.connect(break_seal.bind("ithravel_seal_gallery"))
	seal.used.connect(guards.sleep)
	for x: float in [-56, -44, -32, -20]:
		_place("ysm_statue", Vector3(x, 0, -26.4), 0.0, 0.62)
	_add_light(GALLERY + Vector3(0, 3.4, 0), 18.0, 1.4, MOON)
	_add_light(GALLERY + Vector3(16, 3.2, 4), 13.0, 1.2, NIGHT)


# --- Biblioteca ------------------------------------------------------------------------------


func _add_library() -> void:
	for spot: Array in [[Vector3(17, 0, -26.6), 0.0], [Vector3(29, 0, -26.6), 0.0], [Vector3(35, 0, -26.6), 0.0], [Vector3(47, 0, -26.6), 0.0], [Vector3(53, 0, -26.6), 0.0], [Vector3(64.6, 0, -10), -PI / 2.0], [Vector3(64.6, 0, -4), -PI / 2.0],
			[Vector3(30, 0, -13), 0.12], [Vector3(46, 0, -13), -0.1], [Vector3(38, 0, 1), 0.0], [Vector3(47, 0, 3.4), 0.3]]:
		_add_shelf(spot[0], spot[1])
	_add_table(Vector3(38, 0, -8), 0.2, ["candles", "keyring"])
	_add_table(Vector3(52, 0, -7), -0.4, ["candles", "plate_food"])
	# Livros espalhados e páginas que o vento juntou nos cantos.
	var pages := MeshKit.begin()
	for i in 170:
		var at := Vector3(_rng.randf_range(12, 64), 0.03 + i * 0.0002, _rng.randf_range(-26, 6))
		var turn := Basis(Vector3.UP, _rng.randf() * TAU)
		if i % 4 == 0:
			MeshKit.box(pages, Transform3D(turn, at + Vector3.UP * 0.05), Vector3(0.42, 0.12, 0.56), [Color("#5a3a7a"), Color("#2f5a78"), Color("#7a4a3a")][i / 4 % 3])
		else:
			MeshKit.quad(pages, at + turn * Vector3(-0.16, 0, -0.22), at + turn * Vector3(0.16, 0.05, -0.22), at + turn * Vector3(0.16, 0, 0.22), at + turn * Vector3(-0.16, 0.03, 0.22), Color("#cfc8b4").darkened(_rng.randf() * 0.25))
	MeshKit.instance(self, pages, MeshKit.matte(Color.WHITE)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_light(LIBRARY + Vector3(0, 3.6, 2), 18.0, 1.6, DAWN)
	_add_light(LIBRARY + Vector3(18, 3.2, -4), 13.0, 1.2, MOON)
	for info: Dictionary in map["captives"]:
		_add_cage(info)


func _add_shelf(at: Vector3, yaw: float) -> void:
	var shelf := MeshKit.shelf("ithravel_shelf")
	if shelf.is_empty():
		var wood := MeshKit.begin()
		var books := MeshKit.begin()
		for side: float in [-1.0, 1.0]:
			MeshKit.tube(wood, [Vector3(side * 2.3, 0, 0), Vector3(side * 2.4, 1.6, 0), Vector3(side * 2.2, 3.1, 0), Vector3(side * 1.0, 3.9, 0)], [0.2, 0.16, 0.14, 0.08], 7)
		MeshKit.box(wood, Transform3D(Basis.IDENTITY, Vector3(0, 1.6, -0.36)), Vector3(4.6, 3.1, 0.08), Color(0.6, 0.6, 0.6))
		for level in 4:
			MeshKit.box(wood, Transform3D(Basis.IDENTITY, Vector3(0, 0.2 + level * 0.88, 0)), Vector3(4.6, 0.1, 0.8))
		var tints: Array[Color] = [Color("#5a3a7a"), Color("#2f5a78"), Color("#7a4a3a"), Color("#3a6a55"), Color("#8a7a52")]
		for level in 3:
			var x := -2.1
			var k := level * 5
			while x < 2.0:
				var wide := 0.13 + 0.09 * fposmod(k * 0.618, 1.0)
				var tall := 0.5 + 0.22 * fposmod(k * 0.381, 1.0)
				if k % 9 != 4:
					MeshKit.box(books, Transform3D(Basis(Vector3.BACK, 0.18 if k % 7 == 3 else 0.0), Vector3(x + wide / 2.0, 0.25 + level * 0.88 + tall / 2.0, 0.04)), Vector3(wide * 0.92, tall, 0.55), tints[k % 5])
				x += wide
				k += 1
		shelf["wood"] = wood.commit()
		shelf["books"] = books.commit()
	for part: Array in [["wood", ElfKit.bark(true)], ["books", MeshKit.matte(Color.WHITE)]]:
		var node := MeshInstance3D.new()
		node.mesh = shelf[part[0]]
		node.material_override = part[1]
		node.position = at
		node.rotation.y = yaw
		node.visibility_range_end = 55.0
		add_child(node)
	_add_box(at, Vector3(4.8, 3.4, 1.0)).rotation.y = yaw


## Gaiola de raízes com alguém dentro. Aberta, quem estava preso agradece e vai embora.
func _add_cage(info: Dictionary) -> void:
	var id: String = info["id"]
	var at := Vector3(info["pos"][0], 0, info["pos"][2])
	var cage := CryptObject.create(id, "abrir a gaiola de %s" % info["name"], at, Vector3(2.4, 2.8, 2.4))
	add_child(cage)
	cages[id] = cage
	var bars := MeshKit.begin()
	var silver := MeshKit.begin()
	for i in 10:
		var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 10.0)
		ElfKit.braid(bars, ElfKit.curve([way * 1.15 + Vector3.DOWN * 0.1, way * 1.3 + Vector3.UP * 1.2, way * 1.05 + Vector3.UP * 2.3, way * 0.12 + Vector3.UP * 2.95], 4), 0.07, 2, 6.0, 0.6)
	MeshKit.hoop(silver, Vector3.UP * 0.35, 1.24, 0.05, 0.0, TAU, Basis(Vector3.RIGHT, PI / 2.0))
	MeshKit.hoop(silver, Vector3.UP * 1.7, 1.24, 0.05, 0.0, TAU, Basis(Vector3.RIGHT, PI / 2.0))
	var grille := Node3D.new()
	grille.name = "Grades"
	cage.add_child(grille)
	MeshKit.instance(grille, bars, ElfKit.bark(true))
	MeshKit.instance(grille, silver, ElfKit.silver())
	var floor_tool := MeshKit.begin()
	MeshKit.lathe(floor_tool, [Vector2(1.4, 0.0), Vector2(1.4, 0.12), Vector2(1.2, 0.18), Vector2(0.0, 0.18)], 16)
	MeshKit.instance(cage, floor_tool, ElfKit.stone(true))
	_add_light(at + Vector3(0, 2.2, 1.8), 6.0, 1.2, DAWN)
	if id in PlayerSession.opened:
		_empty_cage(cage)
		return
	var folk: Node3D = _captive(CAPTIVES[id][0])
	folk.position.y = 0.18
	cage.add_child(folk)
	cage.used.connect(_free.bind(info, folk))


func _captive(look: String) -> Node3D:
	# Só o corpo do NPC: quem está preso não conversa pela janela de diálogo.
	var source := FOLK.instantiate()
	var body: CharacterModel = source.get_node("Character")
	source.remove_child(body)
	source.free()
	body.owner = null
	NpcLooks.apply(look, body)
	body.ready.connect(func() -> void:
		NpcLooks.finish(look, body)
		body.play("Idle"))
	return body


func _empty_cage(cage: CryptObject) -> void:
	cage.set_usable(false)
	cage.collision_layer = 0
	var bars: Node3D = cage.get_node("Grades")
	bars.scale = Vector3(1.0, 0.16, 1.0)


func _free(info: Dictionary, folk: Node3D) -> void:
	var id: String = info["id"]
	if id in PlayerSession.opened:
		return
	PlayerSession.opened.append(id)
	var cage := cages[id]
	_empty_cage(cage)
	SkillFx.burst(self, cage.global_position + Vector3.UP * 1.4, "leaf", Color("#6a5080"), 22, 1.6)
	SkillFx.burst(self, cage.global_position + Vector3.UP * 1.4, "star", DAWN, 14, 1.4)
	Sfx.play("break", cage, -4.0)
	Sfx.play_ui("harp", self, -8.0)
	QuestLog.notify("rescue", "captive")
	hud.show_banner("%s está livre" % info["name"])
	var bubble := SpeechBubble.add_to(folk, 2.3)
	bubble.say(CAPTIVES[id][1], 5.5)
	(folk as CharacterModel).play("Idle_Talking")
	var way := (player.global_position - cage.global_position) * Vector3(1, 0, 1)
	folk.rotation.y = atan2(way.x, way.z)
	var tween := folk.create_tween()
	tween.tween_interval(5.5)
	tween.tween_callback(func() -> void:
		SkillFx.burst(self, folk.global_position + Vector3.UP, "star", DAWN, 20, 1.6)
		Sfx.play("harp_note", folk, -6.0))
	tween.tween_property(folk, "scale", Vector3.ONE * 0.01, 0.4).set_ease(Tween.EASE_IN)
	tween.tween_callback(folk.queue_free)


# --- Salões ----------------------------------------------------------------------------------


func _add_hall() -> void:
	var cloth := MeshKit.begin()
	var trim := MeshKit.begin()
	for x: float in [-17, -10.5, 10.5, 17]:
		var place := Transform3D(Basis.IDENTITY.scaled(Vector3(1.7, 1.25, 1.0)), Vector3(x, 4.8, -71.5))
		_add_banner(cloth, trim, place)
	MeshKit.instance(self, cloth, MeshKit.matte(Color.WHITE))
	MeshKit.instance(self, trim, ElfKit.gold())
	for spot: Vector3 in [Vector3(-14, 3.6, -44), Vector3(14, 3.6, -44), Vector3(-14, 3.6, -62), Vector3(14, 3.6, -62)]:
		_add_light(spot, 14.0, 1.7, MOON if spot.z > -50.0 else NIGHT)
	for x: float in [-22.4, 22.4]:
		_place("smb_banner", Vector3(x, 0, -36.6), 0.0, 0.9)


## O trono fica no alto de três degraus, com a coroa de galhos e a janela virada para leste.
func _add_throne() -> void:
	var root := Node3D.new()
	root.name = "Trono"
	root.position = THRONE + Vector3(0, 0, -24.2)
	add_child(root)
	var stone := MeshKit.begin()
	for step: Array in [[8.0, 0.24, 5.2], [6.2, 0.62, 3.8], [4.4, 1.0, 2.6]]:
		MeshKit.box(stone, Transform3D(Basis.IDENTITY, Vector3(0, step[1] - 0.15, 0.4)), Vector3(step[0], 0.5, step[2]))
	MeshKit.box(stone, Transform3D(Basis.IDENTITY, Vector3(0, 1.75, 0.0)), Vector3(1.7, 1.1, 1.4))
	MeshKit.plate(stone, _leaf_arch(1.0, 4.2), 0.34, 0.06, Transform3D(Basis.IDENTITY, Vector3(0, 1.4, -0.75)))
	MeshKit.instance(root, stone, ElfKit.stone(true))
	var wood := MeshKit.begin()
	var light := MeshKit.begin()
	for i in 9:
		var side := (i - 4) * 0.34
		var line := ElfKit.curve([Vector3(side * 1.4, 1.0, -1.1), Vector3(side * 3.4, 3.4, -1.3), Vector3(side * 4.4, 5.4 - absf(side) * 0.8, -1.1), Vector3(side * 5.4, 6.6 - absf(side) * 1.4, -0.7)], 5)
		ElfKit.braid(wood, line, 0.26 - absf(side) * 0.05, 3, 6.0, 0.25)
		ElfKit.gem(light, line[line.size() - 1] + Vector3.UP * 0.2, 0.6, 0.14)
	MeshKit.instance(root, wood, ElfKit.bark(true))
	MeshKit.instance(root, light, ElfKit.glow(DAWN if is_healed() else NIGHT, 2.0))
	_add_box(root.position, Vector3(7.4, 4.0, 4.6))
	_add_light(root.position + Vector3(0, 4.4, 4.0), 17.0, 2.6, DAWN if is_healed() else NIGHT)
	for i in 4:
		var angle := TAU * (i + 0.5) / 4.0
		var lamp := GlowLamp.create(THRONE + Vector3(sin(angle), 0, cos(angle)) * 17.0, player, 6.0)
		lamp.by_touch = false
		add_child(lamp)
		lamp.set_lit(true)
		throne_lamps.append(lamp)
	throne_dark = DarkFloor.create(THRONE, Vector2(28, 28))
	throne_dark.lamps = throne_lamps
	throne_dark.hide()
	add_child(throne_dark)


# --- Portas ----------------------------------------------------------------------------------


func _add_doors() -> void:
	_seal_door = _root_door(SEAL_DOOR_Z)
	_seal_door.name = "PortaDosSelos"
	var x := -2.2
	for id: String in SEALS:
		var socket := MeshKit.begin()
		MeshKit.hoop(socket, Vector3(x, 3.4, 0.75), 0.5, 0.08)
		MeshKit.instance(_seal_door, socket, ElfKit.silver())
		var gem := MeshKit.begin()
		ElfKit.gem(gem, Vector3(x, 3.4, 0.75), 0.85, 0.24)
		var node := MeshKit.instance(_seal_door, gem, MeshKit.matte(SEALS[id], 1.6))
		node.visible = id in broken
		_door_gems[id] = node
		x += 2.2
	_hall_door = _root_door(HALL_DOOR_Z)
	_hall_door.name = "PortaDoTrono"
	if broken.size() == SEALS.size() and not Echoes.is_running():
		_lift(_seal_door)
	if HeroProgress.kills.get("boss_castellan", 0) > 0 and not Echoes.is_running():
		_lift(_hall_door)


## Raízes trançadas de parede a parede, com um véu de noite atrás.
func _root_door(z: float) -> StaticBody3D:
	var door := _add_box(Vector3(0, 0, z), Vector3(12, 9, 0.9))
	door.collision_layer |= DungeonBuilder.WALL_LAYER
	var quad := QuadMesh.new()
	quad.size = Vector2(12, 4.6)
	var material := ShaderMaterial.new()
	material.shader = DOOR
	material.set_shader_parameter("low", Color("#3a249c"))
	material.set_shader_parameter("high", Color("#c4b0ff"))
	quad.material = material
	var veil := MeshInstance3D.new()
	veil.mesh = quad
	veil.position.y = 2.3
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	door.add_child(veil)
	var wood := MeshKit.begin()
	for i in 13:
		var x := -5.7 + i * 0.95
		var lean := _rng.randf_range(-1.6, 1.6)
		ElfKit.braid(wood, ElfKit.curve([Vector3(x, -0.3, 0.1), Vector3(x + lean * 0.5, 1.5, 0.35), Vector3(clampf(x + lean, -5.8, 5.8), 3.0, 0.05), Vector3(clampf(x + lean * 1.5, -5.8, 5.8), 4.6, 0.2)], 4), 0.2, 3, 6.0, 0.55)
	MeshKit.instance(door, wood, ElfKit.bark(true))
	return door


func _lift(door: StaticBody3D) -> void:
	door.hide()
	door.collision_layer = 0


func is_door_closed() -> bool:
	return _seal_door.visible


func _open_door() -> void:
	if not is_door_closed():
		return
	SkillFx.burst(self, _seal_door.global_position + Vector3.UP * 2.0, "leaf", Color("#6a5080"), 40, 3.0)
	_lift(_seal_door)
	hud.show_banner("As raízes se abrem\nO Salão dos Estandartes espera")
	Sfx.play_ui("crystal", self)


func _add_chests() -> void:
	add_chest("chest_ithravel_garden", Vector3(68, 0, 27), 0.0, func() -> Array[Dictionary]:
		return [LootTable.gold_drop(24000), LootTable.material_drop("gem_soul"), LootTable.material_drop("mat_protection"), LootTable.random_equipment(CHEST_LEVEL, {"excellent": 0.7, "ancient": 0.3}, _rng)])
	add_chest("chest_ithravel_library", Vector3(41, 0, -24.6), 0.0, func() -> Array[Dictionary]:
		return [LootTable.gold_drop(32000), LootTable.material_drop("gem_chaos"), LootTable.material_drop("mat_star_crystal"), LootTable.random_equipment(CHEST_LEVEL, {"ancient": 1.0}, _rng)], true, true)
	_add_hoard(Vector3(41, 0, -24.6), 0.0)
	add_chest("chest_ithravel_tower", TOWER + Vector3(0, 0, -17.6), 0.0, func() -> Array[Dictionary]:
		return [LootTable.gold_drop(24000), LootTable.material_drop("gem_bless"), LootTable.material_drop("mat_star_crystal"), LootTable.random_equipment(CHEST_LEVEL, {"excellent": 0.7, "ancient": 0.3}, _rng)])


func _add_breakables() -> void:
	const KINDS: PackedStringArray = ["vase", "vase", "crate", "barrel2"]
	const GROUPS := [[-64, 6, 1, -1], [-12, 6, -1, -1], [12, -8, 1, 1], [63, -24, -1, 1], [26, -25, 1, 1], [-22, -69, 1, 1], [22, -69, -1, 1], [48, 78, 1, -1], [88, 27, -1, 1], [-22, 43, 1, 1], [22, 61, -1, 1], [10, 133, -1, -1]]
	for group: Array in GROUPS:
		for i in 4:
			var at := Vector3(group[0], 0, group[1]) + Vector3((i % 2) * 1.35 * group[2], 0, floori(i / 2.0) * 1.35 * group[3])
			if builder.is_floor(at, 0.6) and (i < 3 or _rng.randf() < 0.5):
				add_child(Breakable.create(Breakable.SUPPLIES if i == 0 and GROUPS.find(group) % 3 == 1 else KINDS[_rng.randi() % KINDS.size()], at, _rng.randf() * TAU))


# --- Monstros --------------------------------------------------------------------------------


func _add_spawner(zone: Dictionary) -> MonsterSpawner:
	var spawner := super(zone)
	if not (zone["monster_id"] as String).begins_with("boss_"):
		spawner.accepts = _is_spawn_point
	if Echoes.is_running():
		spawner.level = PlayerSession.echo["level"]
		spawner.more_elites = Echoes.value("elite_chance")
	return spawner


func _is_spawn_point(point: Vector3) -> bool:
	if not builder.is_floor(point, 1.4) or point.z > 76.0 or absf(point.x) < 7.0 and point.z < 26.0:
		return false
	for node: Node3D in seals.values() + cages.values() + mirrors.mirrors + garden_lamps:
		if point.distance_to(node.global_position) < 3.4:
			return false
	return point.distance_to(COURT) > 6.5


func _on_monster_spawned(monster: Monster) -> void:
	if not monster is BossMonster:
		return
	var is_queen := monster is NaevraBoss
	var foe := monster as BossMonster
	if is_queen:
		boss = foe
		(foe as NaevraBoss).dark = throne_dark
		(foe as NaevraBoss).lamps = throne_lamps
	var lines: Array = ["Naevra, a Rainha sem Aurora", "Fase 2: as raízes prendem. Golpeie para se soltar", "Fase final: quando a sala apagar, acenda os lampiões"] if is_queen \
		else ["Morvane, o Castelão de Pedra", "Fase 2: os guardas do salão acordam", "Fase final: procure a passagem entre as lanças"]
	foe.engaged.connect(func() -> void:
		GameAudio.play_music("naevra" if is_queen else "dusk")
		hud.track_boss(foe)
		hud.show_banner(lines[0]))
	foe.phase_changed.connect(func(phase: int) -> void: hud.show_banner(lines[phase]))
	foe.disengaged.connect(func() -> void:
		_calm()
		_track_echo())
	foe.died.connect(_on_boss_died.bind(is_queen))


func _calm() -> void:
	GameAudio.play_music(music)
	hud.hide_boss()


func _on_boss_died(_monster: Monster, is_queen: bool) -> void:
	_calm()
	if not is_queen:
		if _hall_door.visible:
			_lift(_hall_door)
			hud.show_banner("Morvane caiu\nA porta do trono se abriu")
			Sfx.play_ui("crystal", self)
		return
	hud.show_banner("Naevra baixou a coroa")
	for lamp in throne_lamps:
		lamp.set_lit(true)
	if Echoes.is_running():
		_finish_echo("boss_naevra", THRONE + Vector3(0, 0, 8), THRONE + Vector3(-9, 0, 11))
	# Atalho de volta, para não atravessar o castelo inteiro.
	if not has_node("Atalho"):
		_add_portal({"to_map": "ysmerel_realm", "label": "Voltar a Ysmerel", "pos": [0, 0, -92]})
		get_child(-1).name = "Atalho"
