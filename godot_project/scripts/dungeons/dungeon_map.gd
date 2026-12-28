class_name DungeonMap
extends GameMap
## Base das masmorras: salas em grade de DungeonBuilder, tochas, colunas, luzes e peças do pacote de masmorra.

const PIECES := "res://assets/environment/dungeon/%s.fbx"
## Ritmo dos círculos que caem sob o herói com o efeito "ceiling" dos ecos.
const HAIL_INTERVAL := 6.5
const HAIL_RADIUS := 2.6
const HAIL_DELAY := 1.2
## Objetos do KayKit, com as cores do jogo.
const SALVAGE := "res://assets/environment/salvage/%s.glb"

static var _salvage_material: StandardMaterial3D

var builder := DungeonBuilder.new()
## Cor das tochas. As luzes de outra cor puxam para ela o quanto "own_light" deixar.
var flame_color := Color("#ff8a35")
var own_light := 1.0

var echo_panel := EchoPanel.new()
## O orbe da entrada e, depois da visita, o da arena.
var echo_orbs: Array[CryptObject] = []
var echo_kills := 0
var echo_falls := 0
## Cor da masmorra durante um eco.
var echo_flame := Color("#a878ff")
var _until_hail := 0.0

var _rng := RandomNumberGenerator.new()
var _flames: Array[MeshInstance3D] = []
var _flame_material: ShaderMaterial


func is_town() -> bool:
	return false


func has_floor(point: Vector2) -> bool:
	return builder.is_floor(Vector3(point.x, 0.0, point.y), 0.6)


## Verdadeiro enquanto o selo da arena está de pé.
func is_door_closed() -> bool:
	return false


func _open_door() -> void:
	pass


func _process(delta: float) -> void:
	super(delta)
	if Echoes.is_running():
		_run_echo(delta)


func _add_torch(at: Vector3, yaw: float) -> void:
	_piece("torch", at, yaw).scale = Vector3.ONE * 1.3
	var tip := at + Vector3.UP * 1.05 + Vector3(sin(yaw), 0, cos(yaw)) * 0.1
	_flames.append(MonsterVisual.blob(self, tip, Vector3(0.34, 0.6, 0.34), _flame_material, MonsterVisual.cone(1.0, 0.5)))
	_add_light(tip + Vector3(sin(yaw), 0.1, cos(yaw)) * 0.7, 9.0, 1.7)


func _add_light(at: Vector3, reach: float, energy: float, color := flame_color) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = flame_color.lerp(color, own_light) if color != flame_color else color
	light.light_energy = energy
	light.omni_range = reach
	light.position = at
	light.distance_fade_enabled = true
	light.distance_fade_begin = 28.0
	light.distance_fade_length = 10.0
	add_child(light)
	return light


func _add_column(piece: String, at: Vector3) -> void:
	_piece(piece, at, 0.0)
	_add_box(at, Vector3(1.1, 4.0, 1.1))


