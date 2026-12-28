class_name TitleMotes
extends Control
## Fagulhas da tela de título: cristais e brasas que sobem balançando e somem no céu.

const COUNT := 46
const CRYSTAL := Color(0.16, 0.95, 0.9)
const EMBER := Color(1.0, 0.52, 0.26)

static var _glow: GradientTexture2D

var _time := 0.0
var _motes: Array[Dictionary] = []


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var light := CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = light
	if _glow == null:
		_glow = GradientTexture2D.new()
		_glow.width = 64
		_glow.height = 64
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.gradient = Gradient.new()
		_glow.gradient.offsets = PackedFloat32Array([0.0, 0.12, 0.3, 1.0])
		_glow.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.0)])
	for i in COUNT:
		_motes.append({
			"x": randf(), "start": randf(), "speed": randf_range(0.014, 0.036), "sway": randf_range(0.01, 0.03),
			"beat": randf() * TAU, "size": randf_range(10.0, 34.0), "color": CRYSTAL if randf() < 0.62 else EMBER,
		})


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for mote: Dictionary in _motes:
		var rise := fposmod(mote["start"] + _time * mote["speed"], 1.0)
		var at := Vector2(mote["x"] + mote["sway"] * sin(_time * 0.5 + mote["beat"]), 1.04 - rise * 0.95) * size
		var light := smoothstep(0.0, 0.12, rise) * (1.0 - smoothstep(0.6, 1.0, rise)) * (0.65 + 0.35 * sin(_time * 2.0 + mote["beat"]))
		var side: float = mote["size"] * size.y / 900.0
		draw_texture_rect(_glow, Rect2(at - Vector2.ONE * side / 2.0, Vector2.ONE * side), false, Color(mote["color"], light))
