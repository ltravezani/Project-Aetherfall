extends CanvasLayer
## Autoload "GamePointer": o ponteiro do mouse é desenhado pelo próprio jogo.
## Alguns sistemas escondem o ponteiro deles quando se aperta uma tecla, e ele sumia ao usar uma skill durante os cliques.
## O desenho, o tamanho e a cor vêm das opções; "sistema" devolve o ponteiro comum.

const STYLES := [["Engrenagem", "engrenagem"], ["Espada", "espada"], ["Cristal", "cristal"], ["Do sistema", "sistema"]]
const SIZES: Array[float] = [0.85, 1.15, 1.6]
## Cor -> [claro, médio, escuro]
const COLORS := {
	"latao": [Color("#ffe2a0"), Color("#c98f3c"), Color("#5e3f1b")],
	"etereo": [Color("#e2fbff"), Color("#4fc4e8"), Color("#1d5273")],
	"rubi": [Color("#ffd8cc"), Color("#e0503a"), Color("#6b1a16")],
	"jade": [Color("#e2ffe0"), Color("#4fb86a"), Color("#1c5234")],
}
const COLOR_NAMES := [["Latão", "latao"], ["Etéreo", "etereo"], ["Rubi", "rubi"], ["Jade", "jade"]]
const OUTLINE := Color("#120d0b")
const HOSTILE := Color("#ff5a3c")

## O que está sob a mira no mapa: "", "attack" ou "talk".
var context := ""

var _shape := Control.new()
var _press := 0.0
var _drawn := ""


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000
	_shape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shape.draw.connect(func() -> void: draw_pointer(_shape, GraphicsQuality.options["pointer"], GraphicsQuality.options["pointer_color"], _drawn))
	add_child(_shape)
	GraphicsQuality.options_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var own: bool = GraphicsQuality.options["pointer"] != "sistema"
	visible = own
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if own else Input.MOUSE_MODE_VISIBLE
	_shape.queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT:
		_shape.hide()
	elif what == NOTIFICATION_WM_MOUSE_ENTER:
		_shape.show()


func _process(delta: float) -> void:
	if not visible:
		return
	_shape.position = _shape.get_viewport().get_mouse_position()
	_press = move_toward(_press, 1.0 if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) else 0.0, delta * 12.0)
	_shape.scale = Vector2.ONE * SIZES[clampi(GraphicsQuality.options["pointer_size"], 0, 2)] * (1.0 - _press * 0.14)
	var now := _current()
	if now != _drawn:
		_drawn = now
		_shape.queue_redraw()


func _current() -> String:
	var hovered := get_viewport().gui_get_hovered_control()
	if hovered is BaseButton or hovered is Slider or hovered != null and hovered.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND:
		return "button"
	return "" if hovered != null and hovered.mouse_filter == Control.MOUSE_FILTER_STOP or get_tree().paused else context


## Desenha com a ponta em (0, 0). O menu de opções usa a mesma função para mostrar a amostra.
static func draw_pointer(on: CanvasItem, style: String, color_name: String, mode := "") -> void:
	var tones: Array = COLORS.get(color_name, COLORS["latao"])
	var light: Color = tones[0]
	var middle: Color = tones[1]
	var dark: Color = tones[2]
	if mode == "attack":
		light = Color("#ffd0b8")
		middle = HOSTILE
		dark = Color("#5c140c")
	elif mode == "button":
		middle = middle.lightened(0.25)
	match style:
		"espada":
			_draw_sword(on, light, middle, dark)
		"cristal":
			_draw_crystal(on, light, middle, dark)
		_:
			_draw_arrow(on, light, middle, dark)
	if mode == "attack":
		for i in 4:
			var way := Vector2.from_angle(PI / 4.0 + i * PI / 2.0)
			if i != 0:
				on.draw_line(way * 7.0, way * 13.0, OUTLINE, 4.0, true)
				on.draw_line(way * 7.5, way * 12.5, HOSTILE, 2.0, true)
	elif mode == "talk":
		var at := Vector2(25, 4)
		on.draw_circle(at, 8.0, OUTLINE, true, -1.0, true)
		on.draw_circle(at, 6.5, Color("#f3ead8"), true, -1.0, true)
		for i in 3:
			on.draw_circle(at + Vector2((i - 1) * 3.6, 0), 1.2, OUTLINE, true, -1.0, true)