func _add_flat(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 45.0
	add_child(node)
	return node


func _piece(piece: String, at: Vector3, yaw: float) -> Node3D:
	var node: Node3D = load(PIECES % piece).instantiate()
	node.position = at
	node.rotation.y = yaw
	add_child(node)
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = 50.0
	return node


## Objeto do pacote "salvage". "size" é a largura em relação ao modelo original.
func _salvage(piece: String, at: Vector3, yaw: float, size := 1.0) -> Node3D:
	var node := create_salvage(piece)
	node.position = at
	node.rotation.y = yaw
	node.scale = Vector3.ONE * size
	add_child(node)
	return node


static func create_salvage(piece: String) -> Node3D:
	if _salvage_material == null:
		_salvage_material = StandardMaterial3D.new()
		_salvage_material.albedo_texture = load("res://assets/environment/salvage/salvage_colors.png")
		_salvage_material.roughness = 0.75
		_salvage_material.metallic_specular = 0.35
	var node: Node3D = load(SALVAGE % piece).instantiate()
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _salvage_material
		mesh.visibility_range_end = 45.0
	return node


## Mesa posta, com velas acesas e uma cadeira de cada lado.
func _add_table(at: Vector3, yaw: float, on_top: PackedStringArray) -> void:
	_salvage("table_medium", at, yaw, 0.85)
	_add_box(at, Vector3(1.7, 0.9, 1.7))
	var turn := Basis(Vector3.UP, yaw)
	for side: float in [-1.0, 1.0]:
		_salvage("chair", at + turn * Vector3(side * 1.35, 0, 0.1), yaw - side * PI / 2.0 + _rng.randf_range(-0.3, 0.3), 0.85)
	for i in on_top.size():
		var spot := at + turn * Vector3(-0.38 + 0.76 * i, 0.85, 0.12 - 0.3 * (i % 2))
		_salvage(on_top[i], spot, yaw + i * 1.3, 0.62 if on_top[i] != "keyring" else 0.45)
		if on_top[i] == "candles":
			_add_light(spot + Vector3.UP * 1.1, 5.0, 0.7, Color("#ffb060"))


## Moedas empilhadas dos dois lados de um baú.
func _add_hoard(at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	_salvage("coin_stack", at + turn * Vector3(-1.5, 0, 0.1), yaw + 0.4, 0.6)
	_salvage("coin_stack", at + turn * Vector3(1.45, 0, -0.2), yaw - 1.1, 0.48)
	_salvage("coin_stack", at + turn * Vector3(1.75, 0, 0.55), yaw + 2.0, 0.34)


func _add_box(at: Vector3, size: Vector3) -> StaticBody3D:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = size.y / 2.0
	var body := StaticBody3D.new()
	body.collision_layer = 16
	body.collision_mask = 0
	body.position = at
	body.add_child(shape)
	add_child(body)
	return body


# --- Ecos ------------------------------------------------------------------------------------


## Os números e textos dos ecos deste lugar.
func echo_rules() -> Dictionary:
	return Echoes.places()[map_id]


## "air": cores da lembrança, {"light", "energy", "fog", "density"}.
func _add_echoes(air: Dictionary) -> void:
	add_child(echo_panel)
	echo_panel.setup(player.combat, map_id)
	var spot: Array = echo_rules()["orb"]
	_add_orb("echo_orb", Vector3(spot[0], 0, spot[1]))
	if not Echoes.is_running():
		return
	player.combat.player_died.connect(func() -> void: echo_falls += 1)
	var look: Environment = $WorldEnvironment.environment.duplicate()
	look.ambient_light_color = air["light"]
	look.ambient_light_energy = air["energy"]
	look.fog_light_color = air["fog"]
	look.fog_density = air["density"]
	$WorldEnvironment.environment = look
	_until_hail = HAIL_INTERVAL * 2.0
	_announce_echo.call_deferred()


## Orbe de memória preso em aros de latão. Escuro enquanto o herói não pode usá-lo.
func _add_orb(id: String, at: Vector3) -> void:
	var orb := CryptObject.create(id, "ouvir os ecos", at, Vector3(1.3, 2.2, 1.3))
	add_child(orb)
	echo_orbs.append(orb)
	var is_lit := Echoes.problem(player.combat.level, map_id) == ""
	var foot := MeshKit.begin()
	MeshKit.lathe(foot, [Vector2(0.7, 0.0), Vector2(0.7, 0.16), Vector2(0.42, 0.28), Vector2(0.2, 0.55), Vector2(0.17, 0.95), Vector2(0.4, 1.12), Vector2(0.34, 1.16), Vector2(0.0, 1.1)], 14)
	MeshKit.instance(orb, foot, Steampunk.metal_material(Steampunk.IRON))
	var rings := MeshKit.begin()
	MeshKit.hoop(rings, Vector3(0, 1.72, 0), 0.56, 0.035)
	MeshKit.hoop(rings, Vector3(0, 1.72, 0), 0.6, 0.03, 0.0, TAU, Basis(Vector3.UP, PI / 2.0))
	MeshKit.hoop(rings, Vector3(0, 1.72, 0), 0.52, 0.025, 0.0, TAU, Basis(Vector3.RIGHT, 1.2))
	MeshKit.instance(orb, rings, Steampunk.metal_material(Steampunk.BRASS))
	MonsterVisual.blob(orb, Vector3(0, 1.72, 0), Vector3.ONE * 0.82, MonsterVisual.ethereal(echo_flame.darkened(0.45), echo_flame.lightened(0.5), 1.7) if is_lit else MeshKit.matte(Color("#2c2836")))
	if is_lit:
		_add_light(at + Vector3(0, 2.0, 0.9), 7.0, 2.0, echo_flame)
	var label := Label3D.new()
	label.text = echo_rules()["name"]
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = UiStyle.font_size(44)
	label.outline_size = 14
	label.pixel_size = 0.007
	label.modulate = echo_flame.lightened(0.4) if is_lit else Color("#8f879c")
	label.position.y = 2.9
	label.visibility_range_end = 26.0
	orb.add_child(label)
	orb.used.connect(echo_panel.open)


func _announce_echo() -> void:
	hud.show_banner("%s\n%s" % [echo_rules()["name"], Echoes.names()])
	for side: String in ["good", "bad"]:
		hud.show_notice("%s: %s" % [PlayerSession.echo[side]["name"], PlayerSession.echo[side]["text"]], UiStyle.GOOD if side == "good" else UiStyle.BAD)
	_track_echo()


func _track_echo() -> void:
	if not Echoes.is_running() or echo_orbs.size() > 1:
		return
	var needed := int(echo_rules()["kills"])
	hud.track_event("Ecos: %d de %d" % [echo_kills, needed] if is_door_closed() else "O selo caiu: enfrente %s" % echo_rules()["boss"], minf(float(echo_kills) / needed, 1.0))
	hud.note_boss(Echoes.names())


## O selo cai depois de tantas derrotas.
func _count_for_echo(amount: int) -> void:
	if not Echoes.is_running() or not is_door_closed():
		return
	echo_kills += amount
	if echo_kills >= int(echo_rules()["kills"]):
		_open_door()
	_track_echo()


func _on_monster_died(monster: Monster) -> void:
	super(monster)
	_count_for_echo(1)


## Com o efeito "ceiling", círculos aparecem onde o herói está. O acampamento da entrada é seguro.
func _run_echo(delta: float) -> void:
	if Echoes.value("embers") <= 0.0 or echo_orbs.size() > 1 or player.global_position.z > 74.0 or not player.input_enabled:
		return
	_until_hail -= delta
	if _until_hail > 0.0:
		return
	_until_hail = HAIL_INTERVAL
	for i in 2:
		var at := player.global_position + (Vector3.ZERO if i == 0 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(3.0, 5.0))
		at.y = 0.0
		Vfx.telegraph(self, at, HAIL_RADIUS, HAIL_DELAY)
		get_tree().create_timer(HAIL_DELAY, false).timeout.connect(_burst_hail.bind(at))


func _burst_hail(at: Vector3) -> void:
	var is_fire := map_id == "crypt_of_embers"
	Vfx.shockwave(self, at, HAIL_RADIUS, Color(1.0, 0.45, 0.12, 0.95) if is_fire else Color(0.6, 0.9, 1.0, 0.95), 0.4)
	Sfx.play("impact" if is_fire else "break", player, -14.0)
	if player.can_be_hit() and player.global_position.distance_to(at) < HAIL_RADIUS:
		var level: int = PlayerSession.echo.get("level", int(echo_rules()["min_level"]))
		player.health.take_damage(player.health.maximum * Echoes.value("embers") + level, false, null, is_fire)


## O chefe caiu: baú de prêmio e um orbe ali mesmo, para emendar outra visita.
func _finish_echo(boss_id: String, chest_at: Vector3, orb_at: Vector3) -> void:
	var counter := "echo_%s" % map_id
	var is_first: bool = HeroProgress.counters.get(counter, 0) == 0
	HeroProgress.count("echo")
	HeroProgress.count(counter)
	QuestLog.notify("echo", map_id)
	spawners[boss_id].max_alive = 0
	hud.show_banner("Eco vencido\nAbra o baú da arena")
	var level: int = PlayerSession.echo["level"]
	var prizes := int(Echoes.value("prize")) + (1 if echo_falls == 0 else 0)
	var chest := add_chest("echo_chest", chest_at, 0.0, func() -> Array[Dictionary]: return LootTable.echo_reward(level, is_first, prizes), false, true)
	_add_hoard(chest.position, 0.0)
	_add_orb("echo_orb_arena", orb_at)
