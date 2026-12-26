class_name CryptOfEmbers
extends DungeonMap
## Cripta das Brasas: plataformas de pedra sobre a lava, com armadilhas, altar, arsenal e a arena de Ignis.

const SPAWN_POINT := Vector3(0.0, 0.0, 106.0)
const LAVA := preload("res://assets/shaders/lava.gdshader")
const DOOR := preload("res://assets/shaders/ember_door.gdshader")
const QUEST_ID := "q_main_03_ember_seal"
const DOOR_Z := -74.0
const WAVE_SIZE := 5
const CHEST_LEVEL := 8
## Ecos: onde fica o orbe que os conta e o ritmo dos círculos de brasa do efeito "Teto em Brasa".
const ECHO_SPOT := Vector3(-9, 0, 101)
const ECHO_FLAME := Color("#a878ff")
const EMBER_INTERVAL := 6.5
const EMBER_RADIUS := 2.6
const EMBER_DELAY := 1.2

const STONE := Color(0.76, 0.72, 0.74)
const WARM := Color(0.8, 0.66, 0.6)
const COLD := Color(0.68, 0.7, 0.8)

var boss: IgnisBoss
var altar: CryptObject
var wave: Array[Monster] = []
var echo_panel := EchoPanel.new()
## O orbe da entrada e, depois da visita, o da arena.
var echo_orbs: Array[CryptObject] = []
var echo_kills := 0
var echo_falls := 0

var _door: StaticBody3D
var _door_hint_left := 0.0
var _until_embers := 0.0
## Falso enquanto a Cripta é montada: o selo de quem já venceu some sem aviso.
var _is_built := false


func _init() -> void:
	map_id = "crypt_of_embers"
	music = "crypt"
	spawn_point = SPAWN_POINT


func _build_world() -> void:
	if Echoes.is_running():
		flame_color = ECHO_FLAME
		own_light = 0.2
	# Sempre a mesma Cripta, a cada visita.
	_rng.seed = 7
	_flame_material = MonsterVisual.ethereal(Color("#ff6a1a"), Color("#ffd98a"), 1.6) if not Echoes.is_running() else MonsterVisual.ethereal(Color("#6a35ff"), Color("#d8c0ff"), 1.6)
	builder.add_room(Vector2(-20, 76), Vector2(20, 124), COLD)
	builder.add_room(Vector2(-8, -80), Vector2(8, 76), STONE)
	builder.add_room(Vector2(-64, 12), Vector2(-16, 58), STONE)
	builder.add_room(Vector2(-16, 30), Vector2(-8, 40), STONE)
	builder.add_room(Vector2(20, -36), Vector2(74, 16), WARM)
	builder.add_room(Vector2(8, -16), Vector2(20, -4), WARM)
	builder.add_room(Vector2(-76, -76), Vector2(-34, -34), COLD)
	builder.add_room(Vector2(-34, -60), Vector2(-8, -50), COLD)
	builder.add_circle(Vector2(0, -110), 34.0, WARM)
	builder.build(self)
	_add_lava()
	_add_wall_props()
	_add_columns()
	_add_traps()
	_add_breakables()
	_add_details()
	_add_chests()
	_add_altar()
	_add_door()
	_add_machines()
	_add_floor_details()
	_add_echoes()


## Corredores, a arena de Ignis, as armadilhas e a frente dos baús ficam livres.
func is_passage(point: Vector2) -> bool:
	return absf(point.x) < 9.5 and point.y < 78.0 or point.distance_to(Vector2(0, -110)) < 35.0 \
			or point.x < -50.0 and absf(point.y - 35.0) < 7.0 or absf(point.y - 35.0) < 6.0 and point.x > -24.0 and point.x < 0.0 \
			or absf(point.y + 10.0) < 6.5 and point.x > 0.0 and point.x < 30.0 or absf(point.y + 55.0) < 5.5 and point.x > -42.0 and point.x < 0.0 \
			or point.distance_to(Vector2(-55, -72)) < 6.0


func _add_spawner(zone: Dictionary) -> void:
	super(zone)
	var spawner := spawners[zone["monster_id"]]
	spawner.accepts = _is_spawn_point
	if Echoes.is_running():
		spawner.level = PlayerSession.echo["level"]
		spawner.more_elites = Echoes.value("elite_chance")


