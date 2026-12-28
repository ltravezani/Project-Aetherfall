class_name SkillPanel
extends MenuPanel
## Livro de habilidades (tecla K): suba o nível das habilidades com pontos e arraste-as para os espaços 1 a 7 da barra.

var _combat: PlayerCombat
var _list: GridContainer
var _bar: HBoxContainer
var _points: Label
var _reset: Button
var _hint: Label
## Os espaços da barra, na ordem das teclas.
var slots: Array[HotbarSlot] = []


func setup(combat: PlayerCombat) -> void:
	_combat = combat
	toggle_action = "skills"
	get_viewport().size_changed.connect(func() -> void:
		if is_open():
			_refresh())


func open() -> void:
	_title.text = "Habilidades"
	_frame.emblem = PlayerSession.class_id
	_refresh()
	_show_menu()


func _build() -> void:
	var header := UiStyle.row(_content, 10)
	_points = UiStyle.label(header, "", UiStyle.GOLD, 16)
	_points.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint = UiStyle.label(header, "Arraste para um espaço ou dê dois cliques. O botão direito esvazia.", UiStyle.DIM, 13, true)
	_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# Com uma fonte mais larga a dica quebra a linha em vez de alargar a janela.
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.size_flags_stretch_ratio = 1.6
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_reset = UiStyle.button(header, "", func() -> void:
		if HeroProgress.reset_group("skills", _combat.level):
			Sfx.play_ui("anvil", self, -14.0)
		_refresh.call_deferred())
	_list = UiStyle.grid(_content, 2)
	_bar = UiStyle.row(_content, 12)
	_bar.alignment = BoxContainer.ALIGNMENT_CENTER


func _refresh() -> void:
	UiStyle.clear(_list)
	# Em janela estreita (o jogo dividindo a tela com outro programa), os cartões ficam em uma coluna só.
	_list.columns = 2 if get_viewport().get_visible_rect().size.x >= 1120.0 else 1
	_hint.visible = _list.columns == 2
	var free := HeroProgress.free_skill_points(_combat.level)
	_points.text = "Pontos de habilidade: %d" % free if free > 0 else "Pontos de habilidade: 0  (ganhe 1 a cada 2 níveis)"
	_points.add_theme_color_override("font_color", UiStyle.GOLD if free > 0 else UiStyle.DIM)
	var cost := HeroProgress.reset_cost("skills", _combat.level)
	_reset.text = "Refazer (%s)" % ("grátis" if cost == 0 else "%d de ouro" % cost)
	_reset.disabled = HeroProgress.ranks.is_empty() or Inventory.gold < cost
	for skill in _combat.skills:
		var words := _add_entry(skill["id"], skill["name"], "%s: %d    Recarga: %.1f s%s" % [_combat.resource_name(), skill["cost"], skill["cooldown"], "    Dano: %d%%" % roundi(skill["power_ratio"] * 100.0) if skill["power_ratio"] > 0.0 else ""], skill["note"])
		_add_ranks(words, skill, free)
	_add_passive()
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
	card.add_theme_stylebox_override("panel", UiStyle.box(Color(0.115, 0.08, 0.215), SteamFrame.BRASS_DARK, 3, 6.0))
	card.custom_minimum_size.x = 527.0 if _list.columns == 2 else 850.0
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(card)
	var row := UiStyle.row(card, 10)
	var is_passive: bool = action == _combat.passive.data["kind"]
	var icon := HotbarSlot.create(action, "", PassiveBadge.COLOR if _combat.passive.is_open() else HotbarSlot.DIMMED, "") if is_passive else HotbarSlot.for_action(action, "")
	icon.can_drag = not is_passive
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.double_click and event.button_index == MOUSE_BUTTON_LEFT and not is_passive:
			var free := PlayerSession.hotbar.find("")
			if free >= 0 and not action in PlayerSession.hotbar:
				assign.call_deferred(action, free))
	row.add_child(icon)
	var words := UiStyle.column(row, 1)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyle.label(words, title, UiStyle.GOLD, 17)
	UiStyle.label(words, facts, UiStyle.DIM, 13)
	UiStyle.label(words, note, UiStyle.TEXT, 14, true)
	return words


## A passiva não vai para a barra nem gasta pontos: cresce com o nível do herói.
func _add_passive() -> void:
	var passive := _combat.passive.data
	var grade := ClassPassive.grade_at(passive, _combat.level)
	var next := ClassPassive.next_level(passive, _combat.level)
	var steps := PackedStringArray()
	for needed: float in passive["levels"]:
		steps.append(str(int(needed)))
	var when := "" if next == 0 else ". %s no nível %d" % ["Abre" if grade == 0 else "Cresce", next]
	_add_entry(passive["kind"], "%s %s" % [passive["name"], HeroPanel.ROMAN[grade] if grade > 0 else ""], "Passiva: cresce sozinha nos níveis %s" % ", ".join(steps), ClassPassive.note_at(passive, _combat.level) + when)


## Nível da skill, o marco do nível 5 e o botão de subir.
func _add_ranks(words: VBoxContainer, skill: Dictionary, free: int) -> void:
	var rules: Dictionary = GameDatabase.progression["skills"]
	var info: Dictionary = rules["list"][skill["id"]]
	var most := HeroProgress.rank_cap(_combat.level)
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
	button.tooltip_text = info.get("growth", "+%d%% de dano por nível" % roundi(rules["damage_per_rank"] * 100.0)) + ". No nível %d, 10%% menos recarga. Do nível %d do herói em diante, o limite sobe até %d." % [int(rules["final_rank"]), int(rules["high_rank_level"]), int(rules["max_rank"])]
