class_name QuestTracker
extends PanelContainer
## Missões abaixo do minimapa: objetivos, contagem e em que direção ir. O botão do título recolhe a lista.

## O jogador clicou no nome de uma missão da lista.
signal quest_chosen(index: int)

const DIRECTIONS: PackedStringArray = ["leste", "nordeste", "norte", "noroeste", "oeste", "sudoeste", "sul", "sudeste"]
const DISTANCE_INTERVAL := 0.25
## Id do contrato de caça na lista: ele também atende a Alt+número.
const CONTRACT := "contract"
const ACTIVITY_INTERVAL := 1.0
## Chefes que aceitam revanche: [missão que os libera, monstro], do último ao primeiro.
const REMATCHES := [
	["q_main_27_dawnless_queen", "boss_naevra"],
	["q_main_20_last_hour", "boss_meridian"],
	["q_main_10_promised_spring", "boss_alaric_thaw_prince"], ["q_main_05_lost_tower", "boss_hiberna_winter_regent"],
	["q_main_03_ember_seal", "boss_ignis_cinder_king"],
]

## Linhas das missões, sem o título.
var list := VBoxContainer.new()

var _player: Player
var _scroll := ScrollContainer.new()
var _max_height := 400.0
var _title: Label
var _toggle: Button
var _map := {}
## [rótulo, texto sem a direção, destino]. O destino pode ser uma função, para quem anda, como na escolta.
var _guided: Array[Array] = []
## Missões na ordem em que aparecem: Alt+1 é a primeira.
var _listed: Array[Dictionary] = []
var _until_update := 0.0
var _shown_contract := ""
## O que fazer fora das missões, como apareceu na lista.
var _shown_activities := ""
var _until_activities := 0.0


func _init() -> void:
	theme = UiStyle.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := UiStyle.box(Color(0.05, 0.03, 0.11, 0.6), Color(SteamFrame.BRASS, 0.75), 4, 8.0)
	back.set_border_width_all(1)
	add_theme_stylebox_override("panel", back)
	var column := UiStyle.column(self, 3)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var header := UiStyle.row(column, 6)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = UiStyle.label(header, "Missões", UiStyle.GOLD, 15)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_toggle = UiStyle.button(header, "–", func() -> void: GraphicsQuality.set_option("quests_open", not GraphicsQuality.options["quests_open"]))
	_toggle.focus_mode = Control.FOCUS_NONE
	_toggle.custom_minimum_size = Vector2(28, 24)
	_toggle.tooltip_text = "Recolher ou abrir as missões"
	for state: String in ["normal", "hover", "pressed"]:
		var plate: StyleBoxFlat = UiStyle.theme().get_stylebox(state, "Button").duplicate()
		plate.set_content_margin_all(0.0)
		_toggle.add_theme_stylebox_override(state, plate)
	list.add_theme_constant_override("separation", 1)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.minimum_size_changed.connect(_fit)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.add_child(list)
	column.add_child(_scroll)


func _ready() -> void:
	GraphicsQuality.options_changed.connect(_on_options_changed)
	_on_options_changed()


func _on_options_changed() -> void:
	_scroll.visible = GraphicsQuality.options["quests_open"]
	_toggle.text = "–" if _scroll.visible else "+"
	_fit()


## Altura que a lista pode ocupar; o que passar disso rola.
func limit_height(value: float) -> void:
	if absf(value - _max_height) > 1.0:
		_max_height = value
		_fit()


func _fit() -> void:
	_scroll.custom_minimum_size.y = minf(list.get_combined_minimum_size().y, _max_height)


func setup(player: Player, map_id: String) -> void:
	_player = player
	_map = GameDatabase.get_map_by_id(map_id)
	QuestLog.changed.connect(_refresh)
	HeroProgress.changed.connect(_on_progress_changed)
	_refresh()


## A lista só é refeita se o contrato mudou, não a cada inimigo derrotado.
func _on_progress_changed() -> void:
	var now := "%s" % HeroProgress.contract
	if now != _shown_contract:
		_refresh()


func _process(delta: float) -> void:
	_until_activities -= delta
	if _until_activities <= 0.0 and _player != null:
		_until_activities = ACTIVITY_INTERVAL
		if "%s" % [activities()] != _shown_activities:
			_refresh()
	_until_update -= delta
	if _until_update <= 0.0 and _player != null:
		_until_update = DISTANCE_INTERVAL
		for entry in _guided:
			entry[0].text = entry[1] + _guide(entry[2])


