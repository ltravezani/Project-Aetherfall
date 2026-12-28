class_name Pastime
extends Node3D
## Passatempo do reino élfico: algo para fazer com E que não é lutar. Cada um tem a própria cena curta, conta para as
## missões e, na primeira vez, rende Gotas do Orvalho. A lista vem de "pastimes" em maps.json.

signal enjoyed

const FIRST_PRIZE := 2
const GIFT_COST := 500
const DANCE_TIME := 8.0
## Campo de Tiro: alvos, segundos por rodada e tempo até o alvo aceso trocar de lugar.
const RANGE_HITS := 6
const RANGE_TIME := 45.0
const RANGE_SWITCH := 6.5
const RANGE_REACH := 24.0
const RANGE_PRIZE := 2
## Tamanho do que barra o caminho e recebe o E.
const SIZES := {
	"harp": Vector3(1.6, 2.4, 1.0), "dance": Vector3(0.5, 0.4, 0.5), "tea": Vector3(1.5, 0.9, 1.5), "gift": Vector3(1.8, 1.0, 1.8), "well": Vector3(3.0, 1.0, 3.0),
	"bed": Vector3(4.4, 0.4, 3.0), "range": Vector3(0.9, 1.2, 0.9), "stag": Vector3(1.0, 1.2, 1.8), "lantern": Vector3(1.2, 1.1, 1.0),
}
const LABEL_HEIGHT := {"harp": 3.3, "dance": 2.6, "tea": 2.2, "gift": 2.4, "well": 3.6, "bed": 2.2, "range": 2.4, "stag": 3.0, "lantern": 2.4}
## O que cresceu no canteiro depois de cada missão da história do reino.
const BED_STAGES: PackedStringArray = [
	"Terra escura, bem cuidada. Alguém já escreveu o seu nome na plaquinha.",
	"Um broto. Pequeno, torto e muito convencido.",
	"Folhas novas. A Orla jura que elas se viram para você.",
	"Os primeiros botões apareceram na mesma noite em que o acampamento ficou quieto.",
	"Flores brancas, da cor do pelo do Othrael.",
	"Uma das flores brilha. É a sua luz, ou alguma parente dela.",
	"As flores subiram pela cerca, todas viradas para o castelo.",
	"O canteiro transbordou. Há mudas dele dos dois lados do rio.",
]
const VISIONS := [
	["", "A água mostra um arco seco. Alguém encosta a mão nele, e a mão é a sua."],
	["q_main_22_other_shore", "Uma moça corre no escuro com um vaga-lume no peito. Atrás dela, muitas pessoas sem nenhum."],
	["q_main_23_sunless", "Duas irmãs dividem uma maçã em uma escada de cem degraus. A mais velha guarda as sementes."],
	["q_main_24_hollow_stag", "Um cervo enorme deita a cabeça. Uma flor abre onde ela encostou."],
	["q_main_25_borrowed_light", "O portão feito de noite. Do lado de dentro, alguém também está olhando para um poço."],
	["q_main_26_fallen_castle", "Uma coroa de galhos secos, pesada demais. Quem a usa está com sono há cem anos."],
	["q_main_27_dawnless_queen", "A lua acorda, espia você e volta a dormir. Está tudo certo."],
]
const TEAS: PackedStringArray = ["Chá de casca de lua. Tem gosto de quando a gente é criança e chove.", "Chá de pétala amarela. Esquenta primeiro os joelhos.", "Chá de orvalho puro. Não tem gosto de nada, e mesmo assim você quer mais."]
const DAY_QUESTS: PackedStringArray = ["q_main_21_emissary", "q_main_22_other_shore", "q_main_23_sunless", "q_main_24_hollow_stag", "q_main_25_borrowed_light", "q_main_26_fallen_castle", "q_main_27_dawnless_queen"]

var data := {}
var trigger: CryptObject
var is_busy := false
## Campo de Tiro.
var targets: Array[RangeTarget] = []
var hits := 0

var _map: GameMap
var _stem := Node3D.new()
var _range_left := 0.0
var _switch_left := 0.0
var _lit := -1
var _strings: MeshInstance3D


