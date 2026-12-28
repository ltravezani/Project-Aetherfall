class_name MapView
extends Control
## Mapa visto de cima: chão, construções, NPCs, portais, monstros próximos e o objetivo da missão.
## Serve ao minimapa, centrado no herói, e ao mapa grande (tecla M), que mostra tudo.

signal place_chosen(point: Vector2)

const REFRESH := 0.06
const FRAME := Color("#8a4f9e")
const RIVET := Color("#ff9a5c")
const BACK := Color("#120b24")
const PERSON := Color("#3fe0dc")
const MONSTER_RANGE := 45.0
## Distância em que um baú de tesouro fechado aparece.
const CHEST_RANGE := 28.0
## Sobra em volta da área do jogo no mapa grande, em metros.
const MARGIN := 16.0
## Fotos aéreas feitas por tools/gerar_mapas.gd.
const PICTURE := "res://assets/maps/%s.webp"

## Desenho de cada ofício, dos ícones de ItemIcon, e o nome dele na legenda. Quem não está aqui é um ponto azul.
const ROLES := {
	"blacksmith_upgrade": ["forge", "Ferreiro"], "equipment_vendor": ["attack", "Armas e armaduras"],
	"general_shop": ["gold", "Mercador"], "emergency_merchant": ["gold", "Mercador"],
	"potions_and_buffs": ["potion", "Alquimista"], "mounts_and_pets": ["pet_luma_fox", "Montarias e pets"],
	"lore_and_bestiary": ["skills", "Cronista"], "stash_vault": ["stash", "Guardião do cofre"],
	"main_quest_giver": ["journal", "Missões"], "zone_quest_giver": ["journal", "Missões"],
	"wing_and_gem_crafter": ["gem_bless", "Joias e asas"], "hour_shop": ["mat_hour_shard", "Trocas"], "dew_shop": ["mat_dew_drop", "Trocas"], "skirmish_master": ["event", "Vigia dos faróis"], "shrine_blessing": ["bless", "Bênção"],
}

## Metros do centro até a borda. Zero mostra o mapa inteiro.
var view_radius := 0.0

var _map: GameMap
var _ground: Texture2D
var _extent := 256.0
## Centro e alcance do mapa grande, justos na área do jogo.
var _middle := Vector2.ZERO
var _reach := 256.0
var _until_refresh := 0.0
## Ícones e nomes já desenhados, para o próximo nome se afastar em vez de cobrir.
var _name_areas: Array[Rect2] = []
## Nome de quem está sob o mouse no mapa grande.
var _hovered := ""
## Sinais de missão a desenhar: [lugar, texto, cor].
var _signs: Array[Array] = []


func setup(map: GameMap, radius := 0.0) -> void:
	_map = map
	view_radius = radius
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var size_meters: Dictionary = map.map["size_meters"]
	_extent = maxf(size_meters["width"], size_meters["depth"]) / 2.0
	_reach = _extent
	if map.terrain != null:
		_middle = map.detail.bounds.get_center()
		_reach = minf(_extent, maxf(map.detail.bounds.size.x, map.detail.bounds.size.y) / 2.0 + MARGIN)
		# Sem mostrar nada além da foto.
		var slack := Vector2.ONE * (_extent - _reach)
		_middle = _middle.clamp(-slack, slack)
	# Só falta na primeira vez em que a ferramenta gera a foto de um mapa novo.
	if ResourceLoader.exists(PICTURE % map.map_id):
		_ground = load(PICTURE % map.map_id)


func _process(delta: float) -> void:
	if _map == null or not is_visible_in_tree():
		return
	_until_refresh -= delta
	if _until_refresh <= 0.0:
		_until_refresh = REFRESH
		queue_redraw()


func is_ready() -> bool:
	return _ground != null


## Posição de um ponto do mundo, em x e z, dentro deste quadro.
func to_view(point: Vector2) -> Vector2:
	return size / 2.0 + (point - _center()) * _scale()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and view_radius == 0.0:
		accept_event()
		place_chosen.emit((event.position - size / 2.0) / _scale() + _center())


func _center() -> Vector2:
	return _flat(_map.player.global_position) if view_radius > 0.0 else _middle


func _scale() -> float:
	return size.x / 2.0 / (view_radius if view_radius > 0.0 else _reach)


func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	if _map == null:
		return
	var factor := _scale()
	var origin := to_view(Vector2.ZERO)
	if _ground != null:
		draw_texture_rect(_ground, Rect2(origin - Vector2.ONE * _extent * factor, Vector2.ONE * _extent * 2.0 * factor), false)
	_draw_portals(origin, factor)
	_draw_monsters(origin, factor)
	_draw_markers()
	if view_radius == 0.0:
		_draw_names(origin, factor)
	# Os sinais ficam por cima dos nomes: são o que mais importa ver no mapa.
	for sign in _signs:
		_text(sign[0], sign[1], 26 if view_radius == 0.0 else 21, sign[2])
	if view_radius == 0.0:
		_draw_hovered()
	_draw_goal(origin, factor)
	_draw_player(origin + _flat(_map.player.global_position) * factor)
	_draw_frame()


