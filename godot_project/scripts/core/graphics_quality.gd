extends Node
## Autoload "GraphicsQuality": opções de vídeo e de tela, guardadas em ajustes.cfg.
## Os perfis Leve e Alta preenchem as opções de vídeo de uma vez. Placas integradas começam no Leve; F10 alterna.

signal profile_changed(profile_name: String)
signal options_changed

enum Profile { LIGHT, HIGH, CUSTOM }

const NAMES := {Profile.LIGHT: "Leve", Profile.HIGH: "Alta", Profile.CUSTOM: "Personalizada"}
const PRESETS := {
	Profile.LIGHT: {"scale": 0.7, "auto_scale": true, "shadows": 1, "msaa": 0, "glow": false},
	Profile.HIGH: {"scale": 1.0, "auto_scale": true, "shadows": 2, "msaa": 1, "glow": true},
}

var settings_path := "user://ajustes.cfg"
var profile := Profile.HIGH
## "scale": resolução do 3D. "auto_scale": baixa essa resolução um pouco enquanto a placa não acompanha a tela. "shadows": 0 desligadas, 1 simples, 2 completas. "msaa": 0, 1 (2x) ou 2 (4x). "fps_limit": 0 sem limite.
var options := {
	"scale": 1.0, "auto_scale": true, "shadows": 2, "msaa": 1, "glow": true, "outline": false,
	"fullscreen": false, "vsync": true, "fps_limit": 0, "show_fps": false,
	"shake": true, "hit_pause": true, "numbers": true, "weather": true, "auto_aim": true, "auto_mount": true,
	"pointer": "engrenagem", "pointer_size": 1, "pointer_color": "latao",
	"ui_size": 1, "portrait_side": "left", "quests_open": true,
	"chat_side": "right", "chat_text": 1, "chat_back": 1, "chat_open": true,
	"loot_filter": 0, "luma_filter": 0,
}
## Opções que só mudam a tela do jogo e não mexem no vídeo.
const SCREEN_KEYS: PackedStringArray = [
	"shake", "hit_pause", "numbers", "weather", "auto_aim", "auto_mount", "ui_size", "pointer", "pointer_size", "pointer_color", "portrait_side", "quests_open",
	"chat_side", "chat_text", "chat_back", "chat_open", "loot_filter", "luma_filter",
]

## Tela para a qual a interface foi desenhada. Janelas maiores aumentam tudo na mesma proporção.
const UI_VIEW := Vector2(1280, 720)
## Menor área em que todos os menus cabem.
const UI_MINIMUM := Vector2(1152, 648)
const UI_SIZES: Array[float] = [0.8, 1.0, 1.2]

## Resolução automática: de quanto em quanto muda, até onde desce e quanto tempo observa antes de descer ou subir.
const SCALE_STEP := 0.05
const SCALE_FLOOR := 0.5
const SCALE_DOWN_AFTER := 1.0
const SCALE_UP_AFTER := 6.0

var _fps: Label
## Resolução em uso agora: igual a "scale", ou menor enquanto a automática segura os quadros.
var live_scale := 1.0
var _watched := 0.0
var _frames := 0
var _gpu_sum := 0.0
var _calm := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var integrated := RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU
	profile = Profile.LIGHT if integrated else Profile.HIGH
	options.merge(PRESETS[profile], true)
	var config := ConfigFile.new()
	# Sem tela só rodam os testes: eles partem do padrão e não mexem nos ajustes de quem joga.
	if DisplayServer.get_name() == "headless":
		settings_path = "user://ajustes_teste.cfg"
	else:
		config.load(settings_path)
	for key: String in options:
		var value: Variant = config.get_value("video", key, options[key])
		if typeof(value) == typeof(options[key]):
			options[key] = value
	options["scale"] = clampf(options["scale"], 0.4, 1.0)
	options["shadows"] = clampi(options["shadows"], 0, 2)
	options["msaa"] = clampi(options["msaa"], 0, 2)
	options["fps_limit"] = maxi(options["fps_limit"], 0)
	_find_profile()
	get_tree().root.size_changed.connect(_apply_ui_size)
	_apply_ui_size()
	# Cada cena é ajustada quando o ambiente e as luzes entram na árvore.
	get_tree().node_added.connect(_apply_to_node)
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_fps = UiStyle.label(layer, "", UiStyle.GOOD, 14)
	_fps.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 2)
	_fps.add_theme_color_override("font_outline_color", Color.BLACK)
	_fps.add_theme_constant_override("outline_size", 6)
	if options["fullscreen"]:
		_apply_window()
	_apply()


func _process(delta: float) -> void:
	if _fps.visible:
		_fps.text = "%d fps" % Engine.get_frames_per_second()
	if options["auto_scale"] and options["scale"] > SCALE_FLOOR and DisplayServer.get_name() != "headless":
		_watch(delta)


