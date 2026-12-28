class_name GameMap
extends Node3D
## Base dos mapas: NPCs, portais e zonas de caça de maps.json, conversa, menus, drops e viagem.

const NPC_SCENE := preload("res://scenes/characters/npc_base.tscn")
const LUMA_SCENE := preload("res://scenes/characters/pet_luma.tscn")
const PORTAL_SCENE := preload("res://scenes/world/props/map_portal.tscn")

## Metros que o minimapa mostra a partir do herói.
## Distância em que um NPC ouve o que o herói diz no chat.
const HEARING := 9.0
const MINIMAP_RADIUS := 48.0
## Distância do centro de um lugar para ele contar como visitado.
const POI_REACH := 8.0
## Perto do ponto de chegada das vilas, os frascos de poção se enchem sozinhos.
const REFILL_REACH := 26.0
## Contador que marca as páginas da história já vistas.
const STORY_SEEN := "story_%s"

var map_id := ""
## Trilha do mapa: assets/audio/music_<tema>.wav.
var music := ""
## Onde o jogador começa e renasce.
var spawn_point := Vector3.ZERO
var map := {}
## Fica nulo nos mapas de piso plano, em y = 0.
var terrain: Terrain3D
var npcs: Dictionary[String, Npc] = {}
var spawners: Dictionary[String, MonsterSpawner] = {}
## Aparece como recompensa da missão "O Despertar do Bastião".
var luma: PetLuma

var auto_travel := AutoTravel.new()
var recall := TownRecall.new()
## Portais do mapa, pelo destino.
var portals: Dictionary[String, MapPortal] = {}

var _talking_to: Npc
var _travel_goal := {}
## Botão direito: último ponto pedido e tempo até poder pedir outro com o botão apertado.
var _walk_point := Vector3.INF
var _until_walk := 0.0
## Páginas da história que esperam a conversa terminar.
var _story := {}
var _until_poi_check := 1.0
## Lugares por onde o herói já passou nesta visita ao mapa.
var _visited: Array[String] = []
var _map_panel := MapPanel.new()
var skill_panel := SkillPanel.new()
var hero_panel := HeroPanel.new()
var mount_panel := MountPanel.new()
## Só existe nos mapas em que alguém troca Fragmentos de Hora ou Gotas do Orvalho.
var hour_panel: HourShopPanel
## Quem o herói acompanha neste mapa, e o que há para fazer sem lutar.
var escorts: Array[Escort] = []
var pastimes: Array[Pastime] = []
## Combates com dificuldade: ver Skirmish.
var skirmishes: Array[Skirmish] = []
var skirmish_panel: SkirmishPanel
var story_panel := StoryPanel.new()
var life := VillageLife.new()
## Ruínas, máquinas, miudezas e baús que enchem os vazios.
var detail := MapDetail.new()
var weather := Weather.new()
var lamps := LampKeeper.new()
## Baús de tesouro do mapa, abertos ou não.
var chests: Array[CryptObject] = []
var events: Array[MapEvent] = []
## Onde fica o baú do jogador, em x, z; infinito nos mapas sem baú.
var stash_spot := Vector2.INF

@onready var player: Player = $Player
@onready var dialogue_panel: DialoguePanel = $DialoguePanel
@onready var hud: Hud = $HUD
@onready var inventory_panel: InventoryPanel = $InventoryPanel
@onready var forge_panel: ForgePanel = $ForgePanel
@onready var journal: QuestJournal = $QuestJournal
@onready var pause_menu: PauseMenu = $PauseMenu