static func create(map: GameMap, pastime: Dictionary) -> Pastime:
	var node := Pastime.new()
	node.data = pastime
	node.name = pastime["id"]
	node._map = map
	node.position = map.ground_point(pastime["pos"])
	return node


func _ready() -> void:
	trigger = CryptObject.create(data["id"] + "_trigger", data["verb"], Vector3.ZERO, SIZES[data["kind"]])
	add_child(trigger)
	trigger.used.connect(use)
	# Quem dança entra na roda: nada pode barrar o caminho.
	if data["kind"] == "dance":
		trigger.collision_layer = 0
	add_child(_stem)
	call("_build_" + data["kind"])
	var label := Label3D.new()
	label.text = data["name"]
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = UiStyle.font_size(42)
	label.outline_size = 14
	label.pixel_size = 0.007
	label.modulate = Color("#c9f5df")
	label.position.y = LABEL_HEIGHT[data["kind"]]
	label.visibility_range_end = 26.0
	add_child(label)
	if data["kind"] == "bed":
		QuestLog.changed.connect(_grow_bed)
	_map.player.combat.player_died.connect(_stop_range)


func use() -> void:
	if is_busy or _map.player.health.is_dead():
		return
	call("_use_" + data["kind"])


## Prende o herói na cena, na animação dada, por "seconds".
func _play_scene(animation: StringName, seconds: float) -> void:
	is_busy = true
	var player := _map.player
	_map.auto_travel.stop()
	player.dismount()
	player.input_enabled = false
	player.pose = animation
	var way := global_position - player.global_position
	if Vector2(way.x, way.z).length() > 0.4:
		player.model.rotation.y = atan2(-way.x, -way.z)
	await get_tree().create_timer(seconds, false).timeout
	if not is_inside_tree():
		return
	player.pose = &""
	player.input_enabled = true
	is_busy = false


## Conta o passatempo e dá o prêmio da primeira vez.
func _enjoy(text: String) -> void:
	_map.hud.show_notice(text, UiStyle.GOOD)
	var is_first: bool = not HeroProgress.counters.has(data["id"])
	HeroProgress.count(data["id"])
	HeroProgress.count("pastime")
	if is_first:
		Inventory.add_drop(LootTable.coins("mat_dew_drop", FIRST_PRIZE))
	Sfx.play_ui("shield", self, -16.0)
	SkillFx.burst(self, _map.player.global_position + Vector3.UP * 1.4, "star", ElfKit.DAWN, 14)
	QuestLog.enjoy(data["id"])
	enjoyed.emit()


# --- Harpa do Vento --------------------------------------------------------------------------


func _build_harp() -> void:
	var wood := MeshKit.begin()
	ElfKit.braid(wood, ElfKit.curve([Vector3(-0.7, 0, 0), Vector3(-0.95, 1.2, 0), Vector3(-0.7, 2.4, 0), Vector3(0.0, 2.8, 0), Vector3(0.7, 2.35, 0), Vector3(1.0, 2.6, 0)], 5), 0.16, 3, 6.0, 0.4)
	ElfKit.braid(wood, ElfKit.curve([Vector3(-0.8, 0.1, 0), Vector3(0.0, 0.5, 0), Vector3(0.6, 1.4, 0), Vector3(0.75, 2.4, 0)], 5), 0.2, 2, 4.0, 0.5)
	MeshKit.lathe(wood, [Vector2(1.1, 0.0), Vector2(1.0, 0.14), Vector2(0.0, 0.16)], 14)
	MeshKit.instance(self, wood, ElfKit.bark())
	var strings := MeshKit.begin()
	for i in 9:
		var t := i / 8.0
		MeshKit.tube(strings, [Vector3(lerpf(-0.62, 0.5, t), lerpf(0.28, 1.35, t * t), 0), Vector3(lerpf(-0.6, 0.66, t), lerpf(2.45, 2.42, t) + sin(t * PI) * 0.3, 0)], [0.012, 0.012], 4)
	_strings = MeshKit.instance(self, strings, ElfKit.glow(ElfKit.DEW, 1.8))
	var leaves := MeshKit.begin()
	for i in 9:
		ElfKit.blade(leaves, Vector3(-0.85 + i * 0.2, 2.5 + sin(i * 0.4) * 0.35, 0.0), Vector3(sin(i * 2.0), 0.4, cos(i * 2.0)).normalized(), Vector3.UP, 0.34, 0.18, ElfKit.LEAF.lightened(0.1 * (i % 3)))
	MeshKit.instance(self, leaves, ElfKit.leaf())