func _draw_portals(origin: Vector2, factor: float) -> void:
	for portal: MapPortal in _map.portals.values():
		var at := origin + _flat(portal.global_position) * factor
		var color: Color = MapPortal.COLORS.get(portal.to_map, [Color.SKY_BLUE, Color.WHITE])[1]
		draw_circle(at, 6.0, Color(BACK, 0.8))
		draw_arc(at, 5.0, 0.0, TAU, 16, color, 2.5)


func _draw_monsters(origin: Vector2, factor: float) -> void:
	for spawner: MonsterSpawner in _map.spawners.values():
		for monster in spawner.alive():
			if _map.player.global_position.distance_to(monster.global_position) < MONSTER_RANGE:
				var at := origin + _flat(monster.global_position) * factor
				if monster.data["tier"] == "boss":
					_medal(at, "boss", 11.0)
				elif monster.elite != "":
					draw_circle(at, 6.5, BACK)
					draw_circle(at, 5.0, ElitePower.color(monster.elite))
					draw_circle(at, 2.0, BACK)
				else:
					draw_circle(at, 4.0, BACK)
					draw_circle(at, 3.0, Color("#ff5a48"))


## Marcas fixas do mapa: [lugar, desenho ou "", nome, sinais de missão: [texto, cor]].
func markers() -> Array[Array]:
	var found: Array[Array] = []
	for data: Dictionary in _map.map["npcs"]:
		# Quem está fora do posto (uma escolta, ou um capítulo que ainda não chegou) não aparece.
		var npc: Npc = _map.npcs.get(data["id"])
		if npc == null:
			continue
		found.append([_flat(npc.global_position), ROLES.get(data["role"], ["", ""])[0], npc.display_name, QuestLog.signs_for_npc(npc.npc_id)])
	for escort in _map.escorts:
		if escort.state != Escort.State.OFF:
			found.append([_flat(escort.global_position), "", escort.data["who"], [["!", QuestLog.MAIN_COLOR]] if escort.state == Escort.State.WAITING else []])
	if _map.stash_spot != Vector2.INF:
		found.append([_map.stash_spot, "stash", "Seu baú", []])
	for event in _map.events:
		found.append([_flat(event.global_position), "event", "Evento: %s" % event.data["name"], [["!", QuestLog.SIDE_COLOR]] if event.state == MapEvent.State.READY else []])
	for pastime in _map.pastimes:
		found.append([_flat(pastime.global_position), "bless", "Passatempo: %s" % pastime.data["name"], []])
	for site in _map.skirmishes:
		found.append([_flat(site.global_position), "event", "Combate: %s" % site.data["name"], [["!", QuestLog.SIDE_COLOR]] if site.state == MapEvent.State.READY else []])
	for boss: Dictionary in _map.map.get("world_bosses", []):
		found.append([Vector2(boss["pos"][0], boss["pos"][2]), "boss", "%s: %s" % [GameDatabase.get_monster_by_id(boss["monster_id"])["name"], BellClock.text()], [["!", QuestLog.SIDE_COLOR]] if BellClock.is_waiting() else []])
	for chest: CryptObject in _map.chests:
		if not chest.id in PlayerSession.opened and chest.global_position.distance_to(_map.player.global_position) < CHEST_RANGE:
			found.append([_flat(chest.global_position), "chest", "Baú de tesouro", []])
	return found


## Quem fica perto demais se afasta um pouco no desenho, para nenhum ícone cobrir o outro.
func _draw_markers() -> void:
	var radius := 9.0 if view_radius > 0.0 else 11.0
	var area := Rect2(Vector2.ZERO, size).grow(radius)
	var shown := markers().filter(func(marker: Array) -> bool: return area.has_point(to_view(marker[0])))
	var places := PackedVector2Array(shown.map(func(marker: Array) -> Vector2: return to_view(marker[0])))
	for turn in 8:
		for i in places.size():
			for k in range(i + 1, places.size()):
				var apart := (radius if shown[i][1] != "" else 5.0) + (radius if shown[k][1] != "" else 5.0) + 1.0
				var way := places[k] - places[i]
				if way.length() < apart:
					var push := (way.normalized() if way.length() > 0.01 else Vector2.RIGHT) * (apart - way.length()) / 2.0
					places[i] -= push
					places[k] += push
	_hovered = ""
	_name_areas.clear()
	_signs.clear()
	for i in shown.size():
		var at := places[i]
		var room := radius if shown[i][1] != "" else 5.0
		_name_areas.append(Rect2(at - Vector2.ONE * room, Vector2.ONE * room * 2.0))
		if shown[i][1] == "":
			draw_circle(at, 5.0, BACK)
			draw_circle(at, 3.6, PERSON)
		else:
			_medal(at, shown[i][1], radius)
		var signs: Array = shown[i][3]
		for k in signs.size():
			_signs.append([at + Vector2((k - (signs.size() - 1) / 2.0) * (15.0 if view_radius == 0.0 else 13.0), -radius), signs[k][0], signs[k][1]])
		if not signs.is_empty():
			_name_areas.append(Rect2(at + Vector2(-15.0, -radius - 34.0), Vector2(30.0, 34.0)))
		if view_radius == 0.0 and get_local_mouse_position().distance_to(at) < radius + 2.0:
			_hovered = shown[i][2]


