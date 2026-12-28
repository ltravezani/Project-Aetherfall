class_name TitleScreen
extends Control
## Tela de título: continuar, criar ou escolher um personagem, opções e sair.

## O menu do jogo liga isto para voltar direto à seleção de personagem.
static var start_on_characters := false

var continue_button: Button
var new_button: Button
var class_panel: ClassPanel
var characters: CharacterPanel

var _center: CenterContainer
var _column: VBoxContainer
var _options := PauseMenu.new()


func _ready() -> void:
	theme = UiStyle.theme()
	GameAudio.play_music("valen")
	add_child(TitleMotes.new())
	_center = CenterContainer.new()
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_center)
	_column = UiStyle.column(_center, 12)
	_column.custom_minimum_size.x = 380.0
	for line: Array in [["AETHERFALL", UiStyle.GOLD, 58], ["Crônicas de Valen", UiStyle.TEXT, 24]]:
		var label := UiStyle.label(_column, line[0], line[1], line[2])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.1))
		label.add_theme_constant_override("outline_size", 12)
	var gap := Control.new()
	gap.custom_minimum_size.y = 24.0
	_column.add_child(gap)
	var has_save := SaveGame.has_save()
	if has_save:
		continue_button = UiStyle.icon_button(_column, "play", "Continuar (%s)" % SaveGame.summary(), SaveGame.continue_game)
		UiStyle.icon_button(_column, "character", "Personagens", show_characters)
	new_button = UiStyle.icon_button(_column, "skills", "Novo personagem", _on_new_pressed)
	_options.at_title = true
	add_child(_options)
	UiStyle.icon_button(_column, "menu", "Opções", _options.open)
	UiStyle.icon_button(_column, "exit", "Sair", get_tree().quit)
	if start_on_characters and has_save:
		show_characters()
	else:
		(continue_button if has_save else new_button).grab_focus()
	start_on_characters = false


## Um personagem novo ocupa um lugar vazio; os outros nunca são tocados.
func _on_new_pressed() -> void:
	var slot := SaveGame.free_slot()
	if slot < 0:
		show_characters()
		characters.show_message("Não há lugar livre. Apague um personagem para criar outro.")
		return
	_close_characters()
	_column.hide()
	class_panel = ClassPanel.new()
	_center.add_child(class_panel)
	class_panel.chosen.connect(func(class_id: String) -> void: SaveGame.new_game(class_id, class_panel.name_edit.text.strip_edges(), slot))
	class_panel.canceled.connect(func() -> void:
		class_panel.queue_free()
		class_panel = null
		_column.show()
		new_button.grab_focus())
	class_panel.start_button.grab_focus()


func show_characters() -> void:
	_close_characters()
	_column.hide()
	characters = CharacterPanel.new()
	_center.add_child(characters)
	characters.create_requested.connect(_on_new_pressed)
	# Depois de apagar alguém, os botões do título podem ter mudado.
	characters.canceled.connect(func() -> void: get_tree().reload_current_scene())


func _close_characters() -> void:
	if characters != null:
		characters.queue_free()
		characters = null
