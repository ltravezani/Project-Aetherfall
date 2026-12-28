class_name HeroPanel
extends MenuPanel
## Evolução do herói (tecla C): atributos, maestrias, títulos e juramento.

const PAGES := {"attributes": "Atributos", "masteries": "Maestrias", "titles": "Títulos", "oath": "Juramento"}
const PAGE_ICONS := {"attributes": "attack", "masteries": "forge", "titles": "title_ribbon", "oath": "bless"}
const STATS := [
	["health", "Vida", false], ["attack", "Ataque", false], ["defense", "Defesa", false], ["crit_chance", "Chance crítica", true],
	["crit_damage", "Dano crítico", true], ["skill_damage", "Dano das skills", true], ["fury_gain", "Ganho de recurso", true], ["speed", "Velocidade", true],
]
const PAGE_SIZE := Vector2(860, 410)
const ROMAN: PackedStringArray = ["-", "I", "II", "III", "IV"]

var page := "attributes"

var _combat: PlayerCombat
var _tabs: Dictionary[String, Button] = {}
var _box: VBoxContainer
## Pontos escolhidos e ainda não aplicados.
var _pending: Dictionary[String, int] = {}
## Onde a lista do bestiário parou, para não voltar ao topo a cada ponto gasto.
var _beast_scroll := 0


func setup(combat: PlayerCombat) -> void:
	_combat = combat
	toggle_action = "character"


func open() -> void:
	_title.text = PlayerSession.display_name()
	_frame.emblem = PlayerSession.class_id
	_pending.clear()
	show_page(page)
	_show_menu()


func _build() -> void:
	var tabs := UiStyle.row(_content, 6)
	for id: String in PAGES:
		_tabs[id] = UiStyle.icon_button(tabs, PAGE_ICONS[id], PAGES[id], show_page.bind(id))
		_tabs[id].toggle_mode = true
		_tabs[id].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box = UiStyle.column(_content, 8)
	_box.custom_minimum_size = PAGE_SIZE


func show_page(id: String) -> void:
	page = id
	for tab in _tabs:
		_tabs[tab].set_pressed_no_signal(tab == id)
	UiStyle.clear(_box)
	match id:
		"attributes":
			_show_attributes()
		"masteries":
			_show_masteries()
		"titles":
			_show_titles()
		"oath":
			_show_oath()


# --- Atributos -------------------------------------------------------------------------------


func _show_attributes() -> void:
	var free: int = HeroProgress.free_attributes(_combat.level) - _pending.values().reduce(func(sum: int, value: int) -> int: return sum + value, 0)
	var columns := UiStyle.row(_box, 16)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := UiStyle.column(columns, 7)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyle.label(left, "Pontos livres: %d     Nível %d" % [free, _combat.level], UiStyle.GOLD if free > 0 else UiStyle.DIM, 17)
	var base: Dictionary = GameDatabase.get_class_by_id(PlayerSession.class_id)["base_stats"]
	for attribute: Dictionary in GameDatabase.progression["attributes"]["list"]:
		_add_attribute(left, attribute, int(base[attribute["id"]]), free)
	var sheet := _card(columns)
	sheet.custom_minimum_size.x = 310.0
	var stats := UiStyle.column(sheet, 5)
	UiStyle.label(stats, "Seu herói", UiStyle.GOLD, 16)
	var now := _combat.compute_stats(HeroProgress.bonus())
	var next := _combat.compute_stats(HeroProgress.bonus(_pending))
	# Todo golpe já tem uma chance e um dano crítico de base.
	for stats_shown: Dictionary in [now, next]:
		stats_shown["crit_chance"] += CombatMath.CRITICAL_CHANCE
		stats_shown["crit_damage"] += CombatMath.CRITICAL_MULTIPLIER - 1.0
	for stat: Array in STATS:
		var row := UiStyle.row(stats, 6)
		UiStyle.label(row, stat[1], UiStyle.TEXT, 14).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiStyle.label(row, _number(now[stat[0]], stat[2]), UiStyle.TEXT, 14)
		if next[stat[0]] - now[stat[0]] > 0.00005:
			UiStyle.label(row, "> " + _number(next[stat[0]], stat[2]), UiStyle.GOOD, 14)
	var actions := UiStyle.row(_box, 10)
	var apply := UiStyle.button(actions, "Aplicar", func() -> void:
		var points := _pending.duplicate()
		_pending.clear()
		if HeroProgress.add_attributes(points, _combat.level):
			Sfx.play_ui("level_up", self, -14.0)
		show_page("attributes"))
	apply.disabled = _pending.is_empty()
	UiStyle.button(actions, "Cancelar", func() -> void:
		_pending.clear()
		show_page("attributes")).disabled = _pending.is_empty()
	_spacer(actions)
	_add_reset(actions, "attributes", HeroProgress.attributes.is_empty())