func _ready() -> void:
	add_to_group("maps")
	map = GameDatabase.get_map_by_id(map_id)
	if map.is_empty():
		push_error("Mapa '%s' não encontrado. Rode scripts/iniciar_projeto.sh." % map_id)
		return
	terrain = get_node_or_null("Terrain3D")
	Vfx.terrain = terrain
	if terrain != null:
		add_child(TerrainFloor.create(terrain))
	MapLook.add_vignette(self)
	MapLook.add_hero_light(player)
	_build_world()
	SkillFx.warm(self)
	_update_npcs()
	for poi: Dictionary in map["pois"]:
		_add_poi_label(poi)
	for portal: Dictionary in map["portals"]:
		_add_portal(portal)
	for zone: Dictionary in map["spawn_zones"]:
		if not zone.has("needs_quest") or zone["needs_quest"] in QuestLog.completed:
			_open_zone(zone)
	if stash_spot != Vector2.INF:
		_add_stash()
	for data: Dictionary in map.get("pastimes", []):
		pastimes.append(Pastime.create(self, data))
		add_child(pastimes[-1])
	for event: Dictionary in map.get("events", []):
		events.append(MapEvent.create(self, event))
		add_child(events[-1])
	if map.has("skirmishes"):
		skirmish_panel = SkirmishPanel.new()
		add_child(skirmish_panel)
		skirmish_panel.setup(player.combat)
		for site: Dictionary in map["skirmishes"]:
			skirmishes.append(Skirmish.light(self, site, skirmish_panel))
			add_child(skirmishes[-1])
	detail.setup(self)
	add_child(detail)
	Steampunk.add_halos(self)
	weather.setup(self)
	add_child(weather)
	life.setup(self)
	add_child(life)
	hud.setup(player, map_id)
	_add_title_label()
	inventory_panel.setup(player.combat)
	journal.setup(map_id)
	add_child(hero_panel)
	hero_panel.setup(player.combat)
	hero_panel.closed.connect(_on_service_closed)
	add_child(mount_panel)
	mount_panel.setup(player.combat)
	mount_panel.closed.connect(_on_service_closed)
	if map["npcs"].any(func(npc: Dictionary) -> bool: return npc["role"] in HourShopPanel.SHOPS):
		hour_panel = HourShopPanel.new()
		hour_panel.shop = "dew_shop" if map["npcs"].any(func(npc: Dictionary) -> bool: return npc["role"] == "dew_shop") else "hour_shop"
		add_child(hour_panel)
		hour_panel.closed.connect(_on_service_closed)
	add_child(story_panel)
	add_child(skill_panel)
	skill_panel.setup(player.combat)
	hud.action_bar.menu_requested.connect(_open_menu)
	hud.chat.said.connect(_on_chat_said)
	hud.tracker.quest_chosen.connect(quest_shortcut)
	dialogue_panel.line_said.connect(hud.chat.add_dialogue)
	hud.minimap.setup(self, MINIMAP_RADIUS)
	add_child(_map_panel)
	_map_panel.setup(self)
	_map_panel.place_chosen.connect(travel_to_point)
	QuestLog.quest_completed.connect(_on_quest_completed)
	HeroProgress.experience_paid.connect(player.combat.gain_experience)
	Inventory.equipment_changed.connect(_update_pet)
	player.interaction_target_changed.connect(_on_interaction_target_changed)
	dialogue_panel.closed.connect(_on_dialogue_closed)
	dialogue_panel.service_requested.connect(_on_service_requested)
	dialogue_panel.free_potions = is_town()
	forge_panel.closed.connect(_on_service_closed)
	inventory_panel.closed.connect(_on_service_closed)
	player.can_ride = is_town()
	player.ride_denied.connect(hud.show_notice)
	add_child(recall)
	recall.setup(self)
	_place_player()
	_update_pet()
	for data: Dictionary in map.get("escorts", []):
		escorts.append(Escort.create(self, data))
		add_child(escorts[-1])
	QuestLog.changed.connect(_update_npcs)
	player.combat.leveled_up.connect(_on_leveled_up)
	auto_travel.setup(self)
	auto_travel.arrived.connect(_on_auto_travel_arrived)
	auto_travel.canceled.connect(_on_auto_travel_canceled)
	player.combat.chase_requested.connect(_on_chase_requested)
	add_child(auto_travel)
	add_child(BellNotice.create(self))
	add_child(lamps)
	lamps.setup(self, player, terrain)
	_resume_guided_quest.call_deferred()
	_recall_story.call_deferred()
	GameAudio.play_music(music)
	SaveGame.save.call_deferred()


## Cada mapa monta aqui o próprio cenário, antes dos NPCs e das zonas de caça.
func _build_world() -> void:
	pass