func _use_harp() -> void:
	Sfx.play("harp", self, -2.0, 0.0)
	var tween := create_tween().set_loops(9)
	tween.tween_callback(func() -> void: SkillFx.burst(self, global_position + Vector3(randf_range(-0.6, 0.6), 1.8, 0.2), "star", [ElfKit.DEW, ElfKit.DAWN, ElfKit.MOON].pick_random(), 4))
	tween.tween_interval(0.55)
	await _play_scene(&"Interact", 5.0)
	_enjoy("O vento repetiu a sua melodia, um pouco melhor")


# --- Roda de Dança ---------------------------------------------------------------------------


func _build_dance() -> void:
	var stones := MeshKit.begin()
	var lights := MeshKit.begin()
	for i in 28:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 28.0)
		MeshKit.box(stones, Transform3D(Basis(Vector3.UP, -TAU * i / 28.0), way * 5.2 + Vector3.UP * 0.03), Vector3(0.9, 0.1, 0.36), Color.WHITE.darkened(0.1 * (i % 3)))
		if i % 4 == 0:
			ElfKit.gem(lights, way * 5.2 + Vector3.UP * 0.2, 0.34, 0.09)
	MeshKit.plate(stones, ElfKit.crescent(1.7, 1.25), 0.08, 0.02, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.05, 0)), Color(0.86, 0.92, 0.9))
	MeshKit.instance(self, stones, ElfKit.stone())
	MeshKit.instance(self, lights, ElfKit.glow(ElfKit.DAWN, 1.6))


func _use_dance() -> void:
	Sfx.play("dance", self, -4.0, 0.0)
	_map.player.global_position = Vector3(global_position.x, _map.player.global_position.y, global_position.z)
	_map.player.reset_physics_interpolation()
	var tween := create_tween().set_loops(8)
	tween.tween_callback(func() -> void:
		Vfx.shockwave(self, global_position + Vector3.UP * 0.06, 5.0, Color([ElfKit.DAWN, ElfKit.DEW, ElfKit.ROSE].pick_random(), 0.7), 0.9)
		SkillFx.burst(self, global_position + Vector3.UP * 0.3, "leaf", ElfKit.ROSE, 10, 1.3, Vector3.UP, 60.0, 2.0))
	tween.tween_interval(1.0)
	await _play_scene(&"Dance", DANCE_TIME)
	_enjoy("Dois para lá, um para cá. Ninguém reparou no passo errado, e agora ele é um passo novo")


# --- Chá de Orvalho --------------------------------------------------------------------------


func _build_tea() -> void:
	var wood := MeshKit.begin()
	MeshKit.lathe(wood, [Vector2(0.5, 0.0), Vector2(0.18, 0.12), Vector2(0.14, 0.6), Vector2(0.74, 0.72), Vector2(0.78, 0.8), Vector2(0.0, 0.8)], 14)
	for i in 3:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 3.0 + 0.5) * 1.35
		MeshKit.lathe(wood, [Vector2(0.34, 0.0), Vector2(0.2, 0.2), Vector2(0.32, 0.4), Vector2(0.0, 0.42)], 10, Color.WHITE, way)
	MeshKit.instance(self, wood, ElfKit.bark())
	var set_pieces := MeshKit.begin()
	MeshKit.lathe(set_pieces, [Vector2(0.09, 0.8), Vector2(0.18, 0.88), Vector2(0.17, 1.0), Vector2(0.06, 1.1), Vector2(0.03, 1.18), Vector2(0.0, 1.18)], 12)
	MeshKit.tube(set_pieces, [Vector3(0.16, 0.92, 0), Vector3(0.27, 0.98, 0), Vector3(0.3, 1.08, 0)], [0.03, 0.022, 0.018], 6)
	for i in 3:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 3.0 + 0.5) * 0.5
		MeshKit.lathe(set_pieces, [Vector2(0.04, 0.8), Vector2(0.08, 0.84), Vector2(0.085, 0.9), Vector2(0.07, 0.89), Vector2(0.0, 0.85)], 10, Color.WHITE, way)
	MeshKit.instance(self, set_pieces, ElfKit.silver())
	var tea := MeshKit.begin()
	for i in 3:
		MeshKit.lathe(tea, [Vector2(0.07, 0.875), Vector2(0.0, 0.88)], 10, Color.WHITE, Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 3.0 + 0.5) * 0.5)
	MeshKit.instance(self, tea, ElfKit.glow(ElfKit.DEW, 0.8))


