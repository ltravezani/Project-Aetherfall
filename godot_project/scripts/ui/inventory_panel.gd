class_name InventoryPanel
extends MenuPanel
## Inventário (tecla I): atributos, herói com os equipamentos em volta e a mochila em quadros.
## Os itens são arrastados entre a mochila, o herói e o baú. Com a Lyra, também vende.
## "Vários", ou Ctrl+clique em um item, marca quantos itens quiser para vender ou desmontar de uma vez.
## Um botão marca de uma vez as sobras até uma raridade. Na loja da Lyra, a mochila já abre assim.
## "Visual" troca a mochila pela coleção de aparências: as peças já desmontadas, para vestir só o desenho delas.

const COLUMNS := 14
const ROWS := 4
const CELL := 43.0
const STASH_COLUMNS := 6
const STASH_ROWS := 11
## Lugar de cada equipamento em volta do herói.
const DOLL := {
	"weapon": Vector2(0, 0), "gloves": Vector2(0, 78), "boots": Vector2(0, 156),
	"helmet": Vector2(66, 0), "armor": Vector2(66, 78), "pants": Vector2(66, 156),
	"pendant": Vector2(302, 0), "ring": Vector2(302, 78), "wings": Vector2(302, 156),
	"earrings": Vector2(368, 0), "ring2": Vector2(368, 78), "pet": Vector2(368, 156),
}
const DOLL_SIZE := Vector2(428, 216)
## Atributos que só alguns equipamentos dão: aparecem em uma linha de ícones, com o nome na dica.
const EXTRA_STATS: PackedStringArray = ["fire_resist", "cooldown", "basic_damage", "potion_heal", "gold"]

var _combat: PlayerCombat
var _selling := false
var _with_stash := false
var _selected := {}
var _shown_equipment := ""

var _doll: Control
var _hero: HeroView
var _doll_slots: Control
var _bag_grid: GridContainer
var _bag_title: Label
var _stash_box: Control
var _stash_grid: GridContainer
var _gold: Label
var _stats: VBoxContainer
var _materials: HFlowContainer
var _hint: Label
var _action: Button
var _lock: Button
var _break: Button
var _footer: HBoxContainer
var _clean_bar: HBoxContainer
var _clean_rarity: Button
var _clean_text: Label
var _clean_break: Button
var _clean_sell: Button
var _cleaning := false
## Raridade até onde as sobras foram marcadas; -1 deixa a escolha só para os cliques.
var _clean_rank := -1
## Itens marcados.
var _picked: Array[Dictionary] = []
## Botão que já foi apertado uma vez e espera a confirmação.
var _asked: Button
## A mochila deu lugar à coleção de aparências.
var _dressing := false


func setup(combat: PlayerCombat) -> void:
	_combat = combat
	toggle_action = "inventory"


func open(selling := false, with_stash := false) -> void:
	_selling = selling
	_with_stash = with_stash
	_title.text = "Vender para Lyra" if selling else "Inventário e baú" if with_stash else "Inventário"
	_frame.emblem = "gold" if selling else "stash" if with_stash else "inventory"
	_selected = {}
	_cleaning = selling
	_clear_picks()
	_dressing = false
	_stash_box.visible = with_stash
	_refresh()
	_show_menu()


## Equipa, guarda ou vende o item escolhido.
func act_on_selected() -> void:
	if _selected.is_empty():
		return
	if Inventory.is_equipped(_selected):
		Inventory.unequip(Inventory.place_of(_selected))
		Sfx.play_ui("swing", self, -16.0)
	elif _selling:
		Inventory.clear_out([_selected], false)
		_selected = {}
		Sfx.play_ui("pickup", self)
	elif _in_stash(_selected):
		Inventory.move(_selected, Inventory.items)
		Sfx.play_ui("pickup", self)
	elif Inventory.equip(_selected, _combat.level):
		Sfx.play_ui("anvil", self, -16.0)
	_refresh()


## Verdadeiro no segundo aperto do mesmo botão; o primeiro só pede a confirmação.
func _confirmed(button: Button) -> bool:
	if _asked == button:
		_asked = null
		return true
	_asked = button
	button.text = "Confirmar?"
	return false


func dismantle_selected() -> void:
	var is_precious: bool = LootTable.rarity_rank(_selected["rarity"]) >= 2 or _selected["level"] > 0 or not ItemStats.unique_of(_selected).is_empty()
	if is_precious and not _confirmed(_break):
		return
	Inventory.dismantle(_selected)
	_selected = {}
	Sfx.play_ui("anvil", self, -10.0)
	_refresh()