func _refresh() -> void:
	UiStyle.clear(list)
	_guided.clear()
	_listed.clear()
	_until_update = 0.0
	for quest: Dictionary in QuestLog.active_quests():
		_listed.append(quest)
		_quest_line("%s  [Alt+%d]" % [quest["title"], _listed.size()], QuestLog.color_of(quest))
		if QuestLog.state(quest) == QuestLog.State.READY:
			_line("Fale com %s%s" % [QuestLog.npc_name(quest["turnin_npc_id"]), _place(GameDatabase.get_dialogue(quest["turnin_npc_id"])["map_id"])], UiStyle.GOOD, 15, _npc_position(quest["turnin_npc_id"]))
			continue
		for i in quest["objectives"].size():
			var objective: Dictionary = quest["objectives"][i]
			var done := QuestLog.is_objective_done(quest, i)
			var text := "%d/%d  %s" % [QuestLog.progress[quest["id"]][i], objective["count"], objective["description"]]
			_line(text, UiStyle.DIM if done else UiStyle.TEXT, 15, null if done else _objective_position(objective, quest))
	var contract := HeroProgress.contract
	_shown_contract = "%s" % contract
	if not contract.is_empty():
		_listed.append({"id": CONTRACT, "title": "Contrato de caça"})
		_quest_line("Contrato de caça  [Alt+%d]" % _listed.size(), QuestLog.SIDE_COLOR)
		_line("%d/%d  %s" % [contract["done"], contract["count"], GameDatabase.get_monster_by_id(contract["monster_id"])["name"]], UiStyle.TEXT, 15, _objective_position({"kind": "kill", "target_id": contract["monster_id"]}))
	var count := QuestLog.active_quests().size()
	_title.text = "Missões (%d)" % count if count > 0 else "Missões"
	for of_story: bool in [true, false]:
		var offer := _offer(of_story)
		if not offer.is_empty():
			_listed.append(offer)
			_quest_line("%s (nível %d)  [Alt+%d]" % ["Nova missão" if of_story else "Missão secundária", offer["recommended_level"], _listed.size()], QuestLog.color_of(offer))
			_line("Fale com %s%s" % [QuestLog.npc_name(offer["giver_npc_id"]), _place(offer["map_id"])], UiStyle.TEXT, 15, _npc_position(offer["giver_npc_id"]))
	var waiting := QuestLog.waiting_story()
	if not waiting.is_empty():
		_line("A história continua no nível %d, com %s" % [waiting["needs_level"], QuestLog.npc_name(waiting["giver_npc_id"])], QuestLog.MAIN_COLOR, 15)
	var to_do := activities()
	_shown_activities = "%s" % [to_do]
	for activity in to_do:
		_listed.append(activity)
		_quest_line("%s  [Alt+%d]" % [activity["title"], _listed.size()], QuestLog.SIDE_COLOR)
		_line(activity["text"], UiStyle.TEXT, 15, activity["goal"]["position"])


## Missão nova a mostrar, se não houver outra do mesmo tipo em andamento.
func _offer(of_story: bool) -> Dictionary:
	if QuestLog.active_quests().any(func(quest: Dictionary) -> bool: return QuestLog.is_main(quest) == of_story):
		return {}
	return QuestLog.next_offer(_map["id"], of_story)


