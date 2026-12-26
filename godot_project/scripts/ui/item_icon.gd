class_name ItemIcon
extends Control
## Ícones do jogo: fotos dos modelos para os itens, silhuetas para os números e desenhos por código para os menus.
## As formas usam um quadro de 48 x 48 centrado em zero e servem em qualquer tamanho.

const FRAME := 48.0
const DARK := Color("#141a2c")
const STEEL := Color("#dfe7f2")
const STEEL_SHADE := Color("#93a3bd")
const BRASS := Color("#e0a93f")
const BRASS_SHADE := Color("#9c6c22")
const WOOD := Color("#8a5a34")
const LEATHER := Color("#6b4128")

## Fotos dos modelos do jogo, feitas por tools/gerar_icones.tscn: equipamentos, materiais da forja, ouro e poção.
const PICTURES := "res://assets/icons/itens/%s.webp"
## Silhuetas de game-icons.net, para números, atributos e skills.
const SILHOUETTES := "res://assets/icons/silhuetas/%s.png"
const STAT_COLORS := {
	"attack": Color("#e4eaf4"), "defense": Color("#7cb2ff"), "health": Color("#f0525c"), "crit_chance": Color("#ffd257"),
	"crit_damage": Color("#ff8a4d"), "fury_gain": Color("#ff9a3d"), "speed": Color("#8ff0c0"), "fire_resist": Color("#ffb07a"),
	"cooldown": Color("#8fd4ff"), "basic_damage": Color("#dfe7f2"), "health_ratio": Color("#ff8a92"), "potion_heal": Color("#8ff0c0"),
	"str": Color("#ff9a5a"), "agi": Color("#8ff0c0"), "vit": Color("#f0525c"), "ene": Color("#b59aff"),
	"dismantle": Color("#ffb07a"), "lock": Color("#ffd257"), "unique": Color("#ff6b4a"), "set": Color("#8ff0c0"),
	"look": Color("#e7c9ff"), "mount": Color("#f0b85a"), "echo": Color("#ff8a4d"), "event": Color("#ffd257"), "frost": Color("#9fdcff"),
}

static var _textures: Dictionary[String, Texture2D] = {}

var icon := ""


static func create(id: String, size_pixels := 20.0) -> ItemIcon:
	var node := ItemIcon.new()
	node.icon = id
	node.custom_minimum_size = Vector2.ONE * size_pixels
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## Linha de menu com ícone e texto. Devolve o rótulo.
static func labeled(parent: Node, id: String, text: String, color: Color, font_size := 15) -> Label:
	var row := UiStyle.row(parent, 7)
	row.add_child(create(id))
	return UiStyle.label(row, text, color, font_size)


func _draw() -> void:
	if not draw_icon(self, icon, size / 2.0, size.x / FRAME):
		push_warning("Sem ícone: %s" % icon)


## Desenha o ícone. "dim" vai de 0 a 1 e escurece o que não pode ser usado. Falso se o ícone não existir.
static func draw_icon(on: CanvasItem, id: String, center: Vector2, factor := 1.0, dim := 0.0) -> bool:
	on.draw_set_transform(center, 0.0, Vector2.ONE * factor)
	var known := true
	var picture := texture(PICTURES % id)
	if picture != null:
		on.draw_texture_rect(picture, Rect2(-29, -29, 58, 58), false, Color.WHITE.lerp(Color("#4a4f66"), dim))
	elif id.begins_with("piece_"):
		# Contorno de um tipo de peça, como a que uma espécie mais deixa cair.
		var slot := id.trim_prefix("piece_")
		ItemSlot.draw_outline(on, "sword" if slot == "weapon" else slot, Vector2.ZERO, Color("#c9a26a").lerp(DARK, dim))
	elif STAT_COLORS.has(id):
		draw_silhouette(on, id, Vector2.ZERO, 46.0, STAT_COLORS[id])
	else:
		known = _menu(Pen.new(on, dim), id)
	if not known:
		# Item novo que ainda não foi fotografado: o contorno do tipo, na cor da raridade.
		var item := GameDatabase.get_item_by_id(id)
		known = not item.is_empty()
		if known:
			ItemSlot.draw_outline(on, item["slot"], Vector2.ZERO, Color(LootTable.rarity(item["rarity"])["color_hex"]).darkened(0.25))
	on.draw_set_transform(Vector2.ZERO)
	return known