## Longe das paredes e fora dos corredores, para ninguém nascer atrás de um muro.
func _is_spawn_point(point: Vector3) -> bool:
	return builder.is_floor(point, 1.6) and absf(point.x) > 17.0


func _process(delta: float) -> void:
	if Echoes.is_running():
		_run_echo(delta)
	_door_hint_left -= delta
	if is_door_closed() and _door_hint_left <= 0.0 and player.global_position.distance_to(_door.global_position) < 5.0:
		_door_hint_left = 5.0
		hud.show_notice(_door_hint())


# --- Cenário ---------------------------------------------------------------------------------


func _add_lava() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(320, 380)
	var material := ShaderMaterial.new()
	material.shader = LAVA
	plane.material = material
	var lava := MeshInstance3D.new()
	lava.name = "Lava"
	lava.mesh = plane
	lava.position = Vector3(0, -4.0, -10)
	add_child(lava)


## Tochas, estandartes e teias ao longo das paredes altas.
func _add_wall_props() -> void:
	for wall in builder.walls:
		if wall["side"] == "s":
			continue
		var from: Vector3 = wall["from"]
		var to: Vector3 = wall["to"]
		var length := from.distance_to(to)
		var inward: Vector3 = wall["inward"]
		var yaw := atan2(inward.x, inward.z)
		# Um enfeite a cada 8 m, alternando tocha e estandarte.
		var count := floori(length / 8.0) if length >= 6.0 else 0
		for i in maxi(count, 1 if length >= 6.0 else 0):
			var point := from.lerp(to, (i + 0.5) / maxf(count, 1.0))
			if i % 2 == 0:
				_add_torch(point + inward * 0.3 + Vector3.UP * 2.1, yaw)
			else:
				var banner := _piece("banner_wall", point + inward * 0.42 + Vector3.UP * 3.7, yaw)
				banner.scale = Vector3.ONE * 1.15


## A Cripta foi uma fundição: engrenagens nas paredes, canos no alto e caldeiras ainda acesas.
func _add_machines() -> void:
	var machines := Steampunk.new()
	machines.name = "Machines"
	add_child(machines)
	for wall in builder.walls:
		var from: Vector3 = wall["from"]
		var to: Vector3 = wall["to"]
		var length := from.distance_to(to)
		if wall["side"] == "s" or length < 12.0:
			continue
		var inward: Vector3 = wall["inward"]
		var facing := Basis(Vector3.UP, atan2(inward.x, inward.z))
		var count := floori(length / 16.0) + 1
		for i in count:
			# Entre uma tocha e um estandarte, que ficam a cada 8 m.
			var point := from.lerp(to, (i + 0.5) / count) + inward * 0.35
			var big := machines.add_gear(1.25, 14, 0.2, Steampunk.BRASS, 0.35)
			big.transform = Transform3D(facing, point + Vector3.UP * 2.3)
			var small := machines.add_gear(0.7, 8, 0.2, Steampunk.COPPER, -0.62)
			small.transform = Transform3D(facing, point + Vector3.UP * 3.35 + facing.x * 1.35)
		machines.add_wall_pipe(from + inward * 0.4 + Vector3.UP * 1.0, to + inward * 0.4 + Vector3.UP * 1.0)
	for spot: Vector3 in [Vector3(-17, 0, 110), Vector3(17, 0, 96), Vector3(-61.5, 0, 36), Vector3(71.5, 0, -8), Vector3(-73.5, 0, -48)]:
		machines.add_boiler(Transform3D(Basis(Vector3.UP, -signf(spot.x) * PI / 2.0), spot), 1.25)
	for spot: Vector3 in [Vector3(0, 0, 60), Vector3(3, 0, 8), Vector3(-3, 0, -40), Vector3(-30, 0, 46), Vector3(50, 0, -26), Vector3(-10, 0, -98), Vector3(12, 0, -122)]:
		machines.add_vent(spot)


