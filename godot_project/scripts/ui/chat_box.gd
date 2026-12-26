class_name ChatBox
extends PanelContainer
## Caixa de mensagens: diálogos, avisos e itens recolhidos, com abas, ajustes e um campo para escrever.
## O histórico fica em PlayerSession, para continuar de um mapa para o outro.

## O jogador escreveu algo e apertou Enviar.
signal said(text: String)
signal typing_changed(typing: bool)

enum Kind { DIALOGUE, NOTICE, ITEM }

const WIDTH := 400.0
const TABS := [["Tudo", -1], ["Diálogos", Kind.DIALOGUE], ["Avisos", Kind.NOTICE], ["Itens", Kind.ITEM]]
const TEXT_SIZES: Array[int] = [14, 16, 19]
const BACKS: Array[float] = [0.35, 0.62, 0.86]
const SPEAKER := "#7cc8ff"
const HERO := "#f5bf4d"
const NOTICE := "#f0913f"
const ITEM := "#9fd36b"
const MAX_LINES := 150
## O mesmo aviso repetido neste intervalo aparece uma vez só, em milissegundos.
const REPEAT_TIME := 2500

var log_text := RichTextLabel.new()
var entry := LineEdit.new()
var is_typing := false

var _tab := -1
var _tabs: Array[Button] = []
var _body: VBoxContainer
var _pages: Control
var _settings: VBoxContainer
var _toggle: Button
var _back: StyleBoxFlat
var _last_notice := ""
var _last_time := 0


func _init() -> void:
	theme = UiStyle.theme()
	custom_minimum_size.x = WIDTH
	mouse_filter = Control.MOUSE_FILTER_STOP
	_back = UiStyle.box(Color(0.045, 0.04, 0.05, 0.62), Color(SteamFrame.BRASS, 0.75), 4, 8.0)
	_back.set_border_width_all(1)
	add_theme_stylebox_override("panel", _back)
	var column := UiStyle.column(self, 5)
	var header := UiStyle.row(column, 2)
	for i in TABS.size():
		var button := _flat_button(header, TABS[i][0], show_tab.bind(i))
		button.toggle_mode = true
		_tabs.append(button)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(gap)
	var gear := _flat_button(header, "", _toggle_settings)
	gear.tooltip_text = "Ajustes do chat"
	gear.custom_minimum_size = Vector2(26, 26)
	gear.draw.connect(func() -> void:
		var color := SteamFrame.BRASS_LIGHT if gear.is_hovered() or _settings.visible else SteamFrame.BRASS
		SteamFrame.gear(gear, gear.size / 2.0, 9.0, 9, color)
		gear.draw_circle(gear.size / 2.0, 3.2, Color("#1a1413"), true, -1.0, true))
	_toggle = _flat_button(header, "–", func() -> void: GraphicsQuality.set_option("chat_open", not GraphicsQuality.options["chat_open"]))
	_toggle.custom_minimum_size.x = 26.0
	_body = UiStyle.column(column, 5)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pages = MarginContainer.new()
	_pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pages.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(_pages)
	log_text.bbcode_enabled = true
	log_text.scroll_following = true
	log_text.custom_minimum_size.y = 60.0
	log_text.add_theme_color_override("default_color", UiStyle.TEXT)
	log_text.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 0.9))
	log_text.add_theme_constant_override("outline_size", 4)
	log_text.add_theme_constant_override("line_separation", 1)
	_pages.add_child(log_text)
	_settings = UiStyle.column(_pages, 5)
	_settings.hide()
	var row := UiStyle.row(_body, 5)
	entry.placeholder_text = "Digite..."
	entry.max_length = 140
	entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entry.add_theme_font_size_override("font_size", UiStyle.font_size(14))
	entry.focus_mode = Control.FOCUS_CLICK
	entry.text_submitted.connect(func(_text: String) -> void: send())
	entry.focus_entered.connect(_set_typing.bind(true))
	entry.focus_exited.connect(_set_typing.bind(false))
	entry.gui_input.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed("ui_cancel"):
			entry.accept_event()
			entry.release_focus())
	for state: String in ["normal", "focus"]:
		var field: StyleBoxFlat = UiStyle.theme().get_stylebox(state, "LineEdit").duplicate()
		field.content_margin_top = 2.0
		field.content_margin_bottom = 2.0
		field.set_border_width_all(1)
		entry.add_theme_stylebox_override(state, field)
	row.add_child(entry)
	var send_button := UiStyle.button(row, "Enviar", send)
	send_button.focus_mode = Control.FOCUS_NONE
	send_button.add_theme_font_size_override("font_size", UiStyle.font_size(14))
	for state: String in ["normal", "hover", "pressed"]:
		var plate := UiStyle.box(Color({"normal": "#1f5c86", "hover": "#2a78ad", "pressed": "#174563"}[state]), Color("#7cc8ff", 0.7), 3, 2.0)
		plate.set_border_width_all(1)
		plate.content_margin_left = 12.0
		plate.content_margin_right = 12.0
		send_button.add_theme_stylebox_override(state, plate)