## Quem chega por um portal aparece diante do portal que leva de volta.
func _place_player() -> void:
	var start := ground_point([spawn_point.x, 0.0, spawn_point.z])
	player.combat.set_respawn_point(start + Vector3.UP * 0.1)
	for portal: Dictionary in map["portals"]:
		if portal["to_map"] == PlayerSession.came_from:
			var exit := Vector3(portal["pos"][0], 0.0, portal["pos"][2])
			var inward := (start - exit) * Vector3(1, 0, 1)
			exit += inward.normalized() * 4.5
			start = ground_point([exit.x, 0.0, exit.z])
	player.global_position = start + Vector3.UP * 0.3
	player.reset_physics_interpolation()
	player.camera_rig.snap()


## Chão por onde a caminhada automática aceita passar.
func is_path(_point: Vector2) -> bool:
	return true


## Falso enquanto a caminhada automática deve esperar para dar o próximo passo, como diante de um piso que some.
func may_step(_here: Vector2, _ahead: Vector2) -> bool:
	return true


## Verdadeiro se há chão em x, z. Mapas com beiradas respondem por conta própria.
func has_floor(point: Vector2) -> bool:
	return terrain == null or not is_nan(terrain.data.get_height(Vector3(point.x, 0.0, point.y)))


## Rio ou lago que aparece no mapa mesmo sem dar para andar nele.
func is_water(_point: Vector2) -> bool:
	return false


## Mapas sem terreno dizem aqui onde não se pode pôr nada, como corredores.
func is_passage(_point: Vector2) -> bool:
	return false


## De onde MapDetail começa a enchente: um ponto que nunca muda, para as peças ficarem sempre no mesmo lugar.
func detail_origin() -> Vector3:
	return spawn_point


## Mapas com dois climas dizem aqui que peça de MapDetail combina com cada lado.
func accepts_detail(_kind: String, _point: Vector2) -> bool:
	return true


## Quanto é dia onde o herói está, de 0 a 1. Só Ysmerel tem dia e noite ao mesmo tempo.
func daylight() -> float:
	return 0.0


## Cor das miudezas do chão ("leaf", "tuft", "pebble") em um ponto; branco deixa a do tema.
func detail_tint(_kind: String, _point: Vector2) -> Color:
	return Color.WHITE


## Vai até um ponto escolhido no mapa.
func travel_to_point(point: Vector2) -> void:
	_travel_goal = {"kind": "point"}
	PlayerSession.guided_quest = ""
	auto_travel.go_to(point, 1.0, null, true)


## Botão direito: anda até onde o mouse aponta; sobre um NPC ou portal, chega e interage.
func walk_to_mouse() -> void:
	var point := player.combat.aim_point()
	if point.distance_to(_walk_point) < 0.6 and auto_travel.active:
		return
	_walk_point = point
	for target: Node3D in npcs.values() + portals.values():
		if target.global_position.distance_to(point) < 1.6:
			_travel_goal = {"kind": "interact", "target": target}
			PlayerSession.guided_quest = ""
			auto_travel.go_to(Vector2(target.global_position.x, target.global_position.z), 2.2, null, true)
			return
	travel_to_point(Vector2(point.x, point.z))


## Avisa as missões quando o herói chega a um lugar do mapa.
func _check_pois() -> void:
	var here := Vector2(player.global_position.x, player.global_position.z)
	if is_town() and here.distance_to(Vector2(spawn_point.x, spawn_point.z)) < REFILL_REACH and Inventory.refill_potions():
		hud.show_notice("Frascos do cinto cheios", UiStyle.GOOD)
	for poi: Dictionary in map["pois"]:
		if here.distance_to(Vector2(poi["pos"][0], poi["pos"][2])) < POI_REACH:
			QuestLog.notify("visit_poi", poi["id"])
			if not _visited.has(poi["id"]):
				_visited.append(poi["id"])
				HeroProgress.visit(poi["id"], map_id)
				for event in events:
					if event.data["poi"] == poi["id"] and event.state == MapEvent.State.READY:
						hud.show_notice("Evento: %s. Aperte E no mecanismo para começar" % event.data["name"], UiStyle.GOLD)
				for site in skirmishes:
					if site.data["poi"] == poi["id"] and site.state == MapEvent.State.READY:
						hud.show_notice("Combate: %s. Aperte E no farol e escolha a dificuldade" % site.data["name"], UiStyle.GOLD)
				_on_poi_visited(poi["id"])