static func _draw_arrow(on: CanvasItem, light: Color, middle: Color, dark: Color) -> void:
	SteamFrame.gear(on, Vector2(16.5, 20.5), 8.5, 9, OUTLINE)
	SteamFrame.gear(on, Vector2(16.5, 20.5), 7.0, 9, middle.darkened(0.25))
	on.draw_circle(Vector2(16.5, 20.5), 2.4, OUTLINE, true, -1.0, true)
	var body := PackedVector2Array([Vector2(0, 0), Vector2(1.5, 21), Vector2(7, 15.5), Vector2(17, 13.5)])
	_filled(on, body, middle)
	on.draw_colored_polygon(PackedVector2Array([Vector2(1.6, 3), Vector2(2.6, 17.5), Vector2(6.5, 13.6)]), light)
	on.draw_line(Vector2(6.8, 14.5), Vector2(15.0, 12.9), dark, 1.5, true)


static func _draw_sword(on: CanvasItem, light: Color, middle: Color, dark: Color) -> void:
	var d := Vector2(0.7071, 0.7071)
	var n := Vector2(0.7071, -0.7071)
	_filled(on, PackedVector2Array([d * 23 + n * 1.7, d * 33 + n * 1.7, d * 33 - n * 1.7, d * 23 - n * 1.7]), dark)
	_filled(on, PackedVector2Array([Vector2.ZERO, d * 7 + n * 3.4, d * 23 + n * 3.0, d * 23 - n * 3.0, d * 7 - n * 3.4]), Color("#c9d3de"))
	on.draw_colored_polygon(PackedVector2Array([d * 1.5, d * 7 + n * 2.6, d * 22.5 + n * 2.2, d * 22.5]), Color("#f6fbff"))
	_filled(on, PackedVector2Array([d * 22 + n * 8, d * 25.5 + n * 7, d * 25.5 - n * 7, d * 22 - n * 8]), middle)
	on.draw_line(d * 22.8 + n * 7, d * 22.8 - n * 7, light, 1.0, true)
	on.draw_circle(d * 34.5, 3.6, OUTLINE, true, -1.0, true)
	on.draw_circle(d * 34.5, 2.5, middle, true, -1.0, true)


static func _draw_crystal(on: CanvasItem, light: Color, middle: Color, dark: Color) -> void:
	var d := Vector2(0.7071, 0.7071)
	var n := Vector2(0.7071, -0.7071)
	on.draw_circle(d * 12, 13.0, Color(middle, 0.14), true, -1.0, true)
	_filled(on, PackedVector2Array([Vector2.ZERO, d * 11 + n * 6, d * 24 + n * 3.4, d * 24 - n * 3.4, d * 11 - n * 6]), middle)
	on.draw_colored_polygon(PackedVector2Array([d * 0.8, d * 11 + n * 5.4, d * 11 + n * 0.6]), light)
	on.draw_colored_polygon(PackedVector2Array([d * 11 + n * 0.6, d * 11 - n * 5.4, d * 23.5 - n * 3.0, d * 23.5]), dark.lerp(middle, 0.35))
	_filled(on, PackedVector2Array([d * 23 + n * 5, d * 27.5 + n * 4, d * 27.5 - n * 4, d * 23 - n * 5]), SteamFrame.BRASS)
	on.draw_line(d * 24 + n * 4.2, d * 24 - n * 4.2, SteamFrame.BRASS_LIGHT, 1.0, true)


static func _filled(on: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	on.draw_colored_polygon(points, color)
	var edge := points.duplicate()
	edge.append(points[0])
	on.draw_polyline(edge, OUTLINE, 1.8, true)