func _add_columns() -> void:
	for z in range(-64, 72, 16):
		for side: float in [-6.6, 6.6]:
			# Deixa livres as passagens laterais.
			var blocks_west: bool = side < 0.0 and (absf(z - 35.0) < 8.0 or absf(z + 55.0) < 8.0)
			var blocks_east: bool = side > 0.0 and absf(z + 10.0) < 9.0
			if not blocks_west and not blocks_east:
				_add_column("column2", Vector3(side, 0, z))
	for corner: Vector2 in [Vector2(-14, 84), Vector2(14, 84), Vector2(-14, 104), Vector2(14, 104)]:
		_add_column("column", Vector3(corner.x, 0, corner.y))
	for i in 10:
		var angle := TAU * (i + 0.5) / 10.0
		_add_column("column", Vector3(sin(angle) * 28.0, 0, -110.0 + cos(angle) * 28.0))
	for corner: Vector2 in [Vector2(28, -28), Vector2(66, -28), Vector2(28, 8), Vector2(-68, -68), Vector2(-42, -68), Vector2(-68, -42), Vector2(-42, -42)]:
		_add_column("column2", Vector3(corner.x, 0, corner.y))


func _add_traps() -> void:
	# Quatro fileiras na entrada do corredor; cada fileira sobe em uma vez diferente.
	for row in 4:
		for lane in 5:
			_add_trap(Vector3(-9.0 - row * 2.0, 0, 31.0 + lane * 2.0), row * 0.8)
	# Dentro da sala, uma faixa protege o baú.
	for lane in 5:
		_add_trap(Vector3(-55.0, 0, 31.0 + lane * 2.0), lane * 0.5)
		_add_trap(Vector3(-57.0, 0, 31.0 + lane * 2.0), 1.5 + lane * 0.5)


func _add_trap(at: Vector3, phase: float) -> void:
	var trap := SpikeTrap.new()
	trap.position = at
	trap.phase = phase
	add_child(trap)


func _add_breakables() -> void:
	const KINDS: PackedStringArray = ["barrel", "barrel2", "crate", "vase"]
	# Grupos encostados às paredes: canto e direção em que o grupo se espalha.
	const GROUPS := [
		[-17, 80, 1, 1], [17, 119, -1, -1], [-62, 56, 1, -1], [-62, 14, 1, 1], [-19, 14, -1, 1], [72, -34, -1, 1],
		[72, 14, -1, -1], [22, 14, 1, -1], [-74, -74, 1, 1], [-74, -36, 1, -1], [-36, -74, -1, 1], [-36, -36, -1, -1],
		[-56, -74, 1, 1], [-74, -56, 1, 1], [6, 60, -1, 1], [-6, 20, 1, 1], [6, 24, -1, 1], [-6, -24, 1, 1], [6, -34, -1, 1],
	]
	for group: Array in GROUPS:
		for i in 4:
			var offset := Vector3((i % 2) * 1.35 * group[2], 0, floori(i / 2.0) * 1.35 * group[3])
			if i < 3 or _rng.randf() < 0.5:
				var kind := KINDS[_rng.randi() % KINDS.size()]
				add_child(Breakable.create(Breakable.SUPPLIES if i == 0 and GROUPS.find(group) % 4 == 1 else kind, Vector3(group[0], 0, group[1]) + offset, _rng.randf() * TAU))


func _add_details() -> void:
	for i in 60:
		var point := Vector3(_rng.randf_range(-76, 74), 0, _rng.randf_range(-142, 122))
		if builder.is_floor(point, 1.0):
			var piece: String = ["skull", "floor_bricksseparate", "brick", "brick"][_rng.randi() % 4]
			_piece(piece, point, _rng.randf() * TAU)
	# A primeira é a do acampamento do Vey; as outras quebram o escuro no meio das salas.
	for at: Vector3 in [Vector3(4, 0, 93), Vector3(-30, 0, 24), Vector3(-44, 0, 48), Vector3(34, 0, -22), Vector3(58, 0, 2), Vector3(-55, 0, -55)]:
		_piece("woodfire", at, _rng.randf() * TAU).scale = Vector3.ONE * 1.3
		_add_box(at, Vector3(0.9, 0.8, 0.9))
		_add_light(at + Vector3.UP * 1.4, 12.0, 2.2)
	# Cavalos de pedra guardam a arena e, na parede do arsenal, ficam as espadas.
	for side: float in [-1.0, 1.0]:
		var horse := _piece("statue_horse", Vector3(side * 17.0, 0, 80), 0.0)
		horse.position.z -= 5.0
		_add_box(Vector3(side * 17.0, 0, 80), Vector3(1.7, 4.0, 1.7))
	for x: float in [-63.0, -47.0]:
		_piece("sword_wallmount", Vector3(x, 2.0, -75.9), 0.0).scale = Vector3.ONE * 1.6
	_salvage("sword_shield", Vector3(-55, 2.5, -75.85), 0.0, 1.1)
	for x: float in [-24.0, 24.0]:
		_add_light(Vector3(x, 3.0, -110), 16.0, 1.5, Color("#ff5a2a"))