## A Cripta não tem vila: lá, quem enche os frascos é o Erudito Vey.
func is_town() -> bool:
	return true


## O mapa pode reagir à primeira chegada a um lugar.
func _on_poi_visited(_poi_id: String) -> void:
	pass


func _process(delta: float) -> void:
	_until_poi_check -= delta
	if _until_poi_check <= 0.0:
		_until_poi_check = 0.4
		_check_pois()
	_until_walk -= delta
	if _until_walk <= 0.0 and _walk_point != Vector3.INF:
		if not Input.is_action_pressed("walk_to"):
			_walk_point = Vector3.INF
		elif player.input_enabled and not player.health.is_dead() and _travel_goal.get("kind") == "point" and not player.is_moving_by_hand():
			_until_walk = 0.15
			walk_to_mouse()


## Alt+número: vai até o próximo objetivo da missão da lista.
func travel_to_quest(quest: Dictionary) -> bool:
	var goal := hud.tracker.goal_of(quest) if not quest.is_empty() else {}
	if goal.is_empty():
		hud.show_notice("Nenhuma missão com este número. Procure o ! amarelo no mapa (M) para um contrato de caça" if quest.is_empty() else "Ainda não há caminho para esta missão")
		return false
	_travel_goal = goal
	PlayerSession.guided_quest = quest["id"] if goal["kind"] == "portal" else ""
	var target: Vector2 = goal["position"]
	var stop_distance := 2.2
	var follow: Node3D = null
	match goal["kind"]:
		"monster":
			follow = _nearest_monster(goal["id"])
			stop_distance = 5.0
			if follow != null:
				target = Vector2(follow.global_position.x, follow.global_position.z)
		"poi":
			stop_distance = 4.0
		"escort":
			stop_distance = 2.5
	if Vector2(player.global_position.x, player.global_position.z).distance_to(target) > stop_distance:
		hud.show_notice("Indo até: %s" % goal["name"])
	auto_travel.go_to(target, stop_distance, follow)
	return true


## Alt+número com uma conversa ou um menu aberto: ele já se fechou, e o herói parte.
func quest_shortcut(index: int) -> void:
	if player.input_enabled and not player.health.is_dead():
		travel_to_quest(hud.tracker.listed_quest(index))


## Alt+1 a Alt+9: índice da missão, ou -1 se a tecla for outra.
static func quest_key(event: InputEvent) -> int:
	if event is InputEventKey and event.pressed and event.alt_pressed and not event.echo:
		var index: int = event.physical_keycode - KEY_1
		return index if index >= 0 and index < 9 else -1
	return -1


func _nearest_monster(monster_id: String) -> Monster:
	var nearest: Monster = null
	var nearest_distance := INF
	for spawner: MonsterSpawner in spawners.values():
		if spawner.monster_id != monster_id:
			continue
		for monster in spawner.alive():
			var distance := player.global_position.distance_to(monster.global_position)
			if distance < nearest_distance:
				nearest = monster
				nearest_distance = distance
	return nearest


## A skill mirou em um monstro longe demais: o herói anda até ele e então a usa.
func _on_chase_requested(index: int, monster: Monster, reach: float) -> void:
	_travel_goal = {"kind": "skill", "index": index, "monster": monster, "reach": reach}
	PlayerSession.guided_quest = ""
	auto_travel.go_to(Vector2(monster.global_position.x, monster.global_position.z), reach - 0.3, monster)