func _add_attribute(parent: Node, attribute: Dictionary, base: int, free: int) -> void:
	var id: String = attribute["id"]
	var is_primary := id == HeroProgress.primary()
	var own: int = HeroProgress.attributes.get(id, 0)
	var waiting: int = _pending.get(id, 0)
	var row := UiStyle.row(_card(parent), 12)
	row.add_child(ItemIcon.create(id, 34.0))
	var words := UiStyle.column(row, 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyle.label(words, attribute["name"] + ("  (principal)" if is_primary else ""), UiStyle.GOLD, 16)
	UiStyle.label(words, _effect_text(attribute, is_primary), UiStyle.DIM, 12, true)
	var amount := UiStyle.label(row, "%d" % (base + own + waiting), UiStyle.GOOD if waiting > 0 else UiStyle.TEXT, 20)
	amount.tooltip_text = "Da classe: %d. Seus pontos: %d. Limite dos seus pontos neste nível: %d." % [base, own + waiting, HeroProgress.attribute_cap(_combat.level)]
	amount.mouse_filter = Control.MOUSE_FILTER_STOP
	amount.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var minus := _step_button(row, "–", func() -> void: _change(id, -1))
	minus.disabled = waiting == 0
	var plus := _step_button(row, "+", func() -> void: _change(id, 1))
	plus.disabled = free < 1 or own + waiting >= HeroProgress.attribute_cap(_combat.level)
	var plus_five := _step_button(row, "+5", func() -> void: _change(id, mini(5, mini(free, HeroProgress.attribute_cap(_combat.level) - own - waiting))))
	plus_five.disabled = plus.disabled


func _change(id: String, by: int) -> void:
	_pending[id] = _pending.get(id, 0) + by
	if _pending[id] <= 0:
		_pending.erase(id)
	show_page.call_deferred("attributes")


func _step_button(parent: Node, text: String, action: Callable) -> Button:
	var button := UiStyle.button(parent, text, action)
	button.custom_minimum_size = Vector2(44, 34)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	return button


## O que cada ponto dá, tirado dos dados.
func _effect_text(attribute: Dictionary, is_primary: bool) -> String:
	var parts: PackedStringArray = []
	var attack: float = GameDatabase.progression["attributes"]["primary_attack"] if is_primary else attribute["attack_other"]
	if attack > 0.0:
		parts.append("+%s de ataque" % _decimal(attack))
	for stat: String in attribute["effects"]:
		for entry: Array in STATS:
			if entry[0] == stat:
				var value: float = attribute["effects"][stat]
				parts.append("+%s%s de %s" % [_decimal(value * 100.0 if entry[2] else value), "%" if entry[2] else "", (entry[1] as String).to_lower()])
	return "Cada ponto: " + ", ".join(parts)


static func _decimal(value: float) -> String:
	return String.num(value, 2).trim_suffix(".0").replace(".", ",")


static func _number(value: float, is_percent: bool) -> String:
	return "%.1f%%" % (value * 100.0) if is_percent else "%d" % roundi(value)


# --- Maestrias -------------------------------------------------------------------------------


func _show_masteries() -> void:
	var rules: Dictionary = GameDatabase.progression["masteries"]
	var free := HeroProgress.free_mastery_points(_combat.level)
	var header := UiStyle.row(_box, 10)
	UiStyle.label(header, "Pontos de maestria: %d" % free, UiStyle.GOLD if free > 0 else UiStyle.DIM, 17)
	UiStyle.label(header, "(1 a cada %d níveis)" % rules["levels_per_point"], UiStyle.DIM, 14).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_spacer(header)
	_add_reset(header, "masteries", HeroProgress.mastery.is_empty())
	var columns := UiStyle.row(_box, 14)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := UiStyle.column(columns, 8)
	left.custom_minimum_size.x = 440.0
	var weapon := UiStyle.column(_card(left), 4)
	var level := HeroProgress.weapon_level()
	var heading := UiStyle.row(weapon, 8)
	UiStyle.label(heading, "Maestria de arma", UiStyle.GOLD, 16).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mastery_button(heading, "weapon", free)
	_bar(weapon, level, HeroProgress.max_mastery("weapon"))
	UiStyle.label(weapon, "+%s%% de dano. No nível %d, refinar armas custa %d%% menos; no %d, o rastro dos golpes cresce." % [
		_decimal(level * rules["weapon"]["damage_per_level"] * 100.0), rules["weapon"]["forge_level"], roundi(rules["weapon"]["forge_discount"] * 100.0), rules["weapon"]["trail_level"]], UiStyle.TEXT, 14, true)
	var places := UiStyle.column(_card(left), 2)
	UiStyle.label(places, "Exploração", UiStyle.GOLD, 16)
	for map_id: String in rules["exploration"]:
		var map := GameDatabase.get_map_by_id(map_id)
		var done := HeroProgress.is_explored(map_id)
		var color := UiStyle.GOOD if done else UiStyle.DIM
		var row := UiStyle.row(places, 8)
		var place := UiStyle.label(row, map["name"], UiStyle.TEXT if done else UiStyle.DIM, 14)
		place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		place.clip_text = true
		place.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UiStyle.label(row, "%d/%d" % [HeroProgress.visited_in(map_id), map["pois"].size()], color, 14)
		UiStyle.label(row, rules["exploration"][map_id]["text"], color, 14).custom_minimum_size.x = 196.0
	var beasts := _card(columns)
	beasts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var list := UiStyle.column(beasts, 3)
	UiStyle.label(list, "Bestiário: mais dano contra a espécie", UiStyle.GOLD, 16)
	# Com a lista maior que a página, as espécies rolam.
	var scroll := UiStyle.scroll(list, Vector2(0, 330))
	scroll.get_v_scroll_bar().value_changed.connect(func(value: float) -> void: _beast_scroll = roundi(value))
	scroll.set_deferred.call_deferred("scroll_vertical", _beast_scroll)
	list = UiStyle.column(scroll, 3)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for monster: Dictionary in GameDatabase.monsters:
		var id: String = monster["id"]
		var grade := HeroProgress.bestiary_level(id)
		var row := UiStyle.row(list, 8)
		var beast := UiStyle.label(row, monster["name"], UiStyle.TEXT if grade > 0 else UiStyle.DIM, 14)
		beast.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		beast.tooltip_text = "Derrotados: %d" % HeroProgress.kills.get(id, 0)
		if monster.has("typical_slot"):
			beast.tooltip_text += "\nPeça típica: %s" % ItemStats.SLOT_NAMES[monster["typical_slot"]].to_lower()
			row.add_child(ItemIcon.create("piece_" + monster["typical_slot"], 18.0))
		beast.mouse_filter = Control.MOUSE_FILTER_STOP
		var mark := UiStyle.label(row, ROMAN[grade], UiStyle.GOLD, 14)
		mark.custom_minimum_size.x = 26.0
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UiStyle.label(row, "+%d%%" % roundi(HeroProgress.bestiary_damage(id) * 100.0), UiStyle.GOOD if grade > 0 else UiStyle.DIM, 14).custom_minimum_size.x = 40.0
		_mastery_button(row, id, free)


func _mastery_button(parent: Node, id: String, free: int) -> void:
	var button := UiStyle.button(parent, "+", func() -> void:
		if HeroProgress.raise_mastery(id, _combat.level):
			Sfx.play_ui("level_up", self, -16.0)
		show_page.call_deferred("masteries"))
	button.custom_minimum_size = Vector2(38, 30)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var plate: StyleBoxFlat = UiStyle.theme().get_stylebox(state, "Button").duplicate()
		plate.set_content_margin_all(0.0)
		button.add_theme_stylebox_override(state, plate)
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = free < 1 or HeroProgress.mastery.get(id, 0) >= HeroProgress.max_mastery(id)


# --- Títulos ---------------------------------------------------------------------------------


func _show_titles() -> void:
	UiStyle.label(_box, "Cabe um título a cada %d níveis: você usa %d de %d. O primeiro aparece no retrato e sobre o herói." % [HeroProgress.levels_per_title(), HeroProgress.worn_titles.size(), HeroProgress.title_slots(_combat.level)], UiStyle.DIM, 14)
	var scroll := UiStyle.scroll(_box, Vector2(PAGE_SIZE.x, 370))
	var grid := UiStyle.grid(scroll, 2)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var titles: Array = GameDatabase.progression["titles"].duplicate()
	titles.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["id"] in HeroProgress.titles) and not (b["id"] in HeroProgress.titles))
	for title: Dictionary in titles:
		var owned: bool = title["id"] in HeroProgress.titles
		var active: bool = title["id"] in HeroProgress.worn_titles
		var card := _card(grid)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row := UiStyle.row(card, 8)
		var words := UiStyle.column(row, 1)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiStyle.label(words, title["name"], UiStyle.GOLD if owned else UiStyle.DIM, 15)
		UiStyle.label(words, title["condition"], UiStyle.TEXT if owned else UiStyle.DIM, 12, true)
		UiStyle.label(words, title["bonus"], UiStyle.GOOD if owned else UiStyle.DIM, 13)
		if owned:
			var button := UiStyle.button(row, "Em uso" if active else "Usar", func() -> void:
				HeroProgress.toggle_title(title["id"], _combat.level)
				show_page.call_deferred("titles"))
			button.disabled = not active and HeroProgress.worn_titles.size() >= HeroProgress.title_slots(_combat.level)
			button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			button.toggle_mode = true
			button.set_pressed_no_signal(active)
		else:
			var count := UiStyle.label(row, "%d/%d" % [mini(HeroProgress.title_progress(title), int(title["count"])), int(title["count"])], UiStyle.DIM, 14)
			count.size_flags_vertical = Control.SIZE_SHRINK_CENTER


