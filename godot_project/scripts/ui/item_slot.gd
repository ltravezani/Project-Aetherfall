class_name ItemSlot
extends Button
## Quadro de um equipamento: desenho do tipo, borda da raridade e nível de refino. Pode ser arrastado entre quadros.

## Soltaram um item aqui.
signal item_dropped(dropped_item: Dictionary)

const SIZE := 60.0
const EMPTY_BORDER := Color(0.36, 0.28, 0.2)

var item := {}
## Desenho apagado quando o espaço está vazio.
var slot := ""
var side := SIZE
var selected := false:
	set(value):
		selected = value
		queue_redraw()
## Apaga os itens que o jogador não pode usar.
var usable := true
## Escreve "Em uso" nos itens vestidos, para as listas que misturam os dois.
var show_worn := false
## Item que a limpeza da mochila vai levar.
var marked := false
## Peça que ainda não está na coleção: só a sombra dela.
var unknown := false
var can_drag := false
## Diz se um item arrastado pode ser solto aqui. Sem função, não recebe nada.
var accepts := Callable()
## Nível do herói, para a ficha do item; zero mostra só o nome.
var player_level := 0


static func create(shown: Dictionary, empty_slot := "", side_pixels := SIZE) -> ItemSlot:
	var node := ItemSlot.new()
	node.item = shown
	node.slot = empty_slot if shown.is_empty() else Inventory.slot_of(shown)
	node.side = side_pixels
	node.custom_minimum_size = Vector2.ONE * side_pixels
	node.flat = true
	node.focus_mode = Control.FOCUS_NONE
	node.tooltip_text = ItemStats.SLOT_NAMES.get(ItemStats.slot_type(node.slot), "") if shown.is_empty() else ItemStats.full_name(shown)
	return node


func _make_custom_tooltip(_text: String) -> Object:
	return ItemTooltip.create(item, player_level) if player_level > 0 and not unknown and not item.is_empty() else null


func _get_drag_data(_at: Vector2) -> Variant:
	if not can_drag or item.is_empty():
		return null
	var holder := Control.new()
	var ghost := ItemSlot.create(item, "", side)
	ghost.position = -Vector2.ONE * side / 2.0
	ghost.modulate.a = 0.85
	holder.add_child(ghost)
	set_drag_preview(holder)
	return {"item": item}


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return accepts.is_valid() and data is Dictionary and data.has("item") and accepts.call(data["item"])


func _drop_data(_at: Vector2, data: Variant) -> void:
	item_dropped.emit(data["item"])


func _draw() -> void:
	var tint := EMPTY_BORDER if item.is_empty() or unknown else ItemStats.color(item)
	var frame := Rect2(1.0, 1.0, side - 2.0, side - 2.0)
	var middle := Vector2.ONE * side / 2.0
	draw_rect(frame, Color("#120e0d"))
	draw_texture_rect(HotbarSlot.glow_texture(), frame, false, Color(tint, 0.16 if item.is_empty() else 0.62))
	if not item.is_empty():
		ItemIcon.draw_icon(self, item["item_id"], middle, side / 65.0, 0.0 if usable else 0.6)
		if unknown:
			draw_rect(frame, Color(0.05, 0.04, 0.04, 0.82))
		if not usable:
			draw_rect(frame, Color(0.5, 0.04, 0.02, 0.28))
	elif slot != "":
		draw_set_transform(middle, 0.0, Vector2.ONE * side / SIZE)
		draw_outline(self, "sword" if slot == "weapon" else ItemStats.slot_type(slot), Vector2.ZERO, Color(EMPTY_BORDER, 0.6))
		draw_set_transform(Vector2.ZERO)
	draw_rect(frame.grow(-1.5), Color(0, 0, 0, 0.55), false, 1.5)
	draw_rect(frame, Color.WHITE if selected else tint, false, 3.0 if selected else 1.5)
	if is_hovered() and not selected:
		draw_rect(frame, Color(1, 0.9, 0.7, 0.13))
	if not item.is_empty() and item["level"] > 0:
		var at := Vector2(0.0, 16.0)
		var level_color: Color = WeaponVisual.tier(item["level"])["color"] if item["level"] >= 7 else UiStyle.TEXT
		draw_string_outline(get_theme_default_font(), at, "+%d" % item["level"], HORIZONTAL_ALIGNMENT_RIGHT, side - 5.0, UiStyle.font_size(14), 6, Color(0.05, 0.06, 0.1))
		draw_string(get_theme_default_font(), at, "+%d" % item["level"], HORIZONTAL_ALIGNMENT_RIGHT, side - 5.0, UiStyle.font_size(14), level_color)
	if item.get("locked", false):
		ItemIcon.draw_silhouette(self, "lock", Vector2(9.0, side - 10.0), 15.0, Color("#ffd257"))
	if marked:
		draw_rect(frame, Color(1.0, 0.45, 0.15, 0.26))
		draw_rect(frame.grow(-2.5), Color(1.0, 0.55, 0.2, 0.9), false, 2.0)
		var seal := Vector2(side - 11.0, side - 11.0)
		draw_circle(seal, 9.5, Color("#120d0b"), true, -1.0, true)
		draw_circle(seal, 8.0, Color("#ff8a2b"), true, -1.0, true)
		draw_polyline(PackedVector2Array([seal + Vector2(-4, 0), seal + Vector2(-1, 3.5), seal + Vector2(4.5, -3.5)]), Color.WHITE, 2.4, true)
	if not item.is_empty() and show_worn and Inventory.is_equipped(item):
		draw_string_outline(get_theme_default_font(), Vector2(6.0, side - 7.0), "Em uso", HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.font_size(12), 6, Color(0.05, 0.06, 0.1))
		draw_string(get_theme_default_font(), Vector2(6.0, side - 7.0), "Em uso", HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.font_size(12), UiStyle.TEXT)