func _on_auto_travel_arrived() -> void:
	if _travel_goal["kind"] == "skill":
		# O caminho pode acabar longe, com o alvo do outro lado de um vão; insistir deixaria o herói preso.
		var target: Variant = _travel_goal["monster"]
		if is_instance_valid(target) and player.combat.flat_distance(player.global_position, target.global_position) > _travel_goal["reach"] + 2.5:
			hud.show_notice("Sem caminho até o alvo")
		else:
			player.combat.use_skill(_travel_goal["index"])
		return
	if _travel_goal["kind"] == "interact" and auto_travel.has_reached():
		# O que foi clicado, e não o que estiver mais perto no fim do caminho.
		player.dismount()
		_travel_goal["target"].interact(player)
		return
	if _travel_goal["kind"] == "npc" and npcs.has(_travel_goal["id"]) and auto_travel.has_reached():
		player.dismount()
		npcs[_travel_goal["id"]].interact(player)
		return
	if _travel_goal["kind"] == "pastime" and auto_travel.has_reached():
		player.dismount()
		for pastime in pastimes:
			if pastime.data["id"] == _travel_goal["id"]:
				pastime.use()
		return
	if not _travel_goal["kind"] in ["point", "portal", "interact"] and not auto_travel.has_reached():
		hud.show_notice("Daqui em diante o caminho até %s está fechado" % _travel_goal["name"])
		return
	if _travel_goal["kind"] == "portal":
		var portal: MapPortal = portals[_travel_goal["id"]]
		if portal.global_position.distance_to(player.global_position) < 5.0:
			_on_portal_entered(portal)


func _on_auto_travel_canceled() -> void:
	PlayerSession.guided_quest = ""
	if not _travel_goal["kind"] in ["point", "interact", "skill"]:
		hud.show_notice("Movimento automático cancelado")


## Quem trocou de mapa pelo movimento automático continua até o objetivo.
func _resume_guided_quest() -> void:
	var quest := hud.tracker.find_listed(PlayerSession.guided_quest) if PlayerSession.guided_quest != "" else {}
	PlayerSession.guided_quest = ""
	if quest.is_empty():
		return
	await get_tree().create_timer(0.6).timeout
	if is_inside_tree() and player.input_enabled:
		travel_to_quest(quest)


## Ponto do mapa apoiado no chão.
func ground_point(coords: Array) -> Vector3:
	var point := Vector3(coords[0], 0.0, coords[2])
	if terrain != null:
		point.y = terrain.data.get_height(point)
	return point


## Alguns NPCs só aparecem depois de uma missão ("needs_quest") ou vão embora com ela ("until_quest").
func _update_npcs() -> void:
	for data: Dictionary in map["npcs"]:
		var id: String = data["id"]
		var is_due: bool = (not data.has("needs_quest") or data["needs_quest"] in QuestLog.completed) and not data.get("until_quest", "") in QuestLog.completed
		is_due = is_due and not escorts.any(func(escort: Escort) -> bool: return escort.replaces(id))
		if is_due and not npcs.has(id):
			_spawn_npc(data)
		elif not is_due and npcs.has(id) and npcs[id] != _talking_to:
			npcs[id].queue_free()
			npcs.erase(id)


## O nível novo pode liberar a próxima missão da história.
func _on_leveled_up(_level: int) -> void:
	QuestLog.changed.emit()


func _spawn_npc(data: Dictionary) -> void:
	var npc: Npc = NPC_SCENE.instantiate()
	npc.setup(data)
	npc.name = data["id"]
	npc.position = ground_point(data["pos"])
	# Começam olhando para a praça, de onde o jogador chega.
	var to_spawn := spawn_point - npc.position
	npc.rotation.y = atan2(to_spawn.x, to_spawn.z)
	npc.talk_requested.connect(_on_talk_requested)
	add_child(npc)
	npcs[npc.npc_id] = npc


## Zona de caça já liberada. As do Capítulo 2 só usam chão a que o herói chega.
func _open_zone(zone: Dictionary) -> void:
	var spawner := _add_spawner(zone)
	if zone.has("needs_quest") and terrain != null:
		var rule := spawner.accepts
		spawner.accepts = func(point: Vector3) -> bool: return detail.is_open(Vector2(point.x, point.z)) and (not rule.is_valid() or rule.call(point))


func _add_spawner(zone: Dictionary) -> MonsterSpawner:
	var spawner := MonsterSpawner.new()
	spawner.setup(zone, terrain)
	spawner.position = ground_point(zone["pos"])
	spawner.monster_died.connect(_on_monster_died)
	spawner.monster_spawned.connect(_on_monster_spawned)
	add_child(spawner)
	# Uma espécie pode ter várias zonas: a primeira fica com o nome dela.
	spawners[spawner.monster_id if not spawners.has(spawner.monster_id) else "%s_%d" % [spawner.monster_id, spawners.size()]] = spawner
	return spawner