# --- Juramento -------------------------------------------------------------------------------


func _show_oath() -> void:
	var needed := int(GameDatabase.progression["oaths"]["level"])
	var ready := _combat.level >= needed
	var both := int(GameDatabase.progression["oaths"]["both_level"])
	UiStyle.label(_box, "No nível %d, seu herói faz um juramento: um caminho entre dois. Dá para trocar depois, por ouro. A partir do nível %d, o outro também passa a valer." % [needed, both], UiStyle.TEXT, 15, true)
	var row := UiStyle.row(_box, 14)
	for choice: Dictionary in HeroProgress.oath_choices():
		var mine: bool = choice["id"] == HeroProgress.oath or HeroProgress.oath != "" and _combat.level >= both
		var card := _card(row)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var words := UiStyle.column(card, 8)
		words.custom_minimum_size.y = 96.0
		UiStyle.label(words, choice["name"], UiStyle.GOLD if mine or ready and HeroProgress.oath == "" else UiStyle.DIM, 19).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var note := UiStyle.label(words, choice["note"], UiStyle.GOOD if mine else UiStyle.TEXT, 15, true)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var button := UiStyle.button(words, "Juramento feito" if mine else "Jurar" if ready else "Nível %d" % needed, func() -> void:
			if HeroProgress.swear(choice["id"], _combat.level):
				Sfx.play_ui("shield", self, -8.0)
			show_page.call_deferred("oath"))
		button.disabled = mine or not ready or HeroProgress.oath != ""
	var bottom := UiStyle.row(_box, 10)
	_spacer(bottom)
	_add_reset(bottom, "oath", HeroProgress.oath == "")
	_show_worn_titles()