## Quebra o piso liso: rachaduras com lava por baixo, engrenagens embutidas, entulho e velas.
func _add_floor_details() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var crack := ShaderMaterial.new()
	crack.shader = preload("res://assets/shaders/ember_crack.gdshader")
	for i in 90:
		var at := Vector3(rng.randf_range(-74, 72), 0.02 + i * 0.0002, rng.randf_range(-140, 122))
		var side := rng.randf_range(7.0, 13.0)
		if not builder.is_floor(at, side * 0.42):
			continue
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * side
		plane.material = crack
		_add_flat(plane, at)
	# Mecanismos da antiga fundição, presos no chão das salas.
	for spot: Array in [[Vector3(0, 0, 99), 4.6], [Vector3(-44, 0, 34), 4.2], [Vector3(46, 0, -12), 4.8], [Vector3(-55, 0, -55), 4.6], [Vector3(0, 0, -110), 9.0], [Vector3(0, 0, 35), 3.0], [Vector3(0, 0, -10), 3.0], [Vector3(0, 0, -55), 3.0]]:
		for ring: Array in [[1.0, Color(0.5, 0.44, 0.46), 22], [0.62, Steampunk.BRASS, 14]]:
			var gear := _add_flat(Steampunk.gear_mesh(spot[1] * ring[0], ring[2], 0.05), spot[0] + Vector3.UP * (0.012 if ring[0] == 1.0 else 0.03))
			gear.rotation = Vector3(-PI / 2.0, rng.randf() * TAU, 0.0)
			gear.material_override = Steampunk.metal_material((ring[1] as Color).darkened(0.35))
	var wax := MeshKit.begin()
	var fire := MeshKit.begin()
	for i in 150:
		var at := Vector3(rng.randf_range(-76, 74), 0, rng.randf_range(-142, 122))
		if not builder.is_floor(at, 0.7) or builder.is_floor(at, 3.4):
			continue
		# Junto às paredes: entulho em montes e grupos de velas.
		if i % 3 == 0:
			for k in 4:
				var foot := at + Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
				var tall := rng.randf_range(0.15, 0.5)
				MeshKit.lathe(wax, [Vector2(0.11, 0.0), Vector2(0.075, 0.05), Vector2(0.07, tall), Vector2(0.0, tall)], 7, Color.WHITE, foot)
				MeshKit.lathe(fire, [Vector2(0.0, 0.0), Vector2(0.045, 0.06), Vector2(0.0, 0.2)], 6, Color.WHITE, foot + Vector3.UP * tall)
		else:
			for k in 5:
				var rubble := _piece(["brick", "brick", "floor_bricksseparate", "skull"][rng.randi() % 4], at + Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8)), rng.randf() * TAU)
				rubble.scale = Vector3.ONE * rng.randf_range(0.9, 1.6)
	MeshKit.instance(self, wax, MeshKit.matte(Color("#cbb795")))
	MeshKit.instance(self, fire, _flame_material)


# --- Baús e altar ----------------------------------------------------------------------------


func _add_chests() -> void:
	add_chest("chest_blades", Vector3(-61, 0, 35), PI / 2.0, func() -> Array[Dictionary]:
		return [LootTable.gold_drop(220), LootTable.material_drop("gem_soul"), _equipment("arm_valen_plate", "magic")])
	add_chest("chest_armory", Vector3(-55, 0, -72), 0.0, func() -> Array[Dictionary]:
		return [LootTable.gold_drop(300), LootTable.material_drop("gem_bless"), _equipment("arm_valen_plate", "rare")], true, true)
	_add_hoard(Vector3(-55, 0, -72), 0.0)
	_add_furniture()


