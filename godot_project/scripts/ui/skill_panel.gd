class_name SkillPanel
extends MenuPanel
## Livro de habilidades (tecla K): suba o nível das habilidades com pontos e arraste-as para os espaços 1 a 6 da barra.

var _combat: PlayerCombat
var _list: VBoxContainer
var _bar: HBoxContainer
var _points: Label
var _reset: Button
## Os espaços da barra, na ordem das teclas.
var slots: Array[HotbarSlot] = []


func setup(combat: PlayerCombat) -> void:
	_combat = combat
	toggle_action = "skills"


func open() -> void:
	_title.text = "Habilidades"
	_frame.emblem = PlayerSession.class_id
	_refresh()
	_show_menu()


func _build() -> void:
	var header := UiStyle.row(_content, 10)
	_points = UiStyle.label(header, "", UiStyle.GOLD, 16)
	_points.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reset = UiStyle.button(header, "", func() -> void:
		if HeroProgress.reset_group("skills", _combat.level):
			Sfx.play_ui("anvil", self, -14.0)
		_refresh.call_deferred())
	_list = UiStyle.column(_content, 5)
	_list.custom_minimum_size.x = 880.0
	_bar = UiStyle.row(_content, 12)
	_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	UiStyle.label(_content, "Arraste para um espaço ou dê dois cliques. O botão direito esvazia um espaço.", UiStyle.DIM, 14).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _refresh() -> void:
	UiStyle.clear(_list)
	var free := HeroProgress.free_skill_points(_combat.level)
	_points.text = "Pontos de habilidade: %d" % free if free > 0 else "Pontos de habilidade: 0  (ganhe 1 a cada 2 níveis)"
	_points.add_theme_color_override("font_color", UiStyle.GOLD if free > 0 else UiStyle.DIM)
	var cost := HeroProgress.reset_cost("skills", _combat.level)
	_reset.text = "Refazer (%s)" % ("grátis" if cost == 0 else "%d de ouro" % cost)
	_reset.disabled = HeroProgress.ranks.is_empty() or Inventory.gold < cost
	for skill in _combat.skills:
		var words := _add_entry(skill["id"], skill["name"], "%s: %d     Recarga: %.1f s%s" % [_combat.resource_name(), skill["cost"], skill["cooldown"], "     Dano: %d%%" % roundi(skill["power_ratio"] * 100.0) if skill["power_ratio"] > 0.0 else ""], skill["note"])
		_add_ranks(words, skill, free)
	_add_entry("potion", "Poção de vida", "%d de %d" % [Inventory.potions, Inventory.MAX_POTIONS], "Recupera %d%% da vida. A vila enche o cinto, e um frasco volta a cada %d monstros" % [roundi(PlayerCombat.POTION_HEAL_RATIO * 100.0), Inventory.KILLS_PER_POTION])
	UiStyle.clear(_bar)
	slots.clear()
	for i in PlayerSession.hotbar.size():
		var slot := HotbarSlot.for_action(PlayerSession.hotbar[i], str(i + 1))
		slot.can_drag = true
		slot.accepts_drop = true
		slot.dropped.connect(assign.bind(i))
		slot.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
				assign.call_deferred("", i))
		_bar.add_child(slot)
		slots.append(slot)


func assign(action: String, slot: int) -> void:
	PlayerSession.assign_slot(slot, action)
	Sfx.play_ui("pickup", self, -8.0)
	_refresh()


func _add_entry(action: String, title: String, facts: String, note: String) -> VBoxContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiStyle.box(Color(0.14, 0.11, 0.095), SteamFrame.BRASS_DARK, 3, 6.0))
	_list.add_child(card)
	var row := UiStyle.row(card, 14)
	var icon := HotbarSlot.for_action(action, "")
	icon.can_drag = true
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.double_click and event.button_index == MOUSE_BUTTON_LEFT:
			var free := PlayerSession.hotbar.find("")
			if free >= 0 and not action in PlayerSession.hotbar:
				assign.call_deferred(action, free))
	row.add_child(icon)
	var words := UiStyle.column(row, 1)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var heading := UiStyle.row(words, 12)
	UiStyle.label(heading, title, UiStyle.GOLD, 17)
	UiStyle.label(heading, facts, UiStyle.DIM, 13)
	UiStyle.label(words, note, UiStyle.TEXT, 14, true)
	return words


## Nível da skill, o marco do nível 5 e o botão de subir.
func _add_ranks(words: VBoxContainer, skill: Dictionary, free: int) -> void:
	var rules: Dictionary = GameDatabase.progression["skills"]
	var info: Dictionary = rules["list"][skill["id"]]
	var most := int(rules["max_rank"])
	UiStyle.label(words, "Nível %d: %s" % [int(rules["milestone_rank"]), info["milestone"]], UiStyle.GOOD if skill["has_milestone"] else UiStyle.DIM, 13, true)
	var side := UiStyle.column(words.get_parent(), 3)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	var rank := UiStyle.label(side, "Nível %d/%d" % [skill["rank"], most], UiStyle.GOLD, 15)
	rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var button := UiStyle.button(side, "Subir", func() -> void:
		if HeroProgress.raise_skill(skill["id"], _combat.level):
			Sfx.play_ui("level_up", self, -16.0)
		_refresh.call_deferred())
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = free < 1 or skill["rank"] >= most
	button.tooltip_text = info.get("growth", "+%d%% de dano por nível" % roundi(rules["damage_per_rank"] * 100.0)) + ". No nível %d, 10%% menos recarga." % most