func _on_monster_spawned(_monster: Monster) -> void:
	pass


func _on_monster_died(monster: Monster) -> void:
	player.combat.gain_experience(int(monster.data["xp"]))
	QuestLog.notify("kill", monster.monster_id)
	HeroProgress.record_kill(monster.data)
	if Inventory.count_kill_for_potion():
		hud.show_notice("Um frasco de poção se encheu", UiStyle.GOOD)
	if Echoes.value("heal_on_kill") > 0.0:
		player.health.heal(player.health.maximum * Echoes.value("heal_on_kill"))
	LootDrop.scatter(self, terrain, monster.global_position, LootTable.roll(monster.data))


func _add_portal(data: Dictionary) -> void:
	var portal: MapPortal = PORTAL_SCENE.instantiate()
	portal.setup(data)
	portal.position = ground_point(data["pos"])
	portals[portal.to_map] = portal
	add_child(portal)
	portal.entered.connect(_on_portal_entered)
	portal.look_at(Vector3(spawn_point.x, portal.position.y, spawn_point.z), Vector3.UP, true)


## O título escolhido aparece sobre o herói.
func _add_title_label() -> void:
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = UiStyle.font_size(34)
	label.outline_size = 14
	label.pixel_size = 0.0065
	label.modulate = Color("#d8b8ff")
	label.position.y = 2.15
	player.add_child(label)
	var refresh := func() -> void: label.text = HeroProgress.title_name()
	HeroProgress.changed.connect(refresh)
	label.tree_exiting.connect(func() -> void: HeroProgress.changed.disconnect(refresh))
	refresh.call()


func _add_poi_label(poi: Dictionary) -> void:
	var label := Label3D.new()
	label.text = poi["name"]
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = UiStyle.font_size(80)
	label.outline_size = 22
	label.pixel_size = 0.01
	label.visibility_range_begin = 22.0
	label.modulate = Color("#E8D2A6")
	label.visibility_range_end = 90.0
	label.position = ground_point(poi["pos"]) + Vector3.UP * (14.5 if poi["kind"] == "landmark" else 6.0)
	add_child(label)


func _on_interaction_target_changed(target: Node3D) -> void:
	hud.prompt.visible = target != null
	if target != null:
		hud.prompt.text = "E: " + target.prompt_text()


func _on_portal_entered(portal: MapPortal) -> void:
	if portal.is_open():
		player.input_enabled = false
		PlayerSession.travel(map_id, portal.to_map)
	else:
		hud.show_notice(portal.data.get("locked", "Este caminho ainda está fechado"))


func _unhandled_input(event: InputEvent) -> void:
	if not player.input_enabled or player.health.is_dead():
		return
	if quest_key(event) >= 0:
		get_viewport().set_input_as_handled()
		quest_shortcut(quest_key(event))
	elif event.is_action_pressed("inventory"):
		get_viewport().set_input_as_handled()
		_open_menu("inventory")
	elif event.is_action_pressed("character"):
		get_viewport().set_input_as_handled()
		_open_menu("character")
	elif event.is_action_pressed("skills"):
		get_viewport().set_input_as_handled()
		_open_menu("skills")
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_open_menu("menu")
	elif event.is_action_pressed("walk_to"):
		get_viewport().set_input_as_handled()
		_until_walk = 0.15
		walk_to_mouse()
	elif event.is_action_pressed("map"):
		get_viewport().set_input_as_handled()
		_open_menu("map")
	elif event.is_action_pressed("journal"):
		get_viewport().set_input_as_handled()
		_open_menu("journal")
	elif event.is_action_pressed("recall"):
		get_viewport().set_input_as_handled()
		_open_menu("recall")