## Um espaço de título a cada dez níveis. Clicar em um conquistado põe no primeiro espaço livre; clicar no espaço tira.
func _show_worn_titles() -> void:
	var worn := HeroProgress.worn_titles
	var open_slots := HeroProgress.title_slots(_combat.level)
	UiStyle.label(_box, "Títulos em uso: %d de %d. Os efeitos se somam, e o primeiro aparece sobre o herói." % [worn.size(), open_slots], UiStyle.GOLD, 16)
	var places := UiStyle.grid(_box, 5)
	# Até o nível 50, uma fileira de cinco. A segunda aparece quando está perto de valer.
	for i in HeroProgress.most_titles() if _combat.level >= 50 else HeroProgress.most_titles() / 2:
		var title := HeroProgress.get_title(worn[i]) if i < worn.size() else {}
		var text := "Nível %d" % ((i + 1) * HeroProgress.levels_per_title()) if i >= open_slots and title.is_empty() else "Livre" if title.is_empty() else "%s\n%s" % [title["name"], title["bonus"]]
		var place := _title_button(places, text, func() -> void:
			HeroProgress.toggle_title(title["id"], _combat.level)
			show_page.call_deferred("oath"))
		place.custom_minimum_size = Vector2(162, 50)
		place.disabled = title.is_empty()
		place.tooltip_text = "Tirar este título" if not title.is_empty() else ""
	var scroll := UiStyle.scroll(_box, Vector2(PAGE_SIZE.x, 104 if _combat.level < 50 else 54))
	var spare := HeroProgress.titles.filter(func(id: String) -> bool: return not id in worn)
	if spare.is_empty():
		UiStyle.label(scroll, "Nenhum outro título conquistado. A página Títulos mostra como ganhar cada um.", UiStyle.DIM, 14)
		return
	var grid := UiStyle.grid(scroll, 4)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for id: String in spare:
		var title := HeroProgress.get_title(id)
		var button := _title_button(grid, "%s\n%s" % [title["name"], title["bonus"]], func() -> void:
			HeroProgress.toggle_title(id, _combat.level)
			show_page.call_deferred("oath"))
		button.custom_minimum_size = Vector2(200, 46)
		button.disabled = worn.size() >= open_slots
		button.tooltip_text = "Todos os espaços estão ocupados" if button.disabled else "Usar este título"