## Junta um segundo de quadros e decide se a resolução desce, sobe ou fica.
func _watch(delta: float) -> void:
	# Um quadro muito longo é carregamento, não falta de placa.
	if delta > 0.15:
		_restart_watch()
		return
	_watched += delta
	_frames += 1
	_gpu_sum += RenderingServer.viewport_get_measured_render_time_gpu(get_tree().root.get_viewport_rid())
	if _watched < SCALE_DOWN_AFTER:
		return
	var next := next_scale(live_scale, options["scale"], _watched / _frames * 1000.0, _gpu_sum / _frames, frame_goal())
	if next > live_scale:
		_calm += _watched
		if _calm < SCALE_UP_AFTER:
			next = live_scale
	else:
		_calm = 0.0
	if next != live_scale:
		_calm = 0.0
		_set_live_scale(next)
	_restart_watch()


func _restart_watch() -> void:
	_watched = 0.0
	_frames = 0
	_gpu_sum = 0.0


## Quanto cada quadro pode durar, em milésimos de segundo: o ritmo da tela, até 60 por segundo, ou o limite escolhido.
func frame_goal() -> float:
	var rate := DisplayServer.screen_get_refresh_rate()
	rate = 60.0 if rate <= 0.0 else minf(rate, 60.0)
	if options["fps_limit"] > 0:
		rate = minf(rate, options["fps_limit"])
	return 1000.0 / rate


## Próxima resolução, dado o tempo médio do quadro e o da placa. Só desce quando o quadro atrasa por causa da placa,
## e só sobe quando a conta feita com a resolução maior ainda cabe no quadro.
static func next_scale(now: float, most: float, frame_ms: float, gpu_ms: float, goal: float) -> float:
	if frame_ms > goal * 1.06 and gpu_ms > goal * 0.78:
		var steps := 2.0 if frame_ms > goal * 1.35 else 1.0
		return maxf(snappedf(now - SCALE_STEP * steps, 0.01), minf(SCALE_FLOOR, most))
	var up := minf(snappedf(now + SCALE_STEP, 0.01), most)
	# Parte do quadro não depende da resolução; na prática o tempo cresce junto com ela, não com o quadrado.
	if up > now and gpu_ms * up / now < goal * 0.8:
		return up
	return now


func _set_live_scale(value: float) -> void:
	live_scale = value
	get_tree().root.scaling_3d_scale = value


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and (event as InputEventKey).keycode == KEY_F10:
		set_profile(Profile.LIGHT if profile == Profile.HIGH else Profile.HIGH)


func set_profile(value: Profile) -> void:
	options.merge(PRESETS[value], true)
	_changed()


func set_option(key: String, value: Variant) -> void:
	if options[key] == value:
		return
	options[key] = value
	if key == "fullscreen":
		_apply_window()
	if key == "ui_size":
		_apply_ui_size()
	_changed(not key in SCREEN_KEYS)


## Aumenta letras, botões e menus junto com a janela, sem deixar nenhum menu maior que ela.
func _apply_ui_size() -> void:
	var window := get_tree().root
	var view := Vector2(window.size)
	var wanted := minf(view.x / UI_VIEW.x, view.y / UI_VIEW.y) * UI_SIZES[clampi(options["ui_size"], 0, 2)]
	var most := minf(view.x / UI_MINIMUM.x, view.y / UI_MINIMUM.y)
	var factor := maxf(1.0, minf(wanted, most))
	if not is_equal_approx(window.content_scale_factor, factor):
		window.content_scale_factor = factor


func _changed(is_video := true) -> void:
	if is_video:
		_find_profile()
		_apply()
	var config := ConfigFile.new()
	config.load(settings_path)
	for key: String in options:
		config.set_value("video", key, options[key])
	config.save(settings_path)
	options_changed.emit()
	if is_video:
		profile_changed.emit(NAMES[profile])


func _find_profile() -> void:
	profile = Profile.CUSTOM
	for id: Profile in PRESETS:
		if PRESETS[id].keys().all(func(key: String) -> bool: return PRESETS[id][key] == options[key]):
			profile = id


func _apply_window() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if options["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED)


func _apply() -> void:
	var viewport := get_tree().root
	_set_live_scale(options["scale"])
	RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(), options["auto_scale"])
	_calm = 0.0
	_restart_watch()
	viewport.mesh_lod_threshold = 3.0 if options["scale"] < 0.8 else 1.0
	viewport.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][options["msaa"]]
	RenderingServer.directional_shadow_atlas_set_size(4096 if options["shadows"] == 2 else 1024, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if options["vsync"] else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = options["fps_limit"]
	_fps.visible = options["show_fps"]
	Outline.refresh(get_tree())
	for node in viewport.find_children("*", "", true, false):
		_apply_to_node(node)


func _apply_to_node(node: Node) -> void:
	if node is WorldEnvironment and node.environment != null:
		node.environment.glow_enabled = options["glow"]
	elif node is DirectionalLight3D:
		# A câmera nunca mostra o céu. Se o sol entrasse nele, cada mudança de cor da luz, como ao trocar de bioma,
		# faria a placa refazer os reflexos do céu inteiro a cada quadro.
		node.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		# Só volta a dar sombra a luz que já dava.
		if not node.has_meta("casts_shadow"):
			node.set_meta("casts_shadow", node.shadow_enabled)
		node.shadow_enabled = node.get_meta("casts_shadow") and options["shadows"] > 0
		var full: bool = options["shadows"] == 2
		node.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if full else DirectionalLight3D.SHADOW_ORTHOGONAL
		node.directional_shadow_max_distance = 80.0 if full else 32.0