func _ready() -> void:
	GraphicsQuality.options_changed.connect(_on_options_changed)
	_on_options_changed()
	show_tab(0)


## Uma fala, de um NPC ou do próprio herói.
func add_dialogue(who: String, text: String, is_hero := false) -> void:
	_add(Kind.DIALOGUE, "[color=%s]%s:[/color] %s" % [HERO if is_hero else SPEAKER, _plain(who), _plain(text.replace("\n", " "))])


func add_notice(text: String, color := UiStyle.TEXT) -> void:
	var now := Time.get_ticks_msec()
	if text == _last_notice and now - _last_time < REPEAT_TIME:
		return
	_last_notice = text
	_last_time = now
	_add(Kind.NOTICE, "[color=%s]Aviso:[/color] [color=#%s]%s[/color]" % [NOTICE, color.to_html(false), _plain(text.replace("\n", ": "))])


func add_item(text: String, color: Color) -> void:
	_add(Kind.ITEM, "[color=%s]Item:[/color] [color=#%s]+ %s[/color]" % [ITEM, color.to_html(false), _plain(text)])


func show_tab(index: int) -> void:
	_tab = TABS[index][1]
	for i in _tabs.size():
		_tabs[i].set_pressed_no_signal(i == index)
	_settings.hide()
	log_text.show()
	log_text.clear()
	for line: Array in PlayerSession.chat:
		if _tab < 0 or line[0] == _tab:
			log_text.append_text(line[1] + "\n")


func send() -> void:
	var text := entry.text.strip_edges()
	entry.clear()
	entry.release_focus()
	if text != "":
		said.emit(text)


func _add(kind: Kind, line: String) -> void:
	PlayerSession.chat.append([kind, line])
	if PlayerSession.chat.size() > MAX_LINES:
		PlayerSession.chat.pop_front()
	if _tab < 0 or kind == _tab:
		log_text.append_text(line + "\n")
		if log_text.get_paragraph_count() > MAX_LINES + 1:
			log_text.remove_paragraph(0)


static func _plain(text: String) -> String:
	return text.replace("[", "[lb]")


func _set_typing(value: bool) -> void:
	is_typing = value
	typing_changed.emit(value)


## Um clique fora da caixa devolve o teclado ao jogo.
func _input(event: InputEvent) -> void:
	if is_typing and event is InputEventMouseButton and event.pressed and not get_global_rect().has_point(event.position):
		entry.release_focus()


## Enter abre o campo de escrita.
func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and (event as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER] and is_visible_in_tree() and not get_tree().paused:
		get_viewport().set_input_as_handled()
		if not _body.visible:
			GraphicsQuality.set_option("chat_open", true)
		entry.grab_focus()


func _toggle_settings() -> void:
	if not _body.visible:
		GraphicsQuality.set_option("chat_open", true)
	var opening := not _settings.visible
	UiStyle.clear(_settings)
	_settings.visible = opening
	log_text.visible = not opening
	if opening:
		_add_choice("Lado da tela", "chat_side", [["Esquerda", "left"], ["Direita", "right"]])
		_add_choice("Letra", "chat_text", [["Pequena", 0], ["Média", 1], ["Grande", 2]])
		_add_choice("Fundo", "chat_back", [["Leve", 0], ["Médio", 1], ["Forte", 2]])


func _add_choice(text: String, key: String, choices: Array) -> void:
	var row := UiStyle.row(_settings, 4)
	UiStyle.label(row, text, UiStyle.TEXT, 13).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var group := ButtonGroup.new()
	for choice: Array in choices:
		var button := UiStyle.button(row, choice[0], func() -> void: GraphicsQuality.set_option(key, choice[1]))
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", UiStyle.font_size(12))
		button.set_pressed_no_signal(GraphicsQuality.options[key] == choice[1])


func _on_options_changed() -> void:
	var open: bool = GraphicsQuality.options["chat_open"]
	_body.visible = open
	_toggle.text = "–" if open else "+"
	_back.bg_color.a = BACKS[clampi(GraphicsQuality.options["chat_back"], 0, 2)]
	log_text.add_theme_font_size_override("normal_font_size", UiStyle.font_size(TEXT_SIZES[clampi(GraphicsQuality.options["chat_text"], 0, 2)]))


## Aba sem chapa, com um traço embaixo da que está aberta.
func _flat_button(parent: Node, text: String, action: Callable) -> Button:
	var button := UiStyle.button(parent, text, action)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", UiStyle.font_size(13))
	button.add_theme_color_override("font_color", UiStyle.DIM)
	button.add_theme_color_override("font_hover_color", UiStyle.TEXT)
	button.add_theme_color_override("font_pressed_color", UiStyle.GOLD)
	button.add_theme_color_override("font_hover_pressed_color", UiStyle.GOLD)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var plate := UiStyle.box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 3.0)
		plate.content_margin_left = 7.0
		plate.content_margin_right = 7.0
		if state.contains("pressed"):
			plate.border_width_bottom = 2
			plate.border_color = UiStyle.GOLD
		button.add_theme_stylebox_override(state, plate)
	return button