func _title_button(parent: Node, text: String, action: Callable) -> Button:
	var button := UiStyle.button(parent, text, action)
	button.add_theme_font_size_override("font_size", UiStyle.font_size(12))
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button


# --- Apoio -----------------------------------------------------------------------------------


func _add_reset(parent: Node, group: String, is_empty: bool) -> void:
	var cost := HeroProgress.reset_cost(group, _combat.level)
	var button := UiStyle.button(parent, "Refazer (%s)" % ("grátis" if cost == 0 else "%d de ouro" % cost), func() -> void:
		if HeroProgress.reset_group(group, _combat.level):
			_pending.clear()
			Sfx.play_ui("anvil", self, -14.0)
		show_page.call_deferred(page))
	button.disabled = is_empty or Inventory.gold < cost


func _card(parent: Node) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiStyle.box(Color(0.115, 0.08, 0.215), SteamFrame.BRASS_DARK, 3, 9.0))
	parent.add_child(card)
	return card


func _bar(parent: Node, value: int, total: int) -> void:
	var bar := ProgressBar.new()
	bar.max_value = total
	bar.value = mini(value, total)
	bar.show_percentage = false
	bar.custom_minimum_size.y = 18.0
	bar.add_theme_stylebox_override("background", UiStyle.box(Color("#0e091d"), SteamFrame.BRASS_DARK, 3, 0.0))
	bar.add_theme_stylebox_override("fill", UiStyle.box(Color("#c98f3c"), SteamFrame.BRASS_LIGHT, 3, 0.0))
	parent.add_child(bar)
	var text := UiStyle.label(bar, "%d/%d" % [value, total], UiStyle.TEXT, 11)
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _spacer(parent: Node) -> void:
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(gap)