func _use_tea() -> void:
	Sfx.play("potion", self, -8.0)
	SkillFx.burst(self, global_position + Vector3.UP * 1.1, "steam", Color(0.9, 1.0, 0.95, 0.5), 10, 0.7)
	await _play_scene(&"PickUp_Table", 2.6)
	_map.player.health.heal(_map.player.health.maximum)
	Inventory.refill_potions()
	_enjoy(TEAS[HeroProgress.counters.get(data["id"], 0) % TEAS.size()])


# --- Raiz das Promessas ----------------------------------------------------------------------


func _build_gift() -> void:
	var root := MeshKit.begin()
	for i in 4:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 4.0 + 0.4)
		ElfKit.braid(root, ElfKit.curve([way * 2.0 + Vector3.DOWN * 0.3, way * 1.15 + Vector3.UP * 0.35, way * 0.8 + Vector3.UP * 0.8, way * 1.05 + Vector3.UP * 1.15], 4), 0.17, 2, 4.0, 0.35)
	MeshKit.lathe(root, [Vector2(0.95, 0.0), Vector2(0.8, 0.3), Vector2(0.62, 0.62), Vector2(0.86, 0.82), Vector2(0.76, 0.8), Vector2(0.0, 0.6)], 13)
	MeshKit.instance(self, root, ElfKit.bark())
	var coins := MeshKit.begin()
	for i in 16:
		var way := Vector3.FORWARD.rotated(Vector3.UP, i * 2.4) * (0.12 + 0.033 * i)
		MeshKit.lathe(coins, [Vector2(0.075, 0.0), Vector2(0.075, 0.02), Vector2(0.0, 0.024)], 8, Color.WHITE, way + Vector3.UP * (0.66 + 0.005 * i))
	MeshKit.instance(self, coins, ElfKit.gold())
	var ribbons := MeshKit.begin()
	for i in 8:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0) * 0.98
		ElfKit.blade(ribbons, way + Vector3.UP * 0.95, Vector3.DOWN, way.normalized(), 0.6, 0.12, [ElfKit.ROSE, ElfKit.DAWN, ElfKit.DEW][i % 3], 0.0)
	MeshKit.instance(self, ribbons, ElfKit.leaf())


func _use_gift() -> void:
	if Inventory.gold < GIFT_COST:
		_map.hud.show_notice("Faltam moedas para a oferta: ela custa %d de ouro" % GIFT_COST)
		return
	Inventory.gold -= GIFT_COST
	Inventory.changed.emit()
	Sfx.play("pickup", self, -6.0)
	await _play_scene(&"PickUp_Table", 2.2)
	SkillFx.burst(self, global_position + Vector3.UP, "star", ElfKit.DAWN, 24, 1.8)
	Vfx.shockwave(self, global_position, 5.0, Color(ElfKit.DAWN, 0.8), 1.0)
	_enjoy("A raiz guardou a sua promessa. Lá no alto, uma folha acendeu")


# --- Poço da Lua -----------------------------------------------------------------------------