## O acampamento do Vey, a banca do Ren, o refeitório dos guardas e a mesa do ossomante.
func _add_furniture() -> void:
	_add_table(Vector3(10, 0, 91), 0.35, ["plate_food", "candles"])
	_add_table(Vector3(-30, 0, 52), 0.0, ["candles", "plate_food"])
	_add_table(Vector3(-22, 0, 19), 0.6, ["plate_food", "keyring"])
	_add_table(Vector3(-46, 0, -62), -0.4, ["candles", "keyring"])
	for spot: Array in [[Vector3(70.6, 0, 5), -PI / 2.0], [Vector3(-18, 0, 115), PI / 2.0], [Vector3(-62, 0, 22), PI / 2.0]]:
		_salvage("keg_decorated", spot[0], spot[1], 0.72)
		_add_box(spot[0], Vector3(1.5, 1.4, 2.5))


func _equipment(item_id: String, rarity: String) -> Dictionary:
	return LootTable.equipment_drop(GameDatabase.get_item_by_id(item_id), rarity, CHEST_LEVEL)


func _add_altar() -> void:
	altar = CryptObject.create("ember_altar", "tocar o altar (desafio)", Vector3(47, 0, -10), Vector3(1.8, 2.3, 1.8))
	add_child(altar)
	altar.add_child(load(PIECES % "pedestal2").instantiate())
	_flames.append(MonsterVisual.blob(altar, Vector3(0, 3.0, 0), Vector3(0.8, 1.4, 0.8), _flame_material, MonsterVisual.cone(1.0, 0.5)))
	_add_light(Vector3(47, 3.4, -9), 13.0, 2.4, Color("#ff6a2a"))
	altar.used.connect(_start_wave)
	player.combat.player_died.connect(_cancel_wave)


## Desafio do altar: os cultistas vêm todos de uma vez, e a relíquia sai quando o último cai.
func _start_wave() -> void:
	altar.set_usable(false)
	hud.show_banner("O altar desperta")
	Sfx.play("roar", altar)
	for i in WAVE_SIZE:
		var angle := TAU * i / WAVE_SIZE
		var monster := MonsterSpawner.create("ash_cultist" if i % 2 == 0 else "ember_skeleton", altar.position, 26.0, PlayerSession.echo.get("level", 0))
		Echoes.prepare(monster)
		monster.position = altar.position + Vector3(sin(angle), 0.02, cos(angle)) * 8.0
		monster.died.connect(_on_wave_monster_died)
		add_child(monster)
		wave.append(monster)
		Vfx.shockwave(self, monster.position, 1.8, Color(1.0, 0.45, 0.12, 0.95), 0.5)


func _on_wave_monster_died(monster: Monster) -> void:
	wave.erase(monster)
	_on_monster_died(monster)
	if not wave.is_empty():
		return
	hud.show_banner("Altar purificado")
	HeroProgress.count("altar")
	var drops: Array[Dictionary] = [LootTable.gold_drop(260), LootTable.material_drop("gem_chaos")]
	if altar.id not in PlayerSession.opened:
		PlayerSession.opened.append(altar.id)
		drops.append(_equipment("acc_aether_pendant", "excellent"))
	LootDrop.scatter(self, null, altar.position + Vector3(0, 0, 3), drops)
	# O altar volta a aceitar o desafio depois de um tempo.
	await get_tree().create_timer(90.0, false).timeout
	altar.set_usable(true)


func _cancel_wave() -> void:
	if wave.is_empty():
		return
	for monster in wave:
		monster.queue_free()
	wave.clear()
	altar.set_usable(true)


# --- Selo e chefe ----------------------------------------------------------------------------


func _add_door() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(16, 5)
	var material := ShaderMaterial.new()
	material.shader = DOOR
	quad.material = material
	var veil := MeshInstance3D.new()
	veil.mesh = quad
	veil.position.y = 2.5
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_door = _add_box(Vector3(0, 0, DOOR_Z), Vector3(16, 9, 0.8))
	_door.name = "Selo"
	_door.add_child(veil)
	QuestLog.changed.connect(_update_door)
	_update_door()
	_is_built = true


func is_door_closed() -> bool:
	return _door.visible


## O selo cai quando a missão já não pede esqueletos nem cultistas.
func _update_door() -> void:
	if Echoes.is_running():
		return
	var quest := _quest()
	var open := QuestLog.state(quest) in [QuestLog.State.READY, QuestLog.State.DONE]
	if QuestLog.state(quest) == QuestLog.State.ACTIVE:
		open = true
		for i in quest["objectives"].size():
			if quest["objectives"][i]["target_id"] != "boss_ignis_cinder_king" and not QuestLog.is_objective_done(quest, i):
				open = false
	if open and _door.visible:
		_open_door()