## Atende às teclas e aos botões redondos da barra.
func _open_menu(menu: String) -> void:
	if not player.input_enabled or player.health.is_dead() or get_tree().paused:
		return
	match menu:
		"inventory":
			inventory_panel.open()
		"character":
			hero_panel.open()
		"skills":
			skill_panel.open()
		"journal":
			journal.open(hud.tracker.activities())
		"map":
			_map_panel.open()
		"quest":
			travel_to_quest(hud.tracker.listed_quest(0))
		"recall":
			recall.toggle()
		"mount":
			player.toggle_ride()
		"menu":
			pause_menu.open()


## Baú do jogador: o conteúdo é o mesmo em todos os mapas.
func _add_stash() -> void:
	var at := ground_point([stash_spot.x, 0.0, stash_spot.y])
	var chest := CryptObject.create("Stash", "abrir o seu baú", at, Vector3(1.6, 1.1, 1.2))
	var to_spawn := spawn_point - at
	chest.rotation.y = atan2(to_spawn.x, to_spawn.z)
	add_child(chest)
	var model: Node3D = load("res://assets/environment/props/chest_wood.gltf").instantiate()
	model.scale = Vector3.ONE * 1.35
	chest.add_child(model)
	var label := Label3D.new()
	label.text = "Seu baú"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = UiStyle.font_size(48)
	label.outline_size = 14
	label.pixel_size = 0.007
	label.modulate = Color("#E8D2A6")
	label.position.y = 2.0
	label.visibility_range_end = 22.0
	chest.add_child(label)
	chest.used.connect(func() -> void:
		Sfx.play_ui("anvil", self, -18.0)
		inventory_panel.open(false, true))


## Baú de tesouro: abre uma vez por partida e solta o que "contents" devolver.
## Com "is_kept" falso é um baú de prêmio: ganha a aura, não entra na conta dos tesouros e some depois de aberto.
func add_chest(id: String, at: Vector3, yaw: float, contents: Callable, is_kept := true, is_rich := false) -> CryptObject:
	var chest := CryptObject.create(id, "abrir o baú", at, Vector3(1.5, 1.2, 1.5))
	if is_kept:
		chests.append(chest)
	chest.rotation.y = yaw
	add_child(chest)
	var model: Node3D = DungeonMap.create_salvage("chest_gold") if is_rich else load("res://assets/environment/dungeon/chest.fbx").instantiate()
	model.scale = Vector3.ONE * (0.9 if is_rich else 1.4)
	chest.add_child(model)
	var lid: Node3D = model.find_child("chest_gold_lid" if is_rich else "Chest_Top", true, false)
	if is_kept and id in PlayerSession.opened:
		_open_lid(lid, 0.01)
		chest.set_usable(false)
		return chest
	if not is_kept:
		ChestAura.add_to(chest)
	chest.used.connect(func() -> void:
		if is_kept:
			if id in PlayerSession.opened:
				return
			PlayerSession.opened.append(id)
			HeroProgress.refresh_titles()
		else:
			chest.create_tween().tween_callback(chest.queue_free).set_delay(12.0)
		chest.set_usable(false)
		_open_lid(lid, 0.5)
		Sfx.play("crystal", chest)
		var drops: Array[Dictionary] = contents.call()
		LootDrop.scatter(self, terrain, at + Vector3(sin(yaw), 0, cos(yaw)) * 2.4, drops))
	return chest


func _open_lid(lid: Node3D, seconds: float) -> void:
	var open := lid.transform.rotated_local(Vector3.RIGHT, -1.2)
	lid.create_tween().tween_property(lid, "transform", open, seconds)


func _on_quest_completed(quest: Dictionary) -> void:
	HeroProgress.refresh_titles()
	player.combat.gain_experience(int(quest["rewards"]["xp"]))
	_story = quest.get("story", {})
	if not _story.is_empty():
		HeroProgress.counters[STORY_SEEN % quest["id"]] = 1
	for zone: Dictionary in map["spawn_zones"]:
		if zone.get("needs_quest", "") == quest["id"]:
			_open_zone(zone)


## Quem concluiu a missão antes de existirem as páginas da história as vê ao entrar no jogo.
func _recall_story() -> void:
	if not SaveGame.active:
		return
	for quest: Dictionary in GameDatabase.quests:
		if quest.has("story") and quest["id"] in QuestLog.completed and not HeroProgress.counters.has(STORY_SEEN % quest["id"]):
			HeroProgress.counters[STORY_SEEN % quest["id"]] = 1
			_story = quest["story"]
	if _story.is_empty():
		return
	await get_tree().create_timer(1.2).timeout
	if is_inside_tree() and player.input_enabled:
		_tell_story()