func _build_well() -> void:
	var stone := MeshKit.begin()
	MeshKit.lathe(stone, [Vector2(1.75, 0.0), Vector2(1.7, 0.3), Vector2(1.45, 0.42), Vector2(1.5, 0.85), Vector2(1.62, 0.95), Vector2(1.5, 1.02), Vector2(1.25, 0.95), Vector2(1.2, 0.6)], 18)
	MeshKit.instance(self, stone, ElfKit.stone())
	var trim := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		ElfKit.braid(trim, ElfKit.curve([Vector3(side * 1.55, 0.6, 0), Vector3(side * 1.7, 1.8, 0), Vector3(side * 0.9, 2.8, 0), Vector3(0, 3.0, 0)], 5), 0.09, 2, 6.0, 0.6)
	MeshKit.plate(trim, ElfKit.crescent(0.42, 0.3), 0.08, 0.025, Transform3D(Basis.IDENTITY, Vector3(0, 3.35, 0)))
	MeshKit.instance(self, trim, ElfKit.silver())
	var water := MeshKit.begin()
	MeshKit.lathe(water, [Vector2(1.24, 0.8), Vector2(0.0, 0.82)], 20)
	MeshKit.instance(self, water, ElfKit.glow(Color("#6f9cff"), 1.1))
	var moon := MeshKit.begin()
	MeshKit.lathe(moon, [Vector2(0.4, 0.83), Vector2(0.0, 0.85)], 18)
	MeshKit.instance(self, moon, ElfKit.glow(Color("#f2f6ff"), 2.0))


func _use_well() -> void:
	Sfx.play("crystal", self, -10.0, 0.0)
	SkillFx.burst(self, global_position + Vector3.UP * 1.0, "star", ElfKit.MOON, 16, 0.8)
	await _play_scene(&"Interact", 2.6)
	var vision: String = VISIONS[0][1]
	for entry: Array in VISIONS:
		if entry[0] in QuestLog.completed:
			vision = entry[1]
	_enjoy(vision)


# --- Canteiro --------------------------------------------------------------------------------


func _build_bed() -> void:
	var wood := MeshKit.begin()
	for i in 22:
		var t := TAU * i / 22.0
		MeshKit.lathe(wood, [Vector2(0.13, -0.1), Vector2(0.12, 0.34 + 0.08 * (i % 2)), Vector2(0.0, 0.42 + 0.08 * (i % 2))], 6, Color.WHITE, Vector3(cos(t) * 2.15, 0, sin(t) * 1.45))
	MeshKit.box(wood, Transform3D(Basis.IDENTITY, Vector3(1.9, 0.6, 1.5)), Vector3(0.1, 1.1, 0.1))
	MeshKit.box(wood, Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(1.9, 1.05, 1.56)), Vector3(0.95, 0.42, 0.06))
	MeshKit.instance(self, wood, ElfKit.bark())
	var soil := MeshKit.begin()
	MeshKit.lathe(soil, [Vector2(2.0, 0.1), Vector2(1.4, 0.24), Vector2(0.0, 0.3)], 18)
	var ground := MeshKit.instance(self, soil, Surface.create("rocha", Color("#4a3230"), 1.4))
	ground.scale = Vector3(1, 1, 0.68)
	_grow_bed()


static func bed_stage() -> int:
	var stage := 0
	for id in DAY_QUESTS:
		if id in QuestLog.completed:
			stage += 1
	return stage


## As plantas crescem com a história, e não com o tempo.
func _grow_bed() -> void:
	for old in _stem.get_children():
		old.queue_free()
	var stage := bed_stage()
	if stage == 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var plants := MeshKit.begin()
	var glow := MeshKit.begin()
	for i in 8 + stage * 5:
		var angle := i * 2.4
		var reach := sqrt((i + 0.5) / (8.0 + stage * 5.0)) * 0.92
		var at := Vector3(cos(angle) * reach * 1.9, 0.24, sin(angle) * reach * 1.25)
		var tall := (0.16 + 0.11 * stage) * rng.randf_range(0.7, 1.2)
		MeshKit.tube(plants, [at, at + Vector3(rng.randf_range(-0.08, 0.08), tall, rng.randf_range(-0.08, 0.08))], [0.025, 0.015], 4, ElfKit.LEAF.darkened(0.2))
		for k in 3:
			ElfKit.blade(plants, at + Vector3.UP * tall * 0.4, Vector3(cos(k * 2.1 + i), 0.5, sin(k * 2.1 + i)).normalized(), Vector3.UP, 0.2 + 0.03 * stage, 0.1, ElfKit.LEAF.lightened(0.08 * (i % 3)))
		if stage >= 3 and i % 2 == 0:
			var size := 0.26 + 0.035 * stage
			if stage >= 5 and i % 6 == 0:
				ElfKit.flower(glow, at + Vector3.UP * tall, Vector3.UP, size, Color.WHITE)
			else:
				ElfKit.flower(plants, at + Vector3.UP * tall, Vector3.UP, size, [Color("#fff4ee"), ElfKit.ROSE, ElfKit.DAWN][i % 3])
	MeshKit.instance(_stem, plants, ElfKit.leaf())
	if stage >= 5:
		MeshKit.instance(_stem, glow, ElfKit.glow(ElfKit.DEW, 1.3))