func _open_door() -> void:
	_door.hide()
	_door.collision_layer = 0
	if _is_built:
		hud.show_banner("O selo da arena se quebrou")
		Sfx.play_ui("crystal", self)


func _door_hint() -> String:
	if Echoes.is_running():
		return "Selo intacto. Faltam %d derrotas" % maxi(0, int(Echoes.rules()["kills"]) - echo_kills)
	match QuestLog.state(_quest()):
		QuestLog.State.LOCKED:
			return "Selo intacto. Termine antes as missões do Bastião"
		QuestLog.State.AVAILABLE:
			return "Selo intacto. Fale com o Erudito Vey, na entrada"
	return "Selo intacto. Ainda há esqueletos ou cultistas a derrotar"


func _quest() -> Dictionary:
	for quest: Dictionary in GameDatabase.quests:
		if quest["id"] == QUEST_ID:
			return quest
	return {}


func _on_monster_spawned(monster: Monster) -> void:
	if monster is not IgnisBoss:
		return
	boss = monster
	boss.engaged.connect(func() -> void:
		GameAudio.play_music("ignis")
		HeroProgress.potion_used = false
		hud.track_boss(boss)
		hud.show_banner("Ignis, o Rei Cinza"))
	boss.disengaged.connect(func() -> void:
		GameAudio.play_music(music)
		hud.hide_boss()
		_track_echo())
	boss.phase_changed.connect(func(phase: int) -> void:
		hud.show_banner(["", "Fase 2: a cruz de fogo gira", "Fase final: fuja das bordas em chamas"][phase]))
	boss.died.connect(_on_boss_died)


func _on_boss_died(_monster: Monster) -> void:
	GameAudio.play_music(music)
	hud.hide_boss()
	hud.show_banner("Ignis foi derrotado")
	if not HeroProgress.potion_used:
		HeroProgress.count("ignis_no_potion")
	if Echoes.is_running():
		_finish_echo()
	# Atalho de volta, para não atravessar a Cripta inteira.
	if not has_node("Atalho"):
		_add_portal({"to_map": "valen_bastion", "label": "Voltar ao Bastião", "pos": [0, 0, -92]})
		get_child(-1).name = "Atalho"


# --- Ecos ------------------------------------------------------------------------------------


func _add_echoes() -> void:
	add_child(echo_panel)
	echo_panel.setup(player.combat)
	_add_orb("echo_orb", ECHO_SPOT)
	if not Echoes.is_running():
		return
	player.combat.player_died.connect(func() -> void: echo_falls += 1)
	# Luz de lembrança: tudo o que era brasa fica violeta.
	var air: Environment = $WorldEnvironment.environment.duplicate()
	air.ambient_light_color = Color(0.5, 0.44, 0.98)
	air.ambient_light_energy = 0.8
	air.fog_light_color = Color(0.2, 0.1, 0.46)
	air.fog_density = 0.011
	$WorldEnvironment.environment = air
	_until_embers = EMBER_INTERVAL * 2.0
	_announce_echo.call_deferred()


## Orbe de memória preso em aros de latão. Escuro enquanto o herói não pode usá-lo.
func _add_orb(id: String, at: Vector3) -> void:
	var orb := CryptObject.create(id, "ouvir os ecos", at, Vector3(1.3, 2.2, 1.3))
	add_child(orb)
	echo_orbs.append(orb)
	var is_lit := Echoes.problem(player.combat.level) == ""
	var foot := MeshKit.begin()
	MeshKit.lathe(foot, [Vector2(0.7, 0.0), Vector2(0.7, 0.16), Vector2(0.42, 0.28), Vector2(0.2, 0.55), Vector2(0.17, 0.95), Vector2(0.4, 1.12), Vector2(0.34, 1.16), Vector2(0.0, 1.1)], 14)
	MeshKit.instance(orb, foot, Steampunk.metal_material(Steampunk.IRON))
	var rings := MeshKit.begin()
	MeshKit.hoop(rings, Vector3(0, 1.72, 0), 0.56, 0.035)
	MeshKit.hoop(rings, Vector3(0, 1.72, 0), 0.6, 0.03, 0.0, TAU, Basis(Vector3.UP, PI / 2.0))
	MeshKit.hoop(rings, Vector3(0, 1.72, 0), 0.52, 0.025, 0.0, TAU, Basis(Vector3.RIGHT, 1.2))
	MeshKit.instance(orb, rings, Steampunk.metal_material(Steampunk.BRASS))
	MonsterVisual.blob(orb, Vector3(0, 1.72, 0), Vector3.ONE * 0.82, MonsterVisual.ethereal(Color("#5a2ad0"), Color("#d8c0ff"), 1.7) if is_lit else MeshKit.matte(Color("#2c2836")))
	if is_lit:
		_add_light(at + Vector3(0, 2.0, 0.9), 7.0, 2.0, ECHO_FLAME)
	var label := Label3D.new()
	label.text = "Ecos da Cripta"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = UiStyle.font_size(44)
	label.outline_size = 14
	label.pixel_size = 0.007
	label.modulate = Color("#cbb0ff") if is_lit else Color("#8f879c")
	label.position.y = 2.9
	label.visibility_range_end = 26.0
	orb.add_child(label)
	orb.used.connect(echo_panel.open)


