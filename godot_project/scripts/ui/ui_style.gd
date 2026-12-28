class_name UiStyle
extends RefCounted
## Aparência comum dos menus: noite violeta, metal arroxeado com brilho de pôr do sol e cristais azul-esverdeados (paleta Aetheria).

const GOLD := Color("#ffbe74")
const TEXT := Color("#f0e9fb")
const DIM := Color("#a99cc4")
const GOOD := Color("#7dff9b")
const BAD := Color("#ff8a94")
const BORDER := SteamFrame.BRASS

## A letra Steamwreck é estreita e baixa: os tamanhos do código são os de uma letra comum e crescem aqui.
const FONT_SCALE := 1.5
## Nenhum texto fica menor do que isto.
const SMALLEST := 14

static var _theme: Theme


static func font_size(common: int) -> int:
	return roundi(maxi(common, SMALLEST) * FONT_SCALE)


static func theme() -> Theme:
	if _theme == null:
		_theme = Theme.new()
		_theme.default_font_size = font_size(16)
		_theme.set_stylebox("normal", "Button", _plate(Color("#2a1b4a"), SteamFrame.BRASS_DARK))
		_theme.set_stylebox("hover", "Button", _plate(Color("#164f63"), SteamFrame.CRYSTAL))
		_theme.set_stylebox("pressed", "Button", _plate(Color("#150e2a"), SteamFrame.BRASS))
		_theme.set_stylebox("hover_pressed", "Button", _plate(Color("#24173f"), SteamFrame.BRASS_LIGHT))
		_theme.set_stylebox("disabled", "Button", _plate(Color("#1b1628"), Color("#332b45")))
		_theme.set_stylebox("focus", "Button", box(Color.TRANSPARENT, Color(SteamFrame.CRYSTAL, 0.8)))
		_theme.set_color("font_color", "Button", TEXT)
		_theme.set_color("font_pressed_color", "Button", GOLD)
		_theme.set_stylebox("normal", "LineEdit", box(Color("#0e091d"), SteamFrame.BRASS_DARK, 3, 7.0))
		_theme.set_stylebox("focus", "LineEdit", box(Color.TRANSPARENT, SteamFrame.CRYSTAL, 3, 7.0))
		_theme.set_stylebox("panel", "TooltipPanel", box(Color(0.052, 0.034, 0.11, 0.97), SteamFrame.BRASS, 2, 7.0))
		_theme.set_color("font_color", "TooltipLabel", TEXT)
		_theme.set_stylebox("panel", "PanelContainer", box(Color(0.075, 0.05, 0.15, 0.97), BORDER, 4, 18.0))
	return _theme


## Chapa dos botões: borda de latão, mais clara em cima, e um leve relevo.
static func _plate(color: Color, border: Color) -> StyleBoxFlat:
	var style := box(color, border, 3, 7.0)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.set_border_width_all(1)
	style.border_width_bottom = 3
	style.shadow_color = Color(0, 0, 0, 0.4)
	style.shadow_size = 2
	return style


static func box(color: Color, border := Color.TRANSPARENT, radius := 3, margin := 8.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(margin)
	if border.a > 0.0:
		style.set_border_width_all(2)
		style.border_color = border
	return style


static func label(parent: Node, text := "", color := TEXT, common_size := 16, wrap := false) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_color_override("font_color", color)
	node.add_theme_font_size_override("font_size", font_size(common_size))
	if wrap:
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(node)
	return node


static func button(parent: Node, text: String, action: Callable) -> Button:
	var node := Button.new()
	node.text = text
	node.pressed.connect(action)
	parent.add_child(node)
	return node


## Botão com um desenho de ItemIcon à esquerda do texto.
static func icon_button(parent: Node, icon: String, text: String, action: Callable) -> Button:
	var node := button(parent, text, action)
	add_icon(node, icon)
	return node


static func add_icon(node: Button, icon: String) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var style: StyleBox = theme().get_stylebox(state, "Button").duplicate()
		style.content_margin_left = 40.0
		node.add_theme_stylebox_override(state, style)
	var drawing := ItemIcon.create(icon, 24.0)
	node.add_child(drawing)
	drawing.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_KEEP_SIZE)
	drawing.offset_left = 9.0
	drawing.offset_right = 33.0
	drawing.offset_top = -13.0
	drawing.offset_bottom = 11.0


static func column(parent: Node, separation := 8) -> VBoxContainer:
	var node := VBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	parent.add_child(node)
	return node


static func row(parent: Node, separation := 8) -> HBoxContainer:
	var node := HBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	parent.add_child(node)
	return node


static func grid(parent: Node, columns: int) -> GridContainer:
	var node := GridContainer.new()
	node.columns = columns
	node.add_theme_constant_override("h_separation", 6)
	node.add_theme_constant_override("v_separation", 6)
	parent.add_child(node)
	return node


static func scroll(parent: Node, size: Vector2) -> ScrollContainer:
	var node := ScrollContainer.new()
	node.custom_minimum_size = size
	node.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(node)
	return node


static func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