## O que fazer quando a história espera o herói crescer ou já acabou: {id, title, text, goal}. A lista nunca fica vazia.
func activities() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	_add_bell(found)
	var offer := _offer(true)
	if QuestLog.active_quests().any(QuestLog.is_main) or not offer.is_empty() and offer["recommended_level"] <= PlayerSession.level + 1:
		return found
	if HeroProgress.contract.is_empty():
		var giver := _contract_giver()
		_add_activity(found, "contract", "Novo contrato de caça", "Fale com %s%s" % [QuestLog.npc_name(giver), _place(GameDatabase.get_dialogue(giver)["map_id"])], _npc_goal(giver))
	for event: Dictionary in _map.get("events", []):
		if PlayerSession.event_rest.get(event["id"], 0) <= Time.get_ticks_msec():
			_add_activity(found, event["id"], "Evento: %s" % event["name"], "Acione o mecanismo", _goal("poi", event["id"], _map["id"], _flat(event["pos"]), event["name"]))
			break
	if _map.has("skirmishes"):
		_add_activity(found, "skirmish", "Combate do farol", "Escolha a dificuldade em um farol", _skirmish_goal())
	if not Echoes.is_running():
		var place_id := _echo_place()
		if place_id != "":
			var place: Dictionary = Echoes.places()[place_id]
			_add_activity(found, "echo", place["name"], "Ouça o orbe, em %s%s" % [place["room"], _place(place_id)], _echo_goal(place_id))
	for rematch: Array in REMATCHES:
		if rematch[0] in QuestLog.completed:
			# Sem caminho até ele, serve o chefe anterior.
			var goal := _monster_goal(rematch[1])
			if goal.is_empty():
				continue
			var boss := GameDatabase.get_monster_by_id(rematch[1])
			_add_activity(found, rematch[1], "Revanche", "%s%s" % [boss["name"], _place(boss["map_id"])], goal)
			break
	return found


## O Sineiro das Três Horas aparece na lista sempre que o herói está nas Ruínas, com o tempo que falta.
func _add_bell(found: Array[Dictionary]) -> void:
	for boss: Dictionary in _map.get("world_bosses", []):
		_add_activity(found, boss["monster_id"], GameDatabase.get_monster_by_id(boss["monster_id"])["name"], "Praça das Três Horas: %s" % BellClock.text(), _monster_goal(boss["monster_id"]))


## Masmorra dos ecos a sugerir: a deste mapa ou a última já liberada.
func _echo_place() -> String:
	var best := ""
	for place_id: String in Echoes.places():
		if Echoes.problem(PlayerSession.level, place_id) == "":
			best = place_id
			if place_id == _map["id"]:
				break
	return best


func _echo_goal(place_id: String) -> Dictionary:
	var orb: Array = Echoes.places()[place_id]["orb"]
	var at: Variant = Vector2(orb[0], orb[1]) if _map["id"] == place_id else _portal_position(place_id)
	return _goal("poi", "echo_orb", place_id, at, Echoes.places()[place_id]["name"])


## O farol mais perto que não esteja descansando.
func _skirmish_goal() -> Dictionary:
	for map: Dictionary in GameDatabase.maps:
		if not map.has("skirmishes"):
			continue
		if map["id"] != _map["id"]:
			return _goal("poi", "", map["id"], _portal_position(map["id"]), "")
		var here := Vector2(_player.global_position.x, _player.global_position.z)
		var best := {}
		var best_cost := INF
		for site: Dictionary in map["skirmishes"]:
			var cost := here.distance_to(_flat(site["pos"])) + (10000.0 if PlayerSession.event_rest.get(site["id"], 0) > Time.get_ticks_msec() else 0.0)
			if cost < best_cost:
				best = site
				best_cost = cost
		return _goal("poi", best["id"], map["id"], _flat(best["pos"]), best["name"])
	return {}


## Só entra na lista o que tem caminho a partir daqui.
func _add_activity(found: Array[Dictionary], id: String, title: String, text: String, goal: Dictionary) -> void:
	if not goal.is_empty():
		found.append({"id": "activity_" + id, "title": title, "text": text, "goal": goal})


## Quem dá contratos neste mapa, ou o Capitão Kael.
func _contract_giver() -> String:
	for npc: Dictionary in _map["npcs"]:
		if QuestLog.has_contract(npc["id"]):
			return npc["id"]
	return GameDatabase.progression["contracts"]["giver"]


## Missão de número "index" (a partir de 0) da lista, ou vazio.
func listed_quest(index: int) -> Dictionary:
	return _listed[index] if index < _listed.size() else {}


## Missão da lista com este id, ou vazio.
func find_listed(id: String) -> Dictionary:
	for quest in _listed:
		if quest["id"] == id:
			return quest
	return {}