func _tell_story() -> void:
	if not _story.is_empty() and not get_tree().paused:
		story_panel.tell(_story)
		_story = {}


func _update_pet() -> void:
	if luma == null and Inventory.equipped.has("pet"):
		luma = LUMA_SCENE.instantiate()
		luma.setup(player, terrain)
		add_child(luma)


func _on_service_requested(service: String) -> void:
	if service == "heal":
		player.health.heal(player.health.maximum)
		Inventory.refill_potions()
		Sfx.play_ui("shield", self)
		return
	if service == "bless":
		player.combat.bless()
		return
	dialogue_panel.hide()
	match service:
		"forge":
			forge_panel.open()
		"sell":
			inventory_panel.open(true)
		"mounts":
			mount_panel.title = "Prado do Thandor" if map_id == "ysmerel_realm" else "Estábulo do Toren"
			mount_panel.open()
		"hours", "dew":
			hour_panel.open()
		"stash":
			inventory_panel.open(false, true)
		"bestiary":
			hero_panel.page = "masteries"
			hero_panel.open()


## O que o jogador escreve no chat: comandos com "/" ou uma fala do herói, que quem está perto responde.
func _on_chat_said(text: String) -> void:
	if text.begins_with("/"):
		_run_command(text.substr(1).to_lower().split(" ", false))
		return
	hud.chat.add_dialogue(PlayerSession.display_name(), text, true)
	Vfx.floating_text(player, player.global_position + Vector3.UP * 2.5, text, UiStyle.TEXT, 0.8)
	var listener: Node3D = null
	for npc: Node3D in npcs.values() + life.villagers:
		if npc.global_position.distance_to(player.global_position) < HEARING and (listener == null or npc.global_position.distance_to(player.global_position) < listener.global_position.distance_to(player.global_position)):
			listener = npc
	if listener != null:
		await get_tree().create_timer(0.9).timeout
		if is_inside_tree():
			if listener is Villager:
				listener.interact(player)
				return
			listener.face_towards(player.global_position)
			hud.chat.add_dialogue(listener.display_name, _greeting_of(listener.npc_id))


func _greeting_of(npc_id: String) -> String:
	var dialogue := GameDatabase.get_dialogue(npc_id)
	var later := DialoguePanel.later_greeting(dialogue)
	return later if later != "" else dialogue["greeting"]


func _run_command(words: PackedStringArray) -> void:
	match words[0] if not words.is_empty() else "":
		"onde":
			hud.show_notice("%s, posição %d, %d" % [map["name"], roundi(player.global_position.x), roundi(player.global_position.z)], UiStyle.TEXT)
		"salvar":
			hud.show_notice("Jogo salvo." if SaveGame.save() else "Esta partida não é salva.", UiStyle.GOOD if SaveGame.active else UiStyle.BAD)
		"missao", "missão":
			travel_to_quest(hud.tracker.listed_quest(maxi(int(words[1]) if words.size() > 1 else 1, 1) - 1))
		_:
			hud.show_notice("Comandos: /onde, /missao 1, /salvar. As teclas do jogo estão em Esc, Controles.", UiStyle.TEXT)


## A mochila também abre sem conversa; só encerra a conversa se houver uma.
func _on_service_closed() -> void:
	if _talking_to != null:
		_on_dialogue_closed()


func _on_talk_requested(npc: Npc) -> void:
	QuestLog.notify("talk", npc.npc_id)
	dialogue_panel.fit(hud.dialogue_margins())
	if not dialogue_panel.open(npc.npc_id):
		npc.end_talk()
		return
	_talking_to = npc
	player.input_enabled = false
	hud.prompt.hide()
	hud.set_combat_visible(false)


func _on_dialogue_closed() -> void:
	player.input_enabled = true
	hud.set_combat_visible(true)
	_talking_to.end_talk()
	_talking_to = null
	_update_npcs()
	_on_interaction_target_changed(player.interaction_target)
	_tell_story()