func _draw_hovered() -> void:
	if _hovered != "":
		_text(get_local_mouse_position() + Vector2(0, -16), _hovered, 14, Color.WHITE)


## Medalhão de latão com o desenho no meio.
func _medal(at: Vector2, icon: String, radius: float) -> void:
	draw_circle(at, radius + 1.0, BACK, true, -1.0, true)
	draw_circle(at, radius, RIVET if icon != "boss" else Color("#ff5a48"), true, -1.0, true)
	draw_circle(at, radius - 1.6, Color("#1f1440"), true, -1.0, true)
	ItemIcon.draw_icon(self, icon, at, (radius - 2.0) / 25.0)


func _draw_names(origin: Vector2, factor: float) -> void:
	for poi: Dictionary in _map.map["pois"]:
		_text(origin + Vector2(poi["pos"][0], poi["pos"][2]) * factor, poi["name"], 13, Color("#f2e6ff"), true)
	for portal: Dictionary in _map.map["portals"]:
		_text(origin + Vector2(portal["pos"][0], portal["pos"][2]) * factor + Vector2(0, 20), GameDatabase.get_map_by_id(portal["to_map"])["name"], 12, UiStyle.DIM, true)


## Objetivo da primeira missão da lista; fora da área visível, a marca fica na borda.
func _draw_goal(origin: Vector2, factor: float) -> void:
	var quest := _map.hud.tracker.listed_quest(0)
	var goal := _map.hud.tracker.goal_of(quest) if not quest.is_empty() else {}
	if goal.is_empty():
		return
	var at: Vector2 = origin + (goal["position"] as Vector2) * factor
	var inside := Rect2(Vector2.ZERO, size).grow(-13.0)
	if not inside.has_point(at):
		var middle := size / 2.0
		var offset := at - middle
		at = middle + offset * minf(inside.size.x / 2.0 / maxf(absf(offset.x), 0.01), inside.size.y / 2.0 / maxf(absf(offset.y), 0.01))
	var pulse := 7.0 + sin(Time.get_ticks_msec() * 0.005) * 1.5
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -pulse), at + Vector2(pulse, 0), at + Vector2(0, pulse), at + Vector2(-pulse, 0)]), Color(BACK, 0.9))
	pulse -= 2.5
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -pulse), at + Vector2(pulse, 0), at + Vector2(0, pulse), at + Vector2(-pulse, 0)]), QuestLog.color_of(quest))


func _draw_player(at: Vector2) -> void:
	var forward := -_map.player.model.global_basis.z
	var ahead := Vector2(forward.x, forward.z).normalized()
	var side := ahead.orthogonal()
	for shape: Array in [[10.0, BACK], [7.5, Color("#fff4d6")]]:
		var length: float = shape[0]
		draw_colored_polygon(PackedVector2Array([at + ahead * length, at - ahead * length * 0.7 + side * length * 0.7, at - ahead * length * 0.3, at - ahead * length * 0.7 - side * length * 0.7]), shape[1])


func _draw_frame() -> void:
	draw_rect(Rect2(Vector2.ONE * 1.5, size - Vector2.ONE * 3.0), FRAME, false, 3.0)
	for corner: Vector2 in [Vector2(6, 6), Vector2(size.x - 6, 6), Vector2(6, size.y - 6), size - Vector2(6, 6)]:
		draw_circle(corner, 5.0, FRAME)
		draw_circle(corner, 2.5, RIVET)


func _text(at: Vector2, text: String, common_size: int, color: Color, spread := false) -> void:
	var font_size := UiStyle.font_size(common_size)
	var font := get_theme_default_font()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	at.x = clampf(at.x - width / 2.0, 10.0, maxf(10.0, size.x - width - 10.0))
	if spread:
		var area := Rect2(at - Vector2(0, font_size), Vector2(width, font_size + 1))
		# Procura o espaço livre mais perto, para baixo e para cima.
		var wanted := area.position.y
		for step in 60:
			area.position.y = wanted + ceilf(step / 2.0) * 4.0 * (1.0 if step % 2 == 1 else -1.0)
			if area.position.y > 8.0 and not _name_areas.any(func(other: Rect2) -> bool: return other.intersects(area)):
				break
		_name_areas.append(area)
		at.y = area.position.y + font_size
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, BACK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