## Silhueta de uma cor só, com sombra e um fio de luz em cima.
static func draw_silhouette(on: CanvasItem, id: String, center: Vector2, side: float, tint: Color) -> bool:
	var shape := texture(SILHOUETTES % id)
	if shape == null:
		return false
	var box := Rect2(center - Vector2.ONE * side / 2.0, Vector2.ONE * side)
	on.draw_texture_rect(shape, Rect2(box.position + Vector2(1.6, 2.2), box.size), false, Color(0.04, 0.02, 0.02, 0.85 * tint.a))
	on.draw_texture_rect(shape, Rect2(box.position + Vector2(-0.6, -0.9), box.size), false, Color(tint.lerp(Color.WHITE, 0.65), tint.a))
	on.draw_texture_rect(shape, box, false, tint)
	return true


## Nula se o arquivo não existir.
static func texture(path: String) -> Texture2D:
	if not _textures.has(path):
		_textures[path] = load(path) if ResourceLoader.exists(path) else null
	return _textures[path]


## Atalhos de desenho com coordenadas em lista: [x1, y1, x2, y2...].
class Pen:
	var _on: CanvasItem
	var _dim: float

	func _init(on: CanvasItem, dim: float) -> void:
		_on = on
		_dim = dim

	func tone(color: Color) -> Color:
		return color.lerp(Color("#20263a"), _dim)

	func points(values: Array, flip := false) -> PackedVector2Array:
		var result := PackedVector2Array()
		for i in range(0, values.size(), 2):
			result.append(Vector2(-values[i] if flip else values[i], values[i + 1]))
		return result

	func shape(values: Array, color: Color, flip := false) -> void:
		_on.draw_colored_polygon(points(values, flip), tone(color))

	## A mesma forma dos dois lados do eixo vertical.
	func mirrored(values: Array, color: Color) -> void:
		shape(values, color)
		shape(values, color, true)

	func line(values: Array, color: Color, width := 2.0) -> void:
		_on.draw_polyline(points(values), tone(color), width, true)

	func dot(x: float, y: float, radius: float, color: Color) -> void:
		_on.draw_circle(Vector2(x, y), radius, tone(color), true, -1.0, true)

	func arc(x: float, y: float, radius: float, from: float, to: float, color: Color, width := 2.0) -> void:
		_on.draw_arc(Vector2(x, y), radius, from, to, 28, tone(color), width, true)

	func star(x: float, y: float, outer: float, inner: float, tips: int, color: Color, turn := -PI / 2.0) -> void:
		var result := PackedVector2Array()
		for i in tips * 2:
			result.append(Vector2(x, y) + Vector2.from_angle(turn + PI * i / tips) * (outer if i % 2 == 0 else inner))
		_on.draw_colored_polygon(result, tone(color))

	func gear(x: float, y: float, radius: float, color: Color, hole: Color) -> void:
		star(x, y, radius, radius * 0.72, 8, color)
		dot(x, y, radius * 0.76, color)
		dot(x, y, radius * 0.34, hole)


