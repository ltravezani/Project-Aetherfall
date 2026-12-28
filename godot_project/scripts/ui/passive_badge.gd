class_name PassiveBadge
extends Control
## Medalha da passiva da classe, na ponta da barra de ação: apagada até o nível 25, com o contador quando ela tem um.

const SIDE := 38.0
const COLOR := Color("#ffd98a")

var _combat: PlayerCombat
var _count := ""
var _is_open := false
var _is_ready := false


static func create(combat: PlayerCombat) -> PassiveBadge:
	var badge := PassiveBadge.new()
	badge._combat = combat
	badge.size = Vector2.ONE * SIDE
	badge.custom_minimum_size = badge.size
	badge.mouse_filter = Control.MOUSE_FILTER_PASS
	return badge


## Nome, texto do grau de agora e quando ela cresce de novo.
static func describe(passive: Dictionary, level: int) -> String:
	var grade := ClassPassive.grade_at(passive, level)
	var next := ClassPassive.next_level(passive, level)
	var when := "" if next == 0 else "\n%s no nível %d" % ["Abre" if grade == 0 else "Cresce", next]
	return "Passiva: %s%s\n%s%s" % [passive["name"], " " + HeroPanel.ROMAN[grade] if grade > 0 else "", ClassPassive.note_at(passive, level), when]


func _process(_delta: float) -> void:
	var passive := _combat.passive
	var count := passive.count_text()
	if count == _count and passive.is_open() == _is_open and passive.has_echo() == _is_ready and tooltip_text != "":
		return
	_count = count
	_is_open = passive.is_open()
	_is_ready = passive.has_echo()
	tooltip_text = describe(passive.data, _combat.level)
	queue_redraw()


func _draw() -> void:
	var middle := Vector2.ONE * SIDE / 2.0
	SteamFrame.gear(self, middle, SIDE / 2.0, 12, SteamFrame.BRASS_LIGHT if _is_ready else SteamFrame.BRASS if _is_open else SteamFrame.BRASS_DARK)
	draw_circle(middle, SIDE / 2.0 - 5.0, Color("#3a2363") if _is_ready else Color("#150e2a"), true, -1.0, true)
	ItemIcon.draw_silhouette(self, _combat.passive.data["kind"], middle, SIDE * 0.56, COLOR if _is_open else HotbarSlot.DIMMED)
	if _count != "":
		var font := get_theme_default_font()
		var at := Vector2(-8.0, SIDE + 5.0)
		draw_string_outline(font, at, _count, HORIZONTAL_ALIGNMENT_CENTER, SIDE + 16.0, UiStyle.font_size(12), 6, Color(0.05, 0.06, 0.1))
		draw_string(font, at, _count, HORIZONTAL_ALIGNMENT_CENTER, SIDE + 16.0, UiStyle.font_size(12), Color.WHITE)