func _use_bed() -> void:
	SkillFx.burst(self, global_position + Vector3.UP * 0.6, "leaf", ElfKit.LEAF, 10)
	await _play_scene(&"Fixing_Kneeling", 3.2)
	_enjoy(BED_STAGES[bed_stage()])


# --- Cervo Manso -----------------------------------------------------------------------------


func _build_stag() -> void:
	var stag := Critter.stand_in("stag")
	stag.name = "Stag"
	_stem.add_child(stag)


func _use_stag() -> void:
	Sfx.play("pickup", self, -12.0)
	var stag: Node3D = _stem.get_node("Stag")
	var tween := create_tween().set_loops(3)
	tween.tween_property(stag, "rotation:x", 0.12, 0.35)
	tween.tween_property(stag, "rotation:x", 0.0, 0.35)
	await _play_scene(&"Interact", 2.4)
	SkillFx.burst(self, global_position + Vector3.UP * 1.8, "star", ElfKit.ROSE, 12)
	_enjoy("Ele comeu a maçã, o cabo da maçã e um pedaço da sua luva")


# --- Cais das Lanternas ----------------------------------------------------------------------


func _build_lantern() -> void:
	var wood := MeshKit.begin()
	MeshKit.box(wood, Transform3D(Basis.IDENTITY, Vector3(0, 0.42, 0)), Vector3(1.2, 0.08, 0.8))
	for corner: Vector2 in [Vector2(-0.5, -0.3), Vector2(0.5, -0.3), Vector2(-0.5, 0.3), Vector2(0.5, 0.3)]:
		MeshKit.box(wood, Transform3D(Basis.IDENTITY, Vector3(corner.x, 0.2, corner.y)), Vector3(0.09, 0.42, 0.09))
	MeshKit.instance(self, wood, ElfKit.bark())
	for i in 3:
		var one := _make_lantern()
		one.position = Vector3(-0.4 + i * 0.4, 0.8, 0.05 * (i % 2))
		add_child(one)


## Lanterna de papel em forma de flor, com a chama dentro.
func _make_lantern() -> Node3D:
	var node := Node3D.new()
	var paper := MeshKit.begin()
	MeshKit.lathe(paper, [Vector2(0.1, -0.3), Vector2(0.17, -0.16), Vector2(0.16, 0.02), Vector2(0.09, 0.1)], 8)
	MeshKit.instance(node, paper, ElfKit.glow(ElfKit.DAWN, 1.7))
	var petals := MeshKit.begin()
	for i in 7:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 7.0)
		ElfKit.blade(petals, Vector3.DOWN * 0.3 + way * 0.06, (way + Vector3.UP * 0.25).normalized(), Vector3.UP, 0.28, 0.16, Color("#ffe9f0"), -0.1)
	MeshKit.instance(node, petals, ElfKit.leaf())
	return node