func _announce_echo() -> void:
	hud.show_banner("Ecos da Cripta\n%s" % Echoes.names())
	for side: String in ["good", "bad"]:
		hud.show_notice("%s: %s" % [PlayerSession.echo[side]["name"], PlayerSession.echo[side]["text"]], UiStyle.GOOD if side == "good" else UiStyle.BAD)
	_track_echo()


func _track_echo() -> void:
	if not Echoes.is_running() or echo_orbs.size() > 1:
		return
	var needed := int(Echoes.rules()["kills"])
	hud.track_event("Ecos: %d de %d" % [echo_kills, needed] if is_door_closed() else "O selo caiu: enfrente Ignis", float(echo_kills) / needed)
	hud.note_boss(Echoes.names())


func _on_monster_died(monster: Monster) -> void:
	super(monster)
	if not Echoes.is_running() or not is_door_closed():
		return
	echo_kills += 1
	if echo_kills >= int(Echoes.rules()["kills"]):
		_open_door()
	_track_echo()


## Com "Teto em Brasa", círculos de brasa aparecem onde o herói está. O acampamento da entrada é seguro.
func _run_echo(delta: float) -> void:
	if Echoes.value("embers") <= 0.0 or echo_orbs.size() > 1 or player.global_position.z > 74.0 or not player.input_enabled:
		return
	_until_embers -= delta
	if _until_embers > 0.0:
		return
	_until_embers = EMBER_INTERVAL
	for i in 2:
		var at := player.global_position + (Vector3.ZERO if i == 0 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(3.0, 5.0))
		at.y = 0.0
		Vfx.telegraph(self, at, EMBER_RADIUS, EMBER_DELAY)
		get_tree().create_timer(EMBER_DELAY, false).timeout.connect(_burst_ember.bind(at))


func _burst_ember(at: Vector3) -> void:
	Vfx.shockwave(self, at, EMBER_RADIUS, Color(1.0, 0.45, 0.12, 0.95), 0.4)
	Sfx.play("impact", player, -14.0)
	if player.can_be_hit() and player.global_position.distance_to(at) < EMBER_RADIUS:
		var level: int = PlayerSession.echo.get("level", int(Echoes.rules()["min_level"]))
		player.health.take_damage(player.health.maximum * Echoes.value("embers") + level, false, null, true)


## Ignis caiu: baú de prêmio e um orbe ali mesmo, para emendar outra visita.
func _finish_echo() -> void:
	var is_first: bool = HeroProgress.counters.get("echo", 0) == 0
	HeroProgress.count("echo")
	spawners["boss_ignis_cinder_king"].max_alive = 0
	hud.show_banner("Eco vencido\nAbra o baú da arena")
	var level: int = PlayerSession.echo["level"]
	var prizes := int(Echoes.value("prize")) + (1 if echo_falls == 0 else 0)
	var chest := add_chest("echo_chest", Vector3(0, 0, -101), 0.0, func() -> Array[Dictionary]: return LootTable.echo_reward(level, is_first, prizes), false, true)
	_add_hoard(chest.position, 0.0)
	Steampunk.add_halo(chest, Vector3(0, 0.9, 0), ECHO_FLAME, 3.4)
	_add_orb("echo_orb_arena", Vector3(-8, 0, -97))
