class_name SteamFrame
extends PanelContainer
## Moldura dos menus: chapa escura com borda de metal violeta, cantoneiras rebitadas e um emblema no alto.

const IRON := Color("#231a3d")
const BRASS := Color("#8a4f9e")
const BRASS_LIGHT := Color("#ff9a5c")
const BRASS_DARK := Color("#452a66")
## Cor dos cristais: rebites e o que está sob o mouse ou o teclado.
const CRYSTAL := Color("#14b9b5")
const PLATE := Color(0.052, 0.034, 0.11, 0.985)

## Desenho de ItemIcon no emblema; vazio deixa a moldura sem ele.
var emblem := "":
	set(value):
		emblem = value
		queue_redraw()


func _init(margin := 22.0) -> void:
	add_theme_stylebox_override("panel", UiStyle.box(Color.TRANSPARENT, Color.TRANSPARENT, 0, margin))


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	draw_rect(area.grow(5.0), Color(0, 0, 0, 0.45))
	draw_rect(area, PLATE)
	# Luz magenta que cai do alto da chapa.
	draw_polygon([Vector2(4, 4), Vector2(size.x - 4, 4), Vector2(size.x - 4, 130), Vector2(4, 130)],
			[Color(0.44, 0.16, 0.4, 0.5), Color(0.44, 0.16, 0.4, 0.5), Color(0.44, 0.16, 0.4, 0.0), Color(0.44, 0.16, 0.4, 0.0)])
	draw_rect(area.grow(-1.0), IRON, false, 7.0)
	bevel(self, area.grow(1.0), 2.0)
	draw_rect(area.grow(-6.0), BRASS_DARK, false, 1.5)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var at := corner * size
		var inward := Vector2.ONE - corner * 2.0
		var plate := PackedVector2Array()
		for point: Vector2 in [Vector2(-4, -4), Vector2(34, -4), Vector2(28, 9), Vector2(13, 13), Vector2(9, 28), Vector2(-4, 34)]:
			plate.append(at + point * inward)
		draw_colored_polygon(plate, BRASS)
		plate.append(plate[0])
		draw_polyline(plate, BRASS_DARK, 1.5, true)
		for point: Vector2 in [Vector2(4, 4), Vector2(22, 3), Vector2(3, 22)]:
			rivet(self, at + point * inward, 2.6)
	if emblem != "":
		var middle := Vector2(size.x / 2.0, 2.0)
		gear(self, middle, 31.0, 14, BRASS_DARK)
		gear(self, middle, 28.5, 14, BRASS)
		draw_circle(middle, 22.0, BRASS_DARK, true, -1.0, true)
		draw_circle(middle, 20.0, Color("#150e2a"), true, -1.0, true)
		draw_arc(middle, 20.0, PI * 1.05, PI * 1.75, 16, BRASS_LIGHT, 1.5, true)
		ItemIcon.draw_icon(self, emblem, middle, 0.66)


## Borda de latão com luz em cima e sombra embaixo.
static func bevel(on: CanvasItem, area: Rect2, width := 2.0) -> void:
	on.draw_rect(area, BRASS, false, width)
	on.draw_line(area.position, Vector2(area.end.x, area.position.y), BRASS_LIGHT, 1.0)
	on.draw_line(Vector2(area.position.x, area.end.y), area.end, BRASS_DARK, 1.5)


static func rivet(on: CanvasItem, at: Vector2, radius: float) -> void:
	on.draw_circle(at, radius + 1.0, BRASS_DARK, true, -1.0, true)
	on.draw_circle(at, radius, CRYSTAL, true, -1.0, true)
	on.draw_circle(at - Vector2.ONE * radius * 0.3, radius * 0.4, Color.WHITE, true, -1.0, true)


static func gear(on: CanvasItem, at: Vector2, radius: float, teeth: int, color: Color, turn := 0.0) -> void:
	var points := PackedVector2Array()
	for i in teeth:
		for part: Vector2 in [Vector2(0.0, 0.86), Vector2(0.18, 1.0), Vector2(0.5, 1.0), Vector2(0.68, 0.86)]:
			points.append(at + Vector2.from_angle(turn + TAU * (i + part.x) / teeth) * radius * part.y)
	on.draw_colored_polygon(points, color)