## Para onde ir nesta missão agora: {kind, id, position, name}. Vazio se não houver caminho.
func goal_of(quest: Dictionary) -> Dictionary:
	if quest.has("goal"):
		return quest["goal"]
	if quest["id"] == CONTRACT:
		return {} if HeroProgress.contract.is_empty() else _monster_goal(HeroProgress.contract["monster_id"])
	match QuestLog.state(quest):
		QuestLog.State.AVAILABLE:
			return _npc_goal(quest["giver_npc_id"])
		QuestLog.State.READY:
			return _npc_goal(quest["turnin_npc_id"])
		QuestLog.State.ACTIVE:
			for i in quest["objectives"].size():
				var objective: Dictionary = quest["objectives"][i]
				if QuestLog.is_objective_done(quest, i):
					continue
				var goal := {}
				match objective["kind"]:
					"talk":
						goal = _npc_goal(objective["target_id"])
					"kill":
						goal = _monster_goal(objective["target_id"])
					"visit_poi":
						goal = _poi_goal(objective["target_id"])
					"upgrade_item":
						goal = _blacksmith_goal(quest)
					"echo":
						goal = _echo_goal(objective["target_id"])
					"skirmish":
						goal = _skirmish_goal()
					"escort":
						goal = _escort_goal(objective["target_id"])
					"pastime":
						goal = _pastime_goal(quest)
					"range":
						goal = _pastime_goal(quest, "range")
					"seal":
						goal = _opened_goal("seals")
					"rescue":
						goal = _opened_goal("captives")
				if not goal.is_empty():
					return goal
	return {}


func _monster_goal(monster_id: String) -> Dictionary:
	var monster := GameDatabase.get_monster_by_id(monster_id)
	return _goal("monster", monster_id, monster["map_id"], _objective_position({"kind": "kill", "target_id": monster_id}), monster["name"])


func _npc_goal(npc_id: String) -> Dictionary:
	return _goal("npc", npc_id, GameDatabase.get_dialogue(npc_id)["map_id"], _npc_position(npc_id), QuestLog.npc_name(npc_id))


func _poi_goal(poi_id: String) -> Dictionary:
	for map: Dictionary in GameDatabase.maps:
		for poi: Dictionary in map["pois"]:
			if poi["id"] == poi_id:
				var position: Variant = _flat(poi["pos"]) if map["id"] == _map["id"] else _portal_position(map["id"])
				return _goal("poi", poi_id, map["id"], position, poi["name"])
	return {}


## Quem é escoltado, se ficou para trás; com ele junto, o próximo trecho do caminho.
func _escort_goal(escort_id: String) -> Dictionary:
	for map: Dictionary in GameDatabase.maps:
		for escort: Dictionary in map.get("escorts", []):
			if escort["id"] == escort_id:
				var at: Variant = _escort_point(escort_id) if map["id"] == _map["id"] else _portal_position(map["id"])
				return _goal("escort", escort_id, map["id"], at, escort["who"])
	return {}


func _escort_point(escort_id: String) -> Variant:
	for map: GameMap in get_tree().get_nodes_in_group("maps"):
		for escort in map.escorts:
			if escort.data["id"] == escort_id:
				return escort.next_point()
	return null


## O passatempo mais perto que ainda conta para a missão.
func _pastime_goal(quest: Dictionary, kind := "") -> Dictionary:
	for map: Dictionary in GameDatabase.maps:
		if not map.has("pastimes"):
			continue
		if map["id"] != _map["id"]:
			return _goal("poi", "", map["id"], _portal_position(map["id"]), "")
		var here := Vector2(_player.global_position.x, _player.global_position.z)
		var best := {}
		for pastime: Dictionary in map["pastimes"]:
			if kind != "" and pastime["kind"] != kind or kind == "" and QuestLog.is_enjoyed(quest, pastime["id"]):
				continue
			if best.is_empty() or here.distance_to(_flat(pastime["pos"])) < here.distance_to(_flat(best["pos"])):
				best = pastime
		return {} if best.is_empty() else _goal("pastime", best["id"], map["id"], _flat(best["pos"]), best["name"])
	return {}


## O primeiro selo ou a primeira gaiola que o herói ainda não abriu.
func _opened_goal(list_name: String) -> Dictionary:
	for map: Dictionary in GameDatabase.maps:
		for thing: Dictionary in map.get(list_name, []):
			if not thing["id"] in PlayerSession.opened:
				return _goal("seal", thing["id"], map["id"], _flat(thing["pos"]) if map["id"] == _map["id"] else _portal_position(map["id"]), thing["name"])
	return {}


