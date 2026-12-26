class_name MenuPanel
extends CanvasLayer
## Base dos menus de tela cheia: escurece o fundo, pausa o jogo e fecha com Esc ou com a própria tecla.

signal opened
signal closed

## Ação que também fecha o menu, como "inventory".
var toggle_action := ""

## Coluna onde cada menu monta o seu conteúdo.
var _content: VBoxContainer
var _title: Label
var _frame: SteamFrame


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.04, 0.08, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.theme = UiStyle.theme()
	add_child(center)
	_frame = SteamFrame.new()
	center.add_child(_frame)
	_content = UiStyle.column(_frame, 10)
	var header := UiStyle.row(_content)
	_title = UiStyle.label(header, "", UiStyle.GOLD, 22)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_close_button())
	_build()
	hide()


func _close_button() -> Button:
	var button := RoundButton.create("close", "Fechar (Esc)")
	button.pressed.connect(close)
	return button


func is_open() -> bool:
	return visible


func close() -> void:
	if not visible:
		return
	hide()
	get_tree().paused = false
	closed.emit()


func _show_menu() -> void:
	get_tree().paused = true
	show()
	opened.emit()


## Cada menu cria aqui os seus controles.
func _build() -> void:
	pass


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if GameMap.quest_key(event) >= 0:
		get_viewport().set_input_as_handled()
		close()
		get_tree().call_group("maps", "quest_shortcut", GameMap.quest_key(event))
	elif event.is_action_pressed("ui_cancel") or (toggle_action != "" and event.is_action_pressed(toggle_action)):
		get_viewport().set_input_as_handled()
		close()
