class_name HeroPortrait
extends Control
## Retrato no canto de cima da tela: rosto, nome, nível, ouro e os efeitos ativos com o tempo que falta.

const FACE := 78.0
const WIDTH := 300.0
const EFFECTS := [["bless", "Bênção"], ["speed", "Ataque acelerado"], ["defense", "Escudo"]]

var _combat: PlayerCombat
var _level := 1
var _until_refresh := 0.0
## Efeito -> segundos que faltam.
var _active: Dictionary[String, int] = {}
## No lado esquerdo da tela, o rosto vem antes do texto.
var on_left := false:
	set(value):
		on_left = value
		for part in _face_parts:
			part.position.x = _face_x() + 5.0
		queue_redraw()
var _face_parts: Array[Control] = []


func _init() -> void:
	custom_minimum_size = Vector2(WIDTH, FACE + 10.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(player: Player) -> void:
	_combat = player.combat
	var view := HeroView.create(Vector2.ONE * (FACE - 10.0), true)
	view.position = Vector2(_face_x() + 5.0, 9.0)
	view.size = Vector2.ONE * (FACE - 10.0)
	view.show_behind_parent = true
	var back := TextureRect.new()
	back.texture = HotbarSlot.glow_texture()
	back.modulate = Color("#6b4526")
	back.show_behind_parent = true
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.position = view.position
	back.size = view.size
	var shade := ColorRect.new()
	shade.color = Color("#120e0d")
	shade.show_behind_parent = true
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.position = view.position
	shade.size = view.size
	add_child(shade)
	add_child(back)
	add_child(view)
	_face_parts = [shade, back, view]
	view.show_hero(PlayerSession.class_id, {})
	Inventory.changed.connect(queue_redraw)
	HeroProgress.changed.connect(queue_redraw)


func _face_x() -> float:
	return 4.0 if on_left else WIDTH - FACE - 4.0


func set_level(level: int) -> void:
	_level = level
	queue_redraw()


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _combat == null or _until_refresh > 0.0:
		return
	_until_refresh = 0.2
	var now: Dictionary[String, int] = {}
	for pair: Array in [["bless", PlayerSession.blessing_left], ["speed", _combat.haste_left], ["defense", _combat.shield_left]]:
		if pair[1] > 0.0:
			now[pair[0]] = ceili(pair[1])
	if now != _active:
		_active = now
		queue_redraw()


func _draw() -> void:
	var face := Rect2(_face_x(), 4.0, FACE, FACE)
	draw_rect(face, SteamFrame.IRON, false, 8.0)
	SteamFrame.bevel(self, face.grow(4.0), 2.5)
	draw_rect(face.grow(-4.0), SteamFrame.BRASS_DARK, false, 1.5)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0 if on_left else 1, 1)]:
		SteamFrame.rivet(self, face.position + corner * face.size, 3.0)
	# Nível em uma engrenagem no canto do retrato.
	var badge := Vector2(face.end.x - 2.0 if on_left else face.position.x + 2.0, face.end.y - 6.0)
	SteamFrame.gear(self, badge, 18.0, 11, SteamFrame.BRASS_DARK)
	SteamFrame.gear(self, badge, 16.0, 11, SteamFrame.BRASS)
	draw_circle(badge, 11.5, Color("#1a1413"), true, -1.0, true)
	_text(str(_level), badge + Vector2(-16, 5), 32.0, HORIZONTAL_ALIGNMENT_CENTER, 14, UiStyle.GOLD)
	# O texto fica encostado no rosto, do lado de dentro da tela.
	var from := face.end.x + 22.0 if on_left else 0.0
	var width := WIDTH - FACE - 26.0
	var align := HORIZONTAL_ALIGNMENT_LEFT if on_left else HORIZONTAL_ALIGNMENT_RIGHT
	_text(PlayerSession.display_name(), Vector2(from, 22), width, align, 17, UiStyle.TEXT)
	# O título fica entre o nome e o ouro.
	var title := HeroProgress.title_name()
	var line := 0.0
	if title != "":
		line = 20.0
		_text(title, Vector2(from, 43), width, align, 11, Color("#c9a0ff"))
	var gold := str(Inventory.gold)
	var gold_width := get_theme_default_font().get_string_size(gold, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.font_size(15)).x
	ItemIcon.draw_icon(self, "gold", Vector2(from + 10.0 if on_left else width - gold_width - 13.0, 39 + line), 0.38)
	_text(gold, Vector2(from + (24.0 if on_left else 0.0), 45 + line), width, align, 15, UiStyle.GOLD)
	var x := from + 13.0 if on_left else width - 13.0
	for effect: String in _active:
		draw_circle(Vector2(x, 66 + line), 14.0, SteamFrame.BRASS_DARK, true, -1.0, true)
		draw_circle(Vector2(x, 66 + line), 12.0, Color("#1a1413"), true, -1.0, true)
		ItemIcon.draw_icon(self, effect, Vector2(x, 66 + line), 0.36)
		var left := _active[effect]
		_text("%d:%02d" % [left / 60, left % 60] if left >= 60 else str(left), Vector2(x - 20, 92 + line), 40.0, HORIZONTAL_ALIGNMENT_CENTER, 12, UiStyle.TEXT)
		x += 36.0 if on_left else -36.0


func _text(text: String, at: Vector2, width: float, align: HorizontalAlignment, common_size: int, color: Color) -> void:
	var font_size := UiStyle.font_size(common_size)
	draw_string_outline(get_theme_default_font(), at, text, align, width, font_size, 6, Color(0.05, 0.04, 0.04))
	draw_string(get_theme_default_font(), at, text, align, width, font_size, color)