func _blacksmith_goal(quest: Dictionary) -> Dictionary:
	for map_id: String in [_map["id"], quest["map_id"]]:
		for npc: Dictionary in GameDatabase.get_map_by_id(map_id)["npcs"]:
			if npc["role"] == "blacksmith_upgrade":
				return _npc_goal(npc["id"])
	return {}


func _goal(kind: String, id: String, map_id: String, position: Variant, goal_name: String) -> Dictionary:
	if position == null:
		return {}
	if map_id != _map["id"]:
		return {"kind": "portal", "id": PlayerSession.next_map(_map["id"], map_id), "position": position, "name": GameDatabase.get_map_by_id(map_id)["name"]}
	return {"kind": kind, "id": id, "position": position, "name": goal_name}


## Nome da missão: um clique leva até ela, como Alt+número.
func _quest_line(text: String, color: Color) -> void:
	var index := _listed.size() - 1
	var label := _line(text, color, 16)
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	label.tooltip_text = "Ir até a missão"
	label.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			label.accept_event()
			quest_chosen.emit(index))


func _line(text: String, color: Color, font_size: int, destination: Variant = null) -> Label:
	var label := UiStyle.label(list, text, color, font_size, true)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.1))
	label.add_theme_constant_override("outline_size", 5)
	if destination != null:
		_guided.append([label, text, destination])
		label.text += _guide(destination)
	return label


func _place(map_id: String) -> String:
	return "" if map_id == _map["id"] else " (%s)" % GameDatabase.get_map_by_id(map_id)["name"]


func _objective_position(objective: Dictionary, quest := {}) -> Variant:
	match objective["kind"]:
		"kill":
			var home: String = GameDatabase.get_monster_by_id(objective["target_id"])["map_id"]
			if home != _map["id"]:
				return _portal_position(home)
			for zone: Dictionary in _map["spawn_zones"]:
				if zone["monster_id"] == objective["target_id"]:
					return _flat(zone["pos"])
			for summon: Dictionary in _map.get("summons", []) + _map.get("world_bosses", []):
				if summon["monster_id"] == objective["target_id"]:
					# Meridiano é chamado pelo gongo da borda, e não do centro da cratera.
					return _flat(summon.get("call_pos", summon["pos"]))
		"talk":
			return _npc_position(objective["target_id"])
		"visit_poi":
			return _poi_goal(objective["target_id"]).get("position")
		"echo":
			return _echo_goal(objective["target_id"]).get("position")
		"skirmish":
			return _skirmish_goal().get("position")
		"escort":
			return func() -> Variant: return _escort_goal(objective["target_id"]).get("position")
		"pastime":
			return _pastime_goal(quest).get("position")
		"range":
			return _pastime_goal(quest, "range").get("position")
		"seal":
			return _opened_goal("seals").get("position")
		"rescue":
			return _opened_goal("captives").get("position")
		"upgrade_item":
			for npc: Dictionary in _map["npcs"]:
				if npc["role"] == "blacksmith_upgrade":
					return _flat(npc["pos"])
	return null


func _npc_position(npc_id: String) -> Variant:
	for npc: Dictionary in _map["npcs"]:
		if npc["id"] == npc_id:
			return _flat(npc["pos"])
	return _portal_position(GameDatabase.get_dialogue(npc_id).get("map_id", ""))


## Caminho para outro mapa.
func _portal_position(map_id: String) -> Variant:
	var next := PlayerSession.next_map(_map["id"], map_id)
	for portal: Dictionary in _map["portals"]:
		if portal["to_map"] == next:
			return _flat(portal["pos"])
	return null


func _flat(pos: Array) -> Vector2:
	return Vector2(pos[0], pos[2])


func _guide(destination: Variant) -> String:
	var at: Variant = destination.call() if destination is Callable else destination
	return "" if at == null else _direction_to(at)


## O norte do mapa é -Z.
func _direction_to(destination: Vector2) -> String:
	var offset := destination - Vector2(_player.global_position.x, _player.global_position.z)
	if offset.length() < 12.0:
		return " (aqui perto)"
	var index := posmod(roundi(atan2(-offset.y, offset.x) / (PI / 4.0)), 8)
	return " (%s, %d m)" % [DIRECTIONS[index], roundi(offset.length())]