func toggle_cleaning() -> void:
	_cleaning = not _cleaning
	_clear_picks()
	_dressing = false
	_selected = {}
	_refresh()


func _clear_picks() -> void:
	_picked.clear()
	_clean_rank = -1


## Marca um item da mochila para a venda ou o desmonte, ou tira a marca.
func pick(item: Dictionary) -> void:
	if Inventory.is_equipped(item) or _in_stash(item):
		return
	var index := _picked.find_custom(func(other: Dictionary) -> bool: return is_same(other, item))
	if index >= 0:
		_picked.remove_at(index)
	elif not item.get("locked", false):
		_picked.append(item)
	if not _cleaning:
		_cleaning = true
		_dressing = false
		_selected = {}
	_refresh()


## Passa para a próxima raridade e marca todas as sobras até ela: nenhuma, Comum, Mágico, Raro e Excelente.
func pick_leftovers() -> void:
	_clean_rank = -1 if _clean_rank >= 3 else _clean_rank + 1
	_picked.clear()
	if _clean_rank >= 0:
		_picked.assign(Inventory.leftovers(_clean_rank))
	_refresh()


func toggle_dressing() -> void:
	_dressing = not _dressing
	_cleaning = false
	_selected = {}
	_refresh()


## Veste ou tira o visual de uma peça da coleção.
func wear_look(place: String, item_id: String) -> void:
	if not Inventory.equipped.has(place):
		_say("Vista antes uma peça em: %s." % ItemStats.SLOT_NAMES[place], UiStyle.BAD)
		return
	Inventory.set_look(place, "" if Inventory.outfit.get(place, "") == item_id else item_id)
	Sfx.play_ui("swing", self, -16.0)
	_refresh()


## Leva os itens marcados: "as_dust" desmonta, senão vende.
func clean(as_dust: bool) -> void:
	if not _confirmed(_clean_break if as_dust else _clean_sell):
		return
	Inventory.clear_out(_picked, as_dust)
	_clear_picks()
	Sfx.play_ui("anvil" if as_dust else "pickup", self, -8.0)
	_refresh()


func select(item: Dictionary) -> void:
	_selected = item
	_refresh()


## Solta um item em um quadro da mochila ou do baú.
func drop_in_list(item: Dictionary, list: Array[Dictionary], cell: int) -> void:
	if Inventory.move(item, list, cell):
		Sfx.play_ui("pickup", self, -8.0)
	_refresh()


## Solta um item em um dos lugares do herói.
func drop_on_hero(item: Dictionary, place := "") -> void:
	if _in_stash(item):
		Inventory.move(item, Inventory.items)
	if Inventory.equip(item, _combat.level, place):
		Sfx.play_ui("anvil", self, -16.0)
	_refresh()


func _in_stash(item: Dictionary) -> bool:
	return Inventory.stash.any(func(other: Dictionary) -> bool: return is_same(other, item))


