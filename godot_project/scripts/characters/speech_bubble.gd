class_name SpeechBubble
extends Label3D
## Fala curta sobre a cabeça de alguém, que some sozinha.

const SECONDS := 4.5

var _left := 0.0


static func add_to(who: Node3D, height := 2.15) -> SpeechBubble:
	var bubble := SpeechBubble.new()
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.font_size = UiStyle.font_size(34)
	bubble.outline_size = 16
	bubble.pixel_size = 0.0068
	bubble.width = 560.0
	bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	bubble.modulate = Color("#f3e6c8")
	bubble.position.y = height
	bubble.visible = false
	who.add_child(bubble)
	return bubble


func say(line: String, seconds := SECONDS) -> void:
	text = line
	_left = seconds
	visible = true


func is_talking() -> bool:
	return _left > 0.0


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	modulate.a = clampf(_left * 2.0, 0.0, 1.0)
	outline_modulate.a = modulate.a
	visible = _left > 0.0
