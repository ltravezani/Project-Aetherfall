class_name PauseMenu
extends MenuPanel
## Menu do Esc: salvar, gráficos, sons, jogo, controles, seleção de personagem e saída.
## No título, o mesmo menu aparece só com as opções.

const TITLE_SCENE := "res://scenes/ui/title_screen.tscn"
const PAGES := {
	"graphics": "Gráficos", "sound": "Sons", "inventory": "Jogo", "screen": "Tela", "controls": "Controles",
}
const CONTROLS := [
	["WASD ou botão direito", "Mover"], ["Clique esquerdo", "Atacar"], ["1 a 7", "Usar o que está na barra"],
	["Espaço", "Esquivar"], ["E", "Falar e abrir"], ["I", "Inventário"], ["K", "Habilidades"], ["C", "Personagem"], ["Q", "Missões"],
	["M", "Mapa"], ["X", "Montar e descer"], ["T", "Voltar à cidade mais próxima"], ["Alt + 1 a 9", "Ir até a missão"], ["Roda do mouse", "Aproximar a câmera"], ["Enter", "Escrever no chat"], ["F10", "Trocar a qualidade gráfica"],
]
## Raridade mínima dos equipamentos que aparecem no chão ou que a Luma busca.
const FILTERS := [["Todos", 0], ["Mágico", 1], ["Raro", 2], ["Excelente", 3]]

## Ligue antes de pôr na árvore.
var at_title := false
var page := ""

var _tabs: Dictionary[String, Button] = {}
var _page_box: VBoxContainer
var _status: Label
var _save: Button
var _leave: Button


func open() -> void:
	_title.text = "Opções" if at_title else "Menu"
	_frame.emblem = "menu"
	if not at_title:
		_save.disabled = not SaveGame.active
		_status.text = "" if SaveGame.active else "Mapa aberto direto: esta partida não é salva."
	show_page("graphics" if page == "" else page)
	_show_menu()


func _build() -> void:
	var body := UiStyle.row(_content, 18)
	var side := UiStyle.column(body, 7)
	side.custom_minimum_size.x = 232.0
	if not at_title:
		_menu_button(side, "play", "Continuar", close)
		_save = _menu_button(side, "save", "Salvar jogo", _save_now)
	for id: String in PAGES:
		_tabs[id] = _menu_button(side, id, PAGES[id], show_page.bind(id))
		_tabs[id].toggle_mode = true
	if not at_title:
		_leave = _menu_button(side, "character", "Trocar personagem", _go_to_title.bind(true))
		_menu_button(side, "title", "Tela de título", _go_to_title.bind(false))
		_menu_button(side, "exit", "Sair do jogo", _quit)
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UiStyle.box(Color(0.105, 0.072, 0.2), SteamFrame.BRASS_DARK, 3, 16.0))
	sheet.custom_minimum_size = Vector2(440, 400)
	body.add_child(sheet)
	_page_box = UiStyle.column(sheet, 7)
	_status = UiStyle.label(_content, "", UiStyle.GOOD, 14)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _menu_button(parent: Node, icon: String, text: String, action: Callable) -> Button:
	var button := UiStyle.icon_button(parent, icon, text, action)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return button


func show_page(id: String) -> void:
	page = id
	for tab in _tabs:
		_tabs[tab].set_pressed_no_signal(tab == id)
	UiStyle.clear(_page_box)
	UiStyle.label(_page_box, PAGES[id], UiStyle.GOLD, 19)
	match id:
		"graphics":
			_add_choice("Qualidade (F10)", [["Leve", 0], ["Alta", 1]], GraphicsQuality.profile, func(value: int) -> void:
				GraphicsQuality.set_profile(value)
				show_page.call_deferred("graphics"))
			_add_option("Resolução do 3D", "scale", [["50%", 0.5], ["70%", 0.7], ["85%", 0.85], ["100%", 1.0]])
			_add_switch("Resolução automática", "auto_scale")
			_add_option("Sombras", "shadows", [["Sem", 0], ["Simples", 1], ["Completas", 2]])
			_add_option("Serrilhado", "msaa", [["Sem filtro", 0], ["2x", 1], ["4x", 2]])
			_add_option("Limite de quadros", "fps_limit", [["Sem", 0], ["30", 30], ["60", 60], ["120", 120]])
			_add_switch("Brilho das luzes", "glow")
			_add_switch("Contorno nos personagens", "outline")
			_add_switch("Tela cheia", "fullscreen")
			_add_switch("Sincronizar com a tela", "vsync")
		"sound":
			add_volume(_page_box, "Geral", GameAudio.MASTER_BUS)
			add_volume(_page_box, "Música", GameAudio.MUSIC_BUS)
			add_volume(_page_box, "Efeitos", GameAudio.EFFECTS_BUS)
		"inventory":
			_add_switch("Skills miram no mais próximo", "auto_aim")
			_add_switch("Montar nas viagens longas", "auto_mount")
			_add_switch("Números de dano", "numbers")
			_add_switch("Tremor da câmera", "shake")
			_add_switch("Pausa nos golpes fortes", "hit_pause")
			_add_switch("Efeitos de clima", "weather")
			_add_switch("Mostrar quadros por segundo", "show_fps")
			_add_option("Itens no chão", "loot_filter", FILTERS)
			_add_option("Luma busca", "luma_filter", FILTERS)
		"screen":
			_add_option("Tamanho da interface", "ui_size", [["Pequeno", 0], ["Médio", 1], ["Grande", 2]])
			_add_option("Ponteiro do mouse", "pointer", GamePointer.STYLES)
			_add_option("Tamanho do ponteiro", "pointer_size", [["Pequeno", 0], ["Médio", 1], ["Grande", 2]])
			_add_option("Cor do ponteiro", "pointer_color", GamePointer.COLOR_NAMES)
			_add_pointer_sample()
			_add_option("Retrato e ouro", "portrait_side", [["À esquerda", "left"], ["À direita", "right"]])
			_add_option("Chat", "chat_side", [["À esquerda", "left"], ["À direita", "right"]])
			_add_option("Letra do chat", "chat_text", [["Pequena", 0], ["Média", 1], ["Grande", 2]])
			_add_switch("Missões abertas na tela", "quests_open")
		"controls":
			var lines := UiStyle.column(_page_box, 1)
			for pair: Array in CONTROLS:
				var row := UiStyle.row(lines, 12)
				UiStyle.label(row, pair[0], UiStyle.GOLD, 15).custom_minimum_size.x = 215.0
				UiStyle.label(row, pair[1], UiStyle.TEXT, 15)