func _build() -> void:
	var sides := UiStyle.row(_content, 20)
	_stash_box = UiStyle.column(sides, 8)
	var stash_header := UiStyle.row(_stash_box, 8)
	ItemIcon.labeled(stash_header, "stash", "Baú", UiStyle.GOLD, 17)
	_spacer(stash_header)
	UiStyle.icon_button(stash_header, "sort", "Organizar", func() -> void: _sort(Inventory.stash))
	_stash_grid = _cell_grid(UiStyle.scroll(_stash_box, Vector2(STASH_COLUMNS * (CELL + 3.0) + 10.0, STASH_ROWS * 37.5)), STASH_COLUMNS)

	var body := UiStyle.column(sides, 8)
	var top := UiStyle.row(body, 14)
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UiStyle.box(Color(0.105, 0.072, 0.2), SteamFrame.BRASS_DARK, 3, 8.0))
	sheet.custom_minimum_size.x = 214.0
	top.add_child(sheet)
	_stats = UiStyle.column(sheet, -5)
	_doll = Control.new()
	_doll.custom_minimum_size = DOLL_SIZE
	top.add_child(_doll)
	_doll.draw.connect(func() -> void:
		var back := Rect2(130, 0, 168, DOLL_SIZE.y)
		_doll.draw_rect(back, Color("#0e091d"))
		_doll.draw_texture_rect(HotbarSlot.glow_texture(), back, false, Color(0.62, 0.22, 0.55, 0.45))
		SteamFrame.bevel(_doll, back, 1.5))
	_hero = HeroView.create(Vector2(164, DOLL_SIZE.y - 4.0))
	_hero.position = Vector2(132, 2)
	_doll.add_child(_hero)
	_doll_slots = Control.new()
	_doll.add_child(_doll_slots)

	var header := UiStyle.row(body, 14)
	_bag_title = ItemIcon.labeled(header, "inventory", "", UiStyle.TEXT, 15)
	_gold = ItemIcon.labeled(header, "gold", "", UiStyle.GOLD, 16)
	_spacer(header)
	UiStyle.icon_button(header, "look", "Visual", toggle_dressing)
	UiStyle.icon_button(header, "dismantle", "Vários", toggle_cleaning).tooltip_text = "Marcar vários itens para vender ou desmontar (Ctrl+clique)"
	UiStyle.icon_button(header, "sort", "Organizar", func() -> void: _sort(Inventory.items))
	_bag_grid = _cell_grid(UiStyle.scroll(body, Vector2(COLUMNS * (CELL + 3.0) + 10.0, ROWS * (CELL + 3.0) - 3.0)), COLUMNS)
	_materials = HFlowContainer.new()
	_materials.add_theme_constant_override("h_separation", 14)
	_materials.custom_minimum_size = Vector2(COLUMNS * (CELL + 3.0), 24.0)
	body.add_child(_materials)
	_footer = UiStyle.row(body, 8)
	_footer.custom_minimum_size.y = 32.0
	_hint = _wide_label(_footer)
	_lock = UiStyle.button(_footer, "", func() -> void:
		Inventory.toggle_lock(_selected)
		_refresh())
	_break = UiStyle.button(_footer, "", dismantle_selected)
	_action = UiStyle.button(_footer, "", act_on_selected)
	_clean_bar = UiStyle.row(body, 8)
	_clean_bar.custom_minimum_size.y = 32.0
	UiStyle.label(_clean_bar, "Até:", UiStyle.DIM, 14)
	_clean_rarity = UiStyle.button(_clean_bar, "", pick_leftovers)
	_clean_rarity.tooltip_text = "Marca de uma vez as sobras até esta raridade. Únicos, refinados e protegidos ficam de fora"
	_clean_rarity.custom_minimum_size.x = 116.0
	_clean_text = _wide_label(_clean_bar)
	_clean_break = UiStyle.button(_clean_bar, "", clean.bind(true))
	_clean_sell = UiStyle.button(_clean_bar, "", clean.bind(false))


func _wide_label(parent: Node) -> Label:
	var label := UiStyle.label(parent, "", UiStyle.DIM, 14)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return label


func _cell_grid(parent: Node, columns: int) -> GridContainer:
	var grid := UiStyle.grid(parent, columns)
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	return grid


func _spacer(parent: Node) -> void:
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(gap)


func _sort(list: Array[Dictionary]) -> void:
	Inventory.sort(list)
	_refresh()


func _refresh() -> void:
	_asked = null
	UiStyle.clear(_doll_slots)
	for slot: String in DOLL:
		var node := _create_slot(Inventory.equipped.get(slot, {}), slot, 60.0)
		node.position = DOLL[slot]
		node.accepts = func(item: Dictionary) -> bool:
			return not Inventory.is_equipped(item) and Inventory.slot_of(item) == ItemStats.slot_type(slot) and ItemStats.equip_problem(item, _combat.level) == ""
		node.item_dropped.connect(func(item: Dictionary) -> void: drop_on_hero.call_deferred(item, slot))
		_doll_slots.add_child(node)
	# O boneco só é refeito quando o equipamento muda.
	var shown := Inventory.shown()
	var equipment := "%s %s" % [PlayerSession.class_id, shown]
	if equipment != _shown_equipment:
		_shown_equipment = equipment
		_hero.show_hero(PlayerSession.class_id, shown)
	if _dressing:
		_fill_looks()
	else:
		_fill_cells(_bag_grid, Inventory.items, COLUMNS, ROWS)
	if _with_stash:
		_fill_cells(_stash_grid, Inventory.stash, STASH_COLUMNS, STASH_ROWS)
	if not _dressing:
		_bag_title.text = "Mochila (%d)" % Inventory.items.size()
	_gold.text = "%d" % Inventory.gold
	_refresh_stats()
	_refresh_footer()


