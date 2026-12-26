class_name HotbarSlot
extends Control

## Soltaram uma ação aqui.
signal dropped(action: String)
## Um espaço da barra de atalhos: silhueta da ação, tecla, recarga e estado sem recurso.

const SIZE := 48.0
const SKILL_COLORS: Array[Color] = [Color("#ff9a4d"), Color("#ffd257"), Color("#7cc4ff")]
const BORDER := Color(0.66, 0.46, 0.22)
const DIMMED := Color(0.45, 0.45, 0.55)

static var _glow: GradientTexture2D

var icon := ""
## Id de habilidade, "attack", "dash", "potion" ou vazio.
var action := ""
var can_drag := false
var accepts_drop := false
var key_text := ""
var color := Color.WHITE
## Texto pequeno no canto, como a quantidade de poções.
var count_text := "":
	set(value):
		if value != count_text:
			count_text = value
			queue_redraw()

var _cooldown_left := 0.0
var _cooldown_total := 1.0
var _available := true
var _pulse := 0.0


static func create(icon_name: String, key: String, tint: Color, tooltip: String) -> HotbarSlot:
	var slot := HotbarSlot.new()
	slot.icon = icon_name
	slot.key_text = key
	slot.color = tint
	slot.tooltip_text = tooltip
	slot.custom_minimum_size = Vector2(SIZE, SIZE + (18.0 if key != "" else 0.0))
	return slot


static func for_action(id: String, key: String) -> HotbarSlot:
	var slot: HotbarSlot
	var basic: String = PlayerCombat.STYLES[PlayerSession.class_id]["basic"]
	match id:
		"":
			slot = create("", key, Color("#8a7a68"), "Espaço livre. Abra as Habilidades (K) para preencher.")
		"attack":
			slot = create({"melee": "sword", "orb": "orb", "arrow": "arrow"}[basic], key, Color("#f3ead8"), "Ataque básico")
		"dash":
			slot = create("dash", key, Color("#9be8c8"), "Esquiva")
		"potion":
			slot = create("flask", key, Color("#ff5a6e"), "Poção de vida")
		_:
			var own := GameDatabase.skills.filter(func(skill: Dictionary) -> bool: return skill["class_id"] == PlayerSession.class_id)
			for i in own.size():
				if own[i]["id"] == id:
					slot = create(own[i]["kind"], key, SKILL_COLORS[i], "%s\n%s: %d   Recarga: %.1f s\n%s" % [own[i]["name"],
							GameDatabase.get_class_by_id(PlayerSession.class_id)["resource"], own[i]["cost"], own[i]["cooldown"], own[i]["note"]])
	slot.action = id
	return slot


## Luz redonda que clareia o centro dos quadros.
static func glow_texture() -> GradientTexture2D:
	if _glow == null:
		_glow = GradientTexture2D.new()
		_glow.gradient = Gradient.new()
		_glow.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.12)])
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.45)
		_glow.fill_to = Vector2(1.0, 1.0)
		_glow.width = 64
		_glow.height = 64
	return _glow


func _get_drag_data(_at: Vector2) -> Variant:
	if not can_drag or action == "":
		return null
	var holder := Control.new()
	var ghost := for_action(action, "")
	ghost.position = -Vector2.ONE * SIZE / 2.0
	holder.add_child(ghost)
	set_drag_preview(holder)
	return {"action": action}


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return accepts_drop and data is Dictionary and data.has("action")


func _drop_data(_at: Vector2, data: Variant) -> void:
	dropped.emit.call_deferred(data["action"])


func update_state(cooldown_left: float, cooldown_total: float, available: bool) -> void:
	if cooldown_left <= 0.0 and _cooldown_left > 0.0:
		_pulse = 1.0
	if cooldown_left == _cooldown_left and available == _available and _pulse <= 0.0:
		return
	_cooldown_left = cooldown_left
	_cooldown_total = maxf(cooldown_total, 0.01)
	_available = available
	_pulse = maxf(0.0, _pulse - get_process_delta_time() * 3.0)
	queue_redraw()


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, Vector2(SIZE, SIZE))
	draw_rect(box, Color("#120e0d"))
	var tint := color if _available else DIMMED
	if icon != "":
		draw_texture_rect(glow_texture(), box, false, Color(tint.darkened(0.35), 0.75 if _available else 0.35))
		ItemIcon.draw_silhouette(self, icon, Vector2.ONE * SIZE / 2.0, SIZE * 0.84, tint)
	if _cooldown_left > 0.0:
		var ratio := clampf(_cooldown_left / _cooldown_total, 0.0, 1.0)
		draw_rect(Rect2(0.0, SIZE * (1.0 - ratio), SIZE, SIZE * ratio), Color(0.02, 0.03, 0.08, 0.72))
		if _cooldown_total > 1.0:
			_text("%.1f" % _cooldown_left if _cooldown_left < 3.0 else str(ceili(_cooldown_left)), Vector2(0.0, SIZE / 2.0 + 7.0), 20, Color.WHITE)
	draw_rect(box.grow(-2.0), Color(0, 0, 0, 0.6), false, 2.0)
	SteamFrame.bevel(self, box, 2.0)
	if _pulse > 0.0:
		draw_rect(box, Color(1, 1, 1, _pulse), false, 2.0 + _pulse * 2.0)
	if key_text != "":
		_text(key_text, Vector2(0.0, SIZE + 4.0), 12, Color(0.96, 0.88, 0.7))
	if count_text != "":
		draw_string_outline(get_theme_default_font(), Vector2(0.0, SIZE - 6.0), count_text, HORIZONTAL_ALIGNMENT_RIGHT, SIZE - 6.0, UiStyle.font_size(16), 6, Color(0.05, 0.06, 0.1))
		draw_string(get_theme_default_font(), Vector2(0.0, SIZE - 6.0), count_text, HORIZONTAL_ALIGNMENT_RIGHT, SIZE - 6.0, UiStyle.font_size(16))


func _text(text: String, at: Vector2, common_size: int, tint: Color) -> void:
	var font_size := UiStyle.font_size(common_size)
	draw_string_outline(get_theme_default_font(), at, text, HORIZONTAL_ALIGNMENT_CENTER, SIZE, font_size, 6, Color(0.05, 0.06, 0.1))
	draw_string(get_theme_default_font(), at, text, HORIZONTAL_ALIGNMENT_CENTER, SIZE, font_size, tint)