## Contorno do tipo de item, para os espaços vazios.
static func draw_outline(on: CanvasItem, icon: String, c: Vector2, tint: Color) -> void:
	match icon:
		"sword":
			on.draw_line(c + Vector2(-9, 9), c + Vector2(17, -17), tint, 5.0, true)
			on.draw_line(c + Vector2(-13, 1), c + Vector2(-1, 13), tint, 4.0, true)
			on.draw_line(c + Vector2(-9, 9), c + Vector2(-17, 17), tint, 4.0, true)
		"armor":
			on.draw_colored_polygon([c + Vector2(-19, -13), c + Vector2(-8, -17), c + Vector2(0, -11), c + Vector2(8, -17), c + Vector2(19, -13),
					c + Vector2(15, -2), c + Vector2(10, -4), c + Vector2(11, 17), c + Vector2(-11, 17), c + Vector2(-10, -4), c + Vector2(-15, -2)], tint)
		"helmet":
			on.draw_colored_polygon([c + Vector2(-15, 15), c + Vector2(-16, -2), c + Vector2(-11, -13), c + Vector2(0, -18), c + Vector2(11, -13), c + Vector2(16, -2),
					c + Vector2(15, 15), c + Vector2(7, 17), c + Vector2(7, 1), c + Vector2(2, -2), c + Vector2(2, 9), c + Vector2(-2, 9), c + Vector2(-2, -2), c + Vector2(-7, 1), c + Vector2(-7, 17)], tint)
		"gloves":
			on.draw_colored_polygon([c + Vector2(-9, 18), c + Vector2(-10, 4), c + Vector2(-17, -3), c + Vector2(-13, -8), c + Vector2(-8, -4), c + Vector2(-8, -16), c + Vector2(-4, -18),
					c + Vector2(9, -18), c + Vector2(12, -14), c + Vector2(12, 4), c + Vector2(9, 18)], tint)
			on.draw_line(c + Vector2(-10, 9), c + Vector2(11, 9), Color(0.075, 0.065, 0.065), 2.0)
		"pants":
			on.draw_colored_polygon([c + Vector2(-12, -18), c + Vector2(12, -18), c + Vector2(15, 18), c + Vector2(4, 18), c + Vector2(0, -4), c + Vector2(-4, 18), c + Vector2(-15, 18)], tint)
			on.draw_line(c + Vector2(-13, -12), c + Vector2(13, -12), Color(0.075, 0.065, 0.065), 2.0)
		"boots":
			on.draw_colored_polygon([c + Vector2(-9, -18), c + Vector2(4, -18), c + Vector2(4, 4), c + Vector2(16, 9), c + Vector2(17, 16), c + Vector2(-10, 16)], tint)
			on.draw_line(c + Vector2(-9, -11), c + Vector2(4, -11), Color(0.075, 0.065, 0.065), 2.0)
		"earrings":
			for side: float in [-1.0, 1.0]:
				on.draw_arc(c + Vector2(side * 9, -10), 5.0, 0.0, TAU, 16, tint, 2.5, true)
				on.draw_colored_polygon([c + Vector2(side * 9, -4), c + Vector2(side * 9 + 6, 6), c + Vector2(side * 9, 17), c + Vector2(side * 9 - 6, 6)], tint)
		"ring":
			on.draw_arc(c + Vector2(0, 5), 12.0, 0.0, TAU, 24, tint, 4.0, true)
			on.draw_colored_polygon([c + Vector2(0, -20), c + Vector2(7, -13), c + Vector2(0, -6), c + Vector2(-7, -13)], tint)
		"pendant":
			on.draw_arc(c + Vector2(0, -8), 13.0, -0.2, PI + 0.2, 20, tint, 2.5, true)
			on.draw_colored_polygon([c + Vector2(0, 2), c + Vector2(8, 10), c + Vector2(0, 21), c + Vector2(-8, 10)], tint)
		"wings":
			for side: float in [-1.0, 1.0]:
				on.draw_colored_polygon([c + Vector2(side * 2, 6), c + Vector2(side * 8, -12), c + Vector2(side * 22, -17),
						c + Vector2(side * 19, -3), c + Vector2(side * 13, 5), c + Vector2(side * 9, 14)], tint)
		"pet":
			on.draw_colored_polygon([c + Vector2(-15, -17), c + Vector2(-5, -8), c + Vector2(5, -8), c + Vector2(15, -17),
					c + Vector2(15, 2), c + Vector2(0, 17), c + Vector2(-15, 2)], tint)
			for side: float in [-1.0, 1.0]:
				on.draw_circle(c + Vector2(side * 6, 0), 2.2, Color(0.075, 0.065, 0.065))