## Desenhos dos menus, das classes e dos serviços.
static func _menu(pen: Pen, id: String) -> bool:
	match id:
		"inventory":
			pen.arc(0, -13, 8.0, PI, TAU, LEATHER, 4.0)
			pen.shape([-15, -12, 15, -12, 20, 6, 16, 20, -16, 20, -20, 6], Color("#a5672f"))
			pen.shape([-17, -10, 17, -10, 14, 4, 0, 9, -14, 4], Color("#7a4722"))
			pen.dot(0, 7, 4.0, BRASS)
		"recall":
			pen.shape([-21, -1, 0, -20, 21, -1, 16, 3, 0, -12, -16, 3], Color("#c25b3a"))
			pen.shape([-14, 3, 0, -10, 14, 3, 14, 20, -14, 20], Color("#d9c39a"))
			pen.shape([-5, 20, -5, 8, 0, 4, 5, 8, 5, 20], Color("#4a2d1c"))
			pen.dot(0, -3, 2.6, Color("#7fd8ff"))
		"stash", "chest":
			pen.shape([-21, -2, -21, -10, -14, -17, 14, -17, 21, -10, 21, -2], Color("#a5672f"))
			pen.shape([-21, 0, 21, 0, 21, 18, -21, 18], Color("#7a4722"))
			for x: float in [-14.0, 14.0]:
				pen.line([x, -16, x, 18], BRASS_SHADE, 4.0)
			pen.line([-21, -1, 21, -1], BRASS, 3.5)
			pen.shape([-5, -4, 5, -4, 5, 7, 0, 10, -5, 7], BRASS)
			pen.dot(0, 1, 2.0, DARK)
		"skills":
			pen.shape([-21, -15, -3, -11, -3, 19, -21, 14], Color("#7d3fc0"))
			pen.shape([21, -15, 3, -11, 3, 19, 21, 14], Color("#5a2a94"))
			pen.line([0, -12, 0, 20], BRASS, 5.0)
			pen.star(-12, 0, 6.5, 2.4, 4, Color("#ffe08a"))
			pen.star(12, 1, 6.5, 2.4, 4, Color("#8be9ff"))
		"journal", "quest_new", "quest_ready":
			if id == "journal":
				pen.shape([-15, -18, 15, -18, 15, 18, -15, 18], Color("#e8d3a4"))
				pen.shape([-19, -21, 19, -21, 19, -15, -19, -15], Color("#b98c4e"))
				pen.shape([-19, 15, 19, 15, 19, 21, -19, 21], Color("#b98c4e"))
				for y: float in [-8.0, -1.0, 6.0]:
					pen.line([-9, y, 9, y], Color("#7a5a34"), 2.5)
			elif id == "quest_new":
				pen.shape([-5, -21, 5, -21, 3, 6, -3, 6], Color("#ffd257"))
				pen.dot(0, 15, 5.0, Color("#ffd257"))
			else:
				pen.line([-16, 1, -5, 13, 17, -14], Color("#7dff9b"), 6.5)
		"map":
			pen.shape([-21, -13, -7, -18, -7, 14, -21, 19], Color("#e8d3a4"))
			pen.shape([-7, -18, 7, -13, 7, 19, -7, 14], Color("#c9ae78"))
			pen.shape([7, -13, 21, -18, 21, 14, 7, 19], Color("#e8d3a4"))
			pen.line([-15, 8, -6, 0, 3, 6, 11, -5], Color("#c9402f"), 3.0)
			pen.dot(13, -7, 4.0, Color("#c9402f"))
		"quest":
			pen.arc(0, 0, 18.0, 0.0, TAU, BRASS, 3.5)
			pen.shape([13, -13, 4, 5, -4, -4], Color("#ff6a4d"))
			pen.shape([-13, 13, 4, 5, -4, -4], Color("#dfe7f2"))
		"menu", "graphics":
			if id == "menu":
				pen.gear(0, 0, 21.0, BRASS, DARK)
			else:
				pen.shape([-21, -16, 21, -16, 21, 11, -21, 11], Color("#4a5670"))
				pen.shape([-17, -12, 17, -12, 17, 7, -17, 7], Color("#6fc8f0"))
				pen.shape([-17, 7, -6, -4, 1, 3, 8, -6, 17, 5, 17, 7], Color("#2f8a58"))
				pen.line([-9, 18, 9, 18], Color("#8d99b3"), 4.0)
				pen.line([0, 11, 0, 18], Color("#8d99b3"), 4.0)
		"title_ribbon":
			pen.shape([-13, 2, -4, 6, -8, 21, -12, 16, -18, 18], Color("#c9402f"))
			pen.shape([13, 2, 4, 6, 8, 21, 12, 16, 18, 18], Color("#a8321f"))
			pen.gear(0, -5, 15.0, BRASS, DARK)
			pen.dot(0, -5, 5.0, Color("#ffe98a"))
		"screen":
			pen.shape([-21, -16, 21, -16, 21, 11, -21, 11], Color("#4a5670"))
			pen.shape([-17, -12, 17, -12, 17, 7, -17, 7], Color("#1f2a3a"))
			pen.shape([-6, -8, 9, 1, 2, 2, -1, 8], BRASS)
			pen.line([-9, 18, 9, 18], Color("#8d99b3"), 4.0)
			pen.line([0, 11, 0, 18], Color("#8d99b3"), 4.0)
		"sound":
			pen.shape([-20, -7, -11, -7, 1, -17, 1, 17, -11, 7, -20, 7], STEEL)
			pen.arc(3, 0, 9.0, -0.9, 0.9, BRASS, 3.5)
			pen.arc(3, 0, 16.0, -0.9, 0.9, BRASS, 3.5)
		"controls":
			pen.shape([-22, -10, 22, -10, 22, 13, -22, 13], Color("#4a5670"))
			for y: float in [-4.0, 3.0]:
				for x: float in [-15.0, -7.5, 0.0, 7.5, 15.0]:
					pen.shape([x - 2.6, y - 2.6, x + 2.6, y - 2.6, x + 2.6, y + 2.6, x - 2.6, y + 2.6], STEEL)
			pen.line([-9, 9, 9, 9], STEEL, 3.0)
		"save":
			pen.shape([-18, -18, 11, -18, 18, -11, 18, 18, -18, 18], Color("#3d78e6"))
			pen.shape([-9, -18, 8, -18, 8, -7, -9, -7], STEEL)
			pen.shape([-12, 1, 12, 1, 12, 18, -12, 18], Color("#e8d3a4"))
		"character":
			pen.dot(0, -9, 10.0, Color("#e6b58a"))
			pen.shape([-19, 20, -16, 7, -7, 2, 7, 2, 16, 7, 19, 20], Color("#a5472f"))
			pen.arc(0, -10, 10.5, PI, TAU, BRASS, 5.0)
		"title":
			pen.shape([-21, -1, 0, -19, 21, -1, 15, -1, 15, 18, -15, 18, -15, -1], Color("#a5672f"))
			pen.shape([-5, 4, 5, 4, 5, 18, -5, 18], Color("#ffd257"))
		"exit":
			pen.shape([-17, -20, 6, -20, 6, 20, -17, 20], Color("#6b4128"))
			pen.dot(1, 1, 2.5, BRASS)
			pen.line([8, 0, 21, 0], Color("#ff9e80"), 5.0)
			pen.shape([15, -8, 24, 0, 15, 8], Color("#ff9e80"))
		"play":
			pen.shape([-12, -18, 18, 0, -12, 18], Color("#7dff9b"))
		"close":
			pen.line([-13, -13, 13, 13], Color("#ff7a5c"), 6.0)
			pen.line([13, -13, -13, 13], Color("#ff7a5c"), 6.0)
		"forge":
			pen.shape([-19, 4, 17, 4, 12, 11, 6, 12, 9, 20, -11, 20, -8, 12, -13, 10], Color("#8d99b3"))
			pen.line([-6, -2, 14, -16], WOOD, 4.0)
			pen.shape([-13, -8, -5, -15, 3, -4, -5, 2], STEEL)
		"bless":
			pen.star(0, 0, 22.0, 8.0, 8, Color("#ffd257"))
			pen.star(0, 0, 12.0, 6.0, 8, Color("#fff6d0"))
		"heal":
			pen.shape([-6, -19, 6, -19, 6, -6, 19, -6, 19, 6, 6, 6, 6, 19, -6, 19, -6, 6, -19, 6, -19, -6, -6, -6], Color("#5fe08a"))
		"talk":
			pen.shape([-20, -16, 20, -16, 20, 8, 0, 8, -10, 19, -9, 8, -20, 8], Color("#c9d4e8"))
			for x: float in [-9.0, 0.0, 9.0]:
				pen.dot(x, -4, 2.6, DARK)
		"experience":
			pen.star(0, 0, 21.0, 9.0, 5, Color("#8fd0ff"))
		"sort":
			for i in 3:
				pen.line([-15, -11 + i * 11, 14 - i * 9, -11 + i * 11], BRASS, 5.0)
		"delete":
			pen.shape([-13, -9, 13, -9, 10, 20, -10, 20], Color("#8d99b3"))
			pen.line([-17, -13, 17, -13], STEEL, 4.5)
			pen.line([-5, -19, 5, -19], STEEL, 4.0)
		"boss":
			pen.shape([-15, -14, -17, -23, -8, -17, 0, -24, 8, -17, 17, -23, 15, -14], BRASS)
			pen.dot(0, -2, 15.0, Color("#f3e6cf"))
			pen.shape([-9, 8, 9, 8, 8, 20, -8, 20], Color("#e0cfb0"))
			for x: float in [-6.0, 6.0]:
				pen.dot(x, -1, 4.6, Color("#c9301c"))
			pen.shape([0, 4, 3, 10, -3, 10], DARK)
			for x: float in [-4.0, 0.0, 4.0]:
				pen.line([x, 13, x, 20], DARK, 1.6)
		"blade_vanguard":
			pen.line([-15, 17, 15, -17], STEEL, 6.0)
			pen.line([-17, 5, -5, 17], BRASS, 4.5)
		"aether_arcanist":
			pen.line([-15, 19, 6, -7], WOOD, 4.5)
			pen.star(10, -11, 12.0, 5.0, 5, Color("#b6a4ff"))
		"sylvan_ranger":
			pen.arc(-9, 9, 24.0, -PI * 0.55, PI * 0.05, Color("#c08a4c"), 4.5)
			pen.line([-13, 13, 13, -13], Color("#7dffb0"), 3.5)
			pen.shape([19, -19, 15, -7, 7, -15], Color("#7dffb0"))
		"rune_gunblade":
			pen.gear(0, 0, 21.0, Color("#c4703f"), Color("#5fd8ff"))
		_:
			return false
	return true