## Quadros da mochila ou do baú. Sempre sobra ao menos uma linha vazia, então nada deixa de caber.
func _fill_cells(grid: GridContainer, list: Array[Dictionary], columns: int, rows: int) -> void:
	Inventory.arrange(list)
	UiStyle.clear(grid)
	var by_cell := {}
	var last := 0
	for item in list:
		by_cell[item["cell"]] = item
		last = maxi(last, item["cell"])
	var picked: Array[Dictionary] = []
	if _cleaning and grid == _bag_grid:
		picked = _picked
	for cell in maxi(rows, last / columns + 2) * columns:
		var node := _create_slot(by_cell.get(cell, {}), "", CELL)
		node.marked = picked.any(func(item: Dictionary) -> bool: return is_same(item, node.item))
		node.accepts = func(item: Dictionary) -> bool: return Inventory.slot_of(item) != "pet"
		node.item_dropped.connect(func(item: Dictionary) -> void: drop_in_list.call_deferred(item, list, cell))
		grid.add_child(node)


## A coleção da classe, lugar por lugar. As peças que faltam aparecem na sombra.
func _fill_looks() -> void:
	UiStyle.clear(_bag_grid)
	var known := 0
	var total := 0
	for place in Inventory.LOOK_PLACES:
		for base in Inventory.looks_for(place):
			var node := ItemSlot.create(Inventory.make_item(base, base["rarity"]), "", CELL)
			node.unknown = not base["id"] in Inventory.looks
			node.selected = Inventory.outfit.get(place, "") == base["id"]
			node.tooltip_text = "%s: %s%s" % [ItemStats.SLOT_NAMES[place], base["name"], "\nDesmonte esta peça para guardar o visual dela" if node.unknown else ""]
			if not node.unknown:
				node.pressed.connect(wear_look.bind(place, base["id"]), CONNECT_DEFERRED)
				known += 1
			total += 1
			_bag_grid.add_child(node)
	_bag_title.text = "Aparências (%d de %d)" % [known, total]


func _say(text: String, color := UiStyle.DIM) -> void:
	_hint.text = text
	_hint.add_theme_color_override("font_color", color)


func _create_slot(item: Dictionary, slot: String, side: float) -> ItemSlot:
	var node := ItemSlot.create(item, slot, side)
	if item.is_empty():
		return node
	node.can_drag = Inventory.slot_of(item) != "pet"
	node.player_level = _combat.level
	node.usable = Inventory.is_equipped(item) or ItemStats.equip_problem(item, _combat.level) == ""
	node.selected = is_same(item, _selected)
	node.gui_input.connect(_on_slot_input.bind(item))
	return node


## Escolhe ao soltar o botão, para não desfazer o quadro no meio de um arrasto.
func _on_slot_input(event: InputEvent, item: Dictionary) -> void:
	if event is not InputEventMouseButton:
		return
	if event.button_index == MOUSE_BUTTON_LEFT and event.double_click and not _selling and not _cleaning and not event.ctrl_pressed:
		_quick_move.call_deferred(item)
	elif event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and not get_viewport().gui_is_dragging():
		(pick if _cleaning or event.ctrl_pressed else select).call_deferred(item)
	elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		# A venda só pelo botão de baixo, para não vender sem querer.
		(pick if _cleaning else select if _selling else _quick_move).call_deferred(item)


func _quick_move(item: Dictionary) -> void:
	if _with_stash and not Inventory.is_equipped(item):
		drop_in_list(item, Inventory.items if _in_stash(item) else Inventory.stash, -1)
		return
	_selected = item
	act_on_selected()


func _refresh_stats() -> void:
	UiStyle.clear(_stats)
	UiStyle.label(_stats, PlayerSession.display_name(), UiStyle.GOLD, 17)
	UiStyle.label(_stats, "%s, nível %d" % [GameDatabase.get_class_by_id(PlayerSession.class_id)["name"], _combat.level], UiStyle.DIM, 13)
	var lines := {
		"attack": "Ataque: %d" % roundi(_combat.attack_power),
		"defense": "Defesa: %d" % roundi(_combat.health.defense),
		"health": "Vida: %d" % roundi(_combat.health.maximum),
		"crit_chance": "Crítico: %.1f%%" % ((CombatMath.CRITICAL_CHANCE + _combat.critical_chance) * 100.0),
		"crit_damage": "Dano crítico: x%.2f" % (CombatMath.CRITICAL_MULTIPLIER + _combat.critical_damage),
		"fury_gain": "Recurso: x%.2f" % _combat.fury_gain,
		"speed": "Velocidade: %.1f" % _combat.player.move_speed,
	}
	for stat: String in lines:
		ItemIcon.labeled(_stats, stat, lines[stat], UiStyle.TEXT, 14)
	var extras := ItemStats.worn()
	var row: HFlowContainer = null
	for stat in EXTRA_STATS:
		if extras.get(stat, 0.0) <= 0.0:
			continue
		if row == null:
			row = HFlowContainer.new()
			row.add_theme_constant_override("h_separation", 8)
			row.add_theme_constant_override("v_separation", -4)
			_stats.add_child(row)
		var badge: Control = ItemIcon.labeled(row, stat, "%d%%" % roundi(extras[stat] * 100.0), UiStyle.TEXT, 13).get_parent()
		badge.add_theme_constant_override("separation", 3)
		badge.tooltip_text = "%s: %s" % [ItemStats.STATS[stat][0], ItemStats.format(stat, extras[stat])]
	UiStyle.clear(_materials)
	ItemIcon.labeled(_materials, "potion", "%d/%d" % [Inventory.potions, Inventory.MAX_POTIONS], UiStyle.TEXT).get_parent().tooltip_text = "Poções. Os %d frascos do cinto enchem na vila, e um volta a cada %d monstros. As outras se compram ou se acham no chão" % [Inventory.BELT, Inventory.KILLS_PER_POTION]
	for material: Dictionary in GameDatabase.economy["materials"]:
		var count := Inventory.material_count(material["id"])
		if count > 0:
			ItemIcon.labeled(_materials, material["id"], str(count), Color(material["color_hex"])).get_parent().tooltip_text = material["name"]