func _use_lantern() -> void:
	await _play_scene(&"PickUp_Table", 1.8)
	var lantern := _make_lantern()
	_map.add_child(lantern)
	lantern.global_position = global_position + Vector3(0, 0.4, -1.4)
	Steampunk.add_halo(lantern, Vector3.ZERO, ElfKit.DAWN, 2.4)
	var drift := Vector3(randf_range(-5.0, 7.0), 0.0, randf_range(-26.0, -18.0))
	var tween := lantern.create_tween()
	tween.tween_property(lantern, "global_position", lantern.global_position + drift * 0.5 + Vector3.DOWN * 0.25, 9.0).set_trans(Tween.TRANS_SINE)
	tween.tween_property(lantern, "global_position", lantern.global_position + drift + Vector3.UP * 9.0, 14.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(lantern, "scale", Vector3.ONE * 0.05, 1.5)
	tween.tween_callback(lantern.queue_free)
	_enjoy("A lanterna foi com a correnteza. Alguém, lá embaixo, vai vê-la passar")


# --- Campo de Tiro ---------------------------------------------------------------------------


func _build_range() -> void:
	var post := MeshKit.begin()
	MeshKit.lathe(post, [Vector2(0.42, 0.0), Vector2(0.36, 0.12), Vector2(0.14, 0.3), Vector2(0.12, 1.1), Vector2(0.3, 1.2), Vector2(0.0, 1.24)], 10)
	MeshKit.instance(self, post, ElfKit.bark())
	var bow := MeshKit.begin()
	MeshKit.tube(bow, ElfKit.curve([Vector3(-0.1, 1.3, 0), Vector3(0.24, 1.6, 0), Vector3(0.24, 2.0, 0), Vector3(-0.1, 2.3, 0)], 4), _even(0.035, 13), 6)
	MeshKit.tube(bow, [Vector3(-0.1, 1.3, 0), Vector3(-0.1, 2.3, 0)], [0.01, 0.01], 4)
	MeshKit.instance(self, bow, ElfKit.silver())
	for i in 7:
		var target := RangeTarget.new()
		var way := Vector2.from_angle(lerpf(-0.95, 0.95, i / 6.0) + 0.05 * (i % 2))
		target.position = _map.ground_point([global_position.x + way.x * (11.0 + 3.0 * (i % 3)), 0.0, global_position.z + way.y * (11.0 + 3.0 * (i % 3))]) - global_position
		target.rotation.y = -way.angle() - PI / 2.0
		add_child(target)
		target.struck.connect(_on_target_struck.bind(i))
		targets.append(target)


static func _even(radius: float, count: int) -> PackedFloat32Array:
	var radii := PackedFloat32Array()
	radii.resize(count)
	radii.fill(radius)
	return radii


func _use_range() -> void:
	is_busy = true
	hits = 0
	_range_left = RANGE_TIME
	trigger.set_usable(false)
	_map.hud.show_banner("Campo de Tiro\nAcerte %d alvos acesos com golpes ou skills" % RANGE_HITS)
	_light_next()


func _light_next() -> void:
	var next := _lit
	while next == _lit:
		next = randi() % targets.size()
	if _lit >= 0:
		targets[_lit].set_lit(false)
	_lit = next
	targets[_lit].set_lit(true)
	_switch_left = RANGE_SWITCH


func _on_target_struck(index: int) -> void:
	if not is_busy or index != _lit:
		return
	hits += 1
	Vfx.floating_text(self, targets[index].global_position + Vector3.UP * 2.6, "%d de %d" % [hits, RANGE_HITS], UiStyle.GOLD, 1.2)
	if hits >= RANGE_HITS:
		var was_fast := _range_left > RANGE_TIME * 0.4
		_stop_range()
		HeroProgress.count("range_win")
		QuestLog.notify("range", "win")
		if was_fast:
			Inventory.add_drop(LootTable.coins("mat_dew_drop", RANGE_PRIZE))
		_enjoy("Seis de seis. A Calis fingiu que não viu" + (", mas deixou %d gotas na sua mochila" % RANGE_PRIZE if was_fast else ""))
	else:
		_light_next()


func _stop_range() -> void:
	if targets.is_empty() or not is_busy:
		return
	is_busy = false
	if _lit >= 0:
		targets[_lit].set_lit(false)
	_lit = -1
	trigger.set_usable(true)
	_map.hud.hide_boss()


func _physics_process(delta: float) -> void:
	if targets.is_empty() or not is_busy:
		return
	_range_left -= delta
	_switch_left -= delta
	_map.hud.track_event("Alvos: %d de %d" % [hits, RANGE_HITS], _range_left / RANGE_TIME)
	var away := _map.player.global_position - global_position
	if _range_left <= 0.0 or Vector2(away.x, away.z).length() > RANGE_REACH + 8.0:
		_map.hud.show_notice("A rodada acabou com %d acertos. Tente outra vez" % hits)
		_stop_range()
	elif _switch_left <= 0.0:
		_light_next()
