class_name RoundButton
extends Button
## Botão redondo de latão com um desenho de ItemIcon.

const SIDE := 30.0

## Número em destaque no canto, como os pontos que faltam distribuir.
var badge := 0:
	set(value):
		badge = value
		queue_redraw()

var _id := ""


static func create(id: String, tooltip: String) -> RoundButton:
	var button := RoundButton.new()
	button._id = id
	button.tooltip_text = tooltip
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2.ONE * SIDE
	button.size = Vector2.ONE * SIDE
	return button


func _draw() -> void:
	var middle := Vector2.ONE * SIDE / 2.0
	draw_circle(middle, SIDE / 2.0, SteamFrame.BRASS_DARK, true, -1.0, true)
	draw_circle(middle, SIDE / 2.0 - 1.5, SteamFrame.BRASS_LIGHT if is_hovered() else SteamFrame.BRASS, true, -1.0, true)
	draw_circle(middle, SIDE / 2.0 - 4.0, Color("#3a2363") if is_hovered() else Color("#1a1234"), true, -1.0, true)
	ItemIcon.draw_icon(self, _id, middle, 0.4)
	if badge > 0:
		var at := Vector2(SIDE - 4.0, 4.0)
		draw_circle(at, 9.0, Color("#0e091d"), true, -1.0, true)
		draw_circle(at, 7.5, Color("#c9402f"), true, -1.0, true)
		draw_string(get_theme_default_font(), at + Vector2(-9.0, 5.0), str(mini(badge, 99)), HORIZONTAL_ALIGNMENT_CENTER, 18.0, UiStyle.font_size(11), Color.WHITE)