func _refresh_footer() -> void:
	_footer.visible = not _cleaning
	_clean_bar.visible = _cleaning
	if _cleaning:
		_refresh_clean_bar()
		return
	var in_bag := not _selected.is_empty() and not Inventory.is_equipped(_selected) and not _in_stash(_selected)
	_lock.visible = in_bag
	_break.visible = in_bag and not _selling and not _selected.get("locked", false)
	if in_bag:
		_lock.text = "Liberar" if _selected.get("locked", false) else "Proteger"
		_break.text = "Desmontar (+%d)" % ItemStats.dust(_selected)
		_break.tooltip_text = "Vira %d de pó etéreo, usado na forja, e o visual da peça vai para a coleção" % ItemStats.dust(_selected)
	_action.visible = not _selected.is_empty() and not (Inventory.is_equipped(_selected) and Inventory.slot_of(_selected) == "pet")
	if _selected.is_empty():
		_say("Clique em um visual para usar e de novo para tirar. Os atributos não mudam." if _dressing else "Escolha um item para vender, ou use Vários." if _selling else "Botão direito passa entre a mochila e o baú." if _with_stash else "Arraste os itens. O botão direito equipa.")
		return
	var wearing := Inventory.is_equipped(_selected)
	var stored := _in_stash(_selected)
	var problem := "" if wearing or stored or _selling else ItemStats.equip_problem(_selected, _combat.level)
	_hint.text = ItemStats.full_name(_selected) + ("  (%s)" % problem if problem != "" else "")
	_hint.add_theme_color_override("font_color", ItemStats.color(_selected))
	_action.text = "Guardar na mochila" if wearing else "Vender por %d" % ItemStats.sell_price(_selected) if _selling else "Pegar" if stored else "Equipar"
	_action.disabled = problem != "" or (_selling and _selected.get("locked", false))


func _refresh_clean_bar() -> void:
	var list := _picked
	var rarity: Dictionary = GameDatabase.rarities[maxi(_clean_rank, 0)]
	_clean_rarity.text = rarity["label"] if _clean_rank >= 0 else "Nenhuma"
	_clean_rarity.add_theme_color_override("font_color", Color(rarity["color_hex"]) if _clean_rank >= 0 else UiStyle.DIM)
	var precious := list.filter(func(item: Dictionary) -> bool: return item["level"] > 0 or not ItemStats.unique_of(item).is_empty()).size()
	_clean_text.text = "Clique nos itens para marcar" if list.is_empty() else "%d %s%s" % [list.size(), "item" if list.size() == 1 else "itens", ", %d valioso%s" % [precious, "" if precious == 1 else "s"] if precious > 0 else ""]
	_clean_text.add_theme_color_override("font_color", UiStyle.BAD if precious > 0 else UiStyle.DIM)
	_clean_break.text = "Desmontar (+%d pó)" % list.reduce(func(total: int, item: Dictionary) -> int: return total + ItemStats.dust(item), 0)
	_clean_sell.text = "Vender (+%d)" % list.reduce(func(total: int, item: Dictionary) -> int: return total + ItemStats.sell_price(item), 0)
	_clean_sell.visible = _selling
	_clean_break.disabled = list.is_empty()
	_clean_sell.disabled = list.is_empty()