## Mostra o ponteiro escolhido em repouso, sobre um inimigo e sobre alguém para conversar.
func _add_pointer_sample() -> void:
	var sample := Control.new()
	sample.custom_minimum_size = Vector2(0, 46)
	sample.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sample.draw.connect(func() -> void:
		if GraphicsQuality.options["pointer"] == "sistema":
			return
		var modes: Array[String] = ["", "attack", "talk"]
		for i in modes.size():
			sample.draw_set_transform(Vector2(sample.size.x / 2.0 + (i - 1) * 90.0 - 12.0, 8.0), 0.0, Vector2.ONE * 1.15)
			GamePointer.draw_pointer(sample, GraphicsQuality.options["pointer"], GraphicsQuality.options["pointer_color"], modes[i]))
	_page_box.add_child(sample)


## Fileira de botões em que só um fica apertado.
func _add_choice(text: String, choices: Array, current: Variant, apply: Callable) -> void:
	var row := UiStyle.row(_page_box, 4)
	UiStyle.label(row, text, UiStyle.TEXT, 15).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var group := ButtonGroup.new()
	for choice: Array in choices:
		var button := UiStyle.button(row, choice[0], func() -> void: apply.call(choice[1]))
		button.toggle_mode = true
		button.button_group = group
		button.add_theme_font_size_override("font_size", UiStyle.font_size(14))
		button.set_pressed_no_signal(choice[1] == current)


func _add_option(text: String, key: String, choices: Array) -> void:
	_add_choice(text, choices, GraphicsQuality.options[key], func(value: Variant) -> void:
		GraphicsQuality.set_option(key, value)
		show_page.call_deferred(page))


func _add_switch(text: String, key: String) -> void:
	_add_option(text, key, [["Não", false], ["Sim", true]])


static func add_volume(parent: Node, text: String, bus: String) -> HSlider:
	var row := UiStyle.row(parent, 14)
	UiStyle.label(row, text).custom_minimum_size.x = 90.0
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = GameAudio.volumes[bus]
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var amount := UiStyle.label(row, "%d%%" % roundi(slider.value * 100.0), UiStyle.DIM, 15)
	amount.custom_minimum_size.x = 48.0
	slider.value_changed.connect(func(value: float) -> void:
		GameAudio.set_volume(bus, value)
		amount.text = "%d%%" % roundi(value * 100.0))
	slider.drag_ended.connect(func(_changed: bool) -> void:
		GameAudio.save_volumes()
		if bus != GameAudio.MUSIC_BUS:
			Sfx.play_ui("pickup", slider))
	row.add_child(slider)
	row.move_child(slider, 1)
	return slider


func _save_now() -> void:
	var done := SaveGame.save()
	_status.text = "Jogo salvo." if done else "Não foi possível salvar."
	_status.add_theme_color_override("font_color", UiStyle.GOOD if done else UiStyle.BAD)


func _go_to_title(choose_character: bool) -> void:
	if not _save_before_leaving():
		return
	SaveGame.active = false
	TitleScreen.start_on_characters = choose_character
	close()
	get_tree().change_scene_to_file(TITLE_SCENE)


func _quit() -> void:
	if _save_before_leaving():
		get_tree().quit()


## Uma partida que não pôde ser salva não é abandonada em silêncio.
func _save_before_leaving() -> bool:
	if not SaveGame.active or SaveGame.save():
		return true
	_status.text = "Não foi possível salvar. O jogo continua aberto."
	_status.add_theme_color_override("font_color", UiStyle.BAD)
	return false
