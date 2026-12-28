class_name Weather
extends Node3D
## Clima de cada mapa em volta do herói: chuva com raios em Valen, névoa e vaga-lumes no Bosque,
## nevasca na Cidadela e na Torre, cinzas e tremores na Cripta, e o tempo que engasga nas Ruínas. "Efeitos de clima" no menu desliga tudo.

const KINDS: Dictionary[String, String] = {
	"valen_bastion": "rain", "sylvara_canopy": "mist", "frostspire_citadel": "snow", "crypt_of_embers": "ash",
	"lost_tower": "snow", "tomorrow_ruins": "still", "ysmerel_realm": "dew", "ithravel_castle": "dusk",
}
## Tipo -> [segundos de calma, segundos de clima forte], no mínimo e no máximo.
const CYCLES: Dictionary[String, Array] = {
	"rain": [420.0, 720.0, 90.0, 150.0], "mist": [300.0, 540.0, 90.0, 150.0], "snow": [240.0, 420.0, 45.0, 75.0], "ash": [120.0, 210.0, 5.0, 6.0], "still": [200.0, 380.0, 40.0, 70.0],
	"dew": [260.0, 460.0, 50.0, 90.0], "dusk": [140.0, 260.0, 8.0, 12.0],
}
## Força do clima nos períodos calmos.
const CALM: Dictionary[String, float] = {"rain": 0.0, "mist": 0.35, "snow": 0.2, "ash": 0.35, "still": 0.4, "dew": 0.4, "dusk": 0.4}
const LOOPS: Dictionary[String, String] = {"rain": "ambient_rain", "mist": "ambient_night", "snow": "ambient_wind", "ash": "ambient_wind", "still": "ambient_ruins", "dew": "ambient_dusk", "dusk": "ambient_dusk"}
## Quanto a força muda por segundo.
const PACE := 0.07
const BOLT_COLOR := Color("#bcd2ff")

static var _noise: NoiseTexture2D
## Mapa -> [clima forte?, segundos que faltam]: sair e voltar não recomeça o ciclo.
static var _kept: Dictionary[String, Array] = {}

var kind := ""
## De 0 a 1.
var strength := 0.0
var is_strong := false

var _map: GameMap
var _environment: Environment
var _sun: DirectionalLight3D
var _sun_energy := 1.0
var _ambient_energy := 1.0
var _fog_density := 0.0
var _left := 0.0
var _next_strike := 6.0
var _flash := 0.0
## Segundos em que o tempo fica parado: as cinzas param no ar.
var _halt := 0.0
## Partículas -> força a partir da qual aparecem.
var _emitters: Dictionary[GPUParticles3D, float] = {}
## Partículas que só existem de dia (true) ou só de noite (false), nos mapas com os dois.
var _of_day: Dictionary[GPUParticles3D, bool] = {}
## Quanto é dia onde o herói está, de 0 a 1.
var _day := 0.0
var _mist: ShaderMaterial
var _frost: ShaderMaterial
var _overlay: CanvasLayer
var _sound: AudioStreamPlayer


func setup(map: GameMap) -> void:
	name = "Weather"
	_map = map
	kind = KINDS[map.map_id]


func _ready() -> void:
	_environment = (_map.get_node("WorldEnvironment") as WorldEnvironment).environment
	for light in _map.get_children():
		if light is DirectionalLight3D:
			_sun = light
	_sun_energy = _sun.light_energy
	_ambient_energy = _environment.ambient_light_energy
	_fog_density = _environment.fog_density
	if _kept.has(_map.map_id):
		is_strong = _kept[_map.map_id][0]
		_left = _kept[_map.map_id][1]
	else:
		_left = randf_range(CYCLES[kind][0], CYCLES[kind][1]) * 0.6
	strength = 1.0 if is_strong else CALM[kind]
	call("_build_" + kind)
	_sound = AudioStreamPlayer.new()
	var stream: AudioStreamWAV = load("res://assets/audio/%s.wav" % LOOPS[kind])
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	_sound.stream = stream
	_sound.bus = GameAudio.EFFECTS_BUS
	_sound.volume_db = -60.0
	add_child(_sound)
	_sound.play()
	GraphicsQuality.options_changed.connect(_on_options_changed)
	_on_options_changed()
	_show()


func _exit_tree() -> void:
	_kept[_map.map_id] = [is_strong, _left]
	# O ambiente e o material do chão são compartilhados com a próxima visita ao mapa.
	_environment.ambient_light_energy = _ambient_energy
	_environment.fog_density = _fog_density
	if _map.terrain != null:
		_map.terrain.material.set_shader_param("ground_wet", 0.0)


## Começa ou encerra na hora o período forte.
func set_strong(value: bool) -> void:
	is_strong = value
	var cycle: Array = CYCLES[kind]
	_left = randf_range(cycle[2], cycle[3]) if value else randf_range(cycle[0], cycle[1])
	_next_strike = randf_range(4.0, 9.0) if kind != "ash" else 0.0


func is_enabled() -> bool:
	return GraphicsQuality.options["weather"]


func _on_options_changed() -> void:
	visible = is_enabled()
	if not visible:
		strength = 0.0
		_flash = 0.0
		_show()


func _process(delta: float) -> void:
	if not is_enabled():
		return
	global_position = _map.player.global_position
	_left -= delta
	if _left <= 0.0:
		set_strong(not is_strong)
	strength = move_toward(strength, 1.0 if is_strong else CALM[kind], delta * PACE * {"ash": 9.0, "dusk": 4.0}.get(kind, 1.0))
	if is_strong:
		_next_strike -= delta
		if _next_strike <= 0.0:
			_next_strike = randf_range(5.0, 14.0)
			if kind == "rain" and strength > 0.6:
				strike()
			elif kind == "ash" or kind == "dusk":
				quake()
			elif kind == "still":
				halt()
	_flash = move_toward(_flash, 0.0, delta * 3.2)
	_halt = maxf(_halt - delta, 0.0)
	_show()


## Leva a força atual para as partículas, a luz, a neblina, o chão e o som.
func _show() -> void:
	_day = _map.daylight()
	for emitter in _emitters:
		var share := clampf((strength - _emitters[emitter]) / maxf(1.0 - _emitters[emitter], 0.01), 0.0, 1.0)
		if _of_day.has(emitter):
			share *= _day if _of_day[emitter] else 1.0 - _day
		emitter.emitting = share > 0.02 and is_enabled()
		emitter.amount_ratio = maxf(share, 0.02)
	var dim := 1.0
	match kind:
		"rain":
			dim = 1.0 - strength * 0.2
			_environment.fog_density = _fog_density * (1.0 + strength * 0.9)
			_map.terrain.material.set_shader_param("ground_wet", strength)
		"mist":
			_mist.set_shader_parameter("amount", 0.95 * strength)
			_environment.fog_density = _fog_density * (1.0 + strength * 0.35)
		"snow":
			var gust := clampf((strength - 0.3) / 0.7, 0.0, 1.0)
			_environment.fog_density = _fog_density * (1.0 + gust * 1.6)
			_frost.set_shader_parameter("amount", gust)
			_overlay.visible = gust > 0.0
		"dew":
			# De noite a neblina baixa engrossa; na manhã ela quase some.
			_mist.set_shader_parameter("amount", 0.8 * strength * (1.0 - _day))
			_environment.fog_density = _fog_density * (1.0 + clampf((strength - 0.4) / 0.6, 0.0, 1.0) * 0.4) * lerpf(1.0, 0.35, _day)
			dim = lerpf(1.0, 1.0 - 0.1 * clampf((strength - 0.4) / 0.6, 0.0, 1.0), _day)
		"dusk":
			_mist.set_shader_parameter("amount", 0.7 * strength)
		"still":
			_environment.fog_density = _fog_density * (1.0 + clampf((strength - 0.4) / 0.6, 0.0, 1.0) * 0.55)
			for emitter in _emitters:
				emitter.speed_scale = 0.0 if _halt > 0.0 else 1.0
	# O clarão pisca duas vezes antes de sumir.
	var blink := _flash * (0.35 if _flash > 0.55 and _flash < 0.75 else 1.0)
	_sun.light_energy = _sun_energy * dim + blink * 2.2
	_environment.ambient_light_energy = _ambient_energy * dim + blink * 1.3
	_sound.volume_db = linear_to_db(maxf(strength * {"rain": 0.42, "still": 0.55, "dew": 0.6 * (1.0 - _day), "dusk": 0.6}.get(kind, 0.3), 0.0005))


## Raio perto do herói: clarão, faísca no chão e o trovão logo depois.
func strike() -> void:
	var side := Vector2.from_angle(randf_range(-PI, 0.0)) * randf_range(7.0, 15.0)
	var center := _map.player.global_position
	var at := _map.ground_point([center.x + side.x, 0.0, center.z + side.y])
	if is_nan(at.y):
		return
	_flash = 1.0
	var tool := MeshKit.begin()
	var points := PackedVector3Array([at])
	var radii := PackedFloat32Array([0.05])
	for i in 9:
		points.append(at + Vector3(randf_range(-1.0, 1.0), (i + 1) * 2.4, randf_range(-1.0, 1.0)))
		radii.append(0.07 + i * 0.012)
	MeshKit.tube(tool, points, radii, 5)
	for i: int in [3, 5]:
		var way := Vector3(randf_range(-1.0, 1.0), -0.7, randf_range(-1.0, 1.0)) * 1.8
		MeshKit.tube(tool, [points[i], points[i] + way, points[i] + way * 1.8 + Vector3(randf(), 0, randf())], [0.06, 0.04, 0.01], 4)
	var bolt := MeshKit.instance(_map, tool, MeshKit.matte(BOLT_COLOR, 6.0))
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := OmniLight3D.new()
	light.light_color = BOLT_COLOR
	light.light_energy = 6.0
	light.omni_range = 14.0
	light.position = at + Vector3.UP * 2.0
	_map.add_child(light)
	var halo := Steampunk.add_halo(_map, at + Vector3.UP * 0.6, BOLT_COLOR, 6.0)
	var tween := bolt.create_tween()
	tween.tween_interval(0.09)
	tween.tween_property(bolt, "visible", false, 0.0)
	tween.tween_interval(0.06)
	tween.tween_property(bolt, "visible", true, 0.0)
	tween.tween_interval(0.08)
	tween.tween_property(bolt, "visible", false, 0.0)
	tween.tween_property(light, "light_energy", 0.0, 0.35)
	tween.parallel().tween_property(halo, "scale", Vector3.ONE * 0.1, 0.35)
	tween.tween_callback(light.queue_free)
	tween.tween_callback(halo.queue_free)
	tween.tween_callback(bolt.queue_free)
	var delay := create_tween()
	delay.tween_interval(randf_range(0.15, 0.7))
	delay.tween_callback(func() -> void:
		Sfx.play_ui("thunder", self, -9.0)
		_map.player.camera_rig.shake(0.12))


## A Cripta treme: poeira cai do teto.
func quake() -> void:
	Sfx.play_ui("rumble", self, -7.0)
	var tween := create_tween()
	for i in 9:
		tween.tween_callback(func() -> void: _map.player.camera_rig.shake(0.07))
		tween.tween_interval(0.22)


## A Hora Morta: por um instante tudo o que flutua para no ar, e um sino soa longe.
func halt() -> void:
	_halt = randf_range(1.2, 2.0)
	_flash = 0.35
	Sfx.play_ui("tick", self, -4.0)
	Sfx.play_ui("bell", self, -17.0)


# --- Partículas ------------------------------------------------------------------------------


func _build_rain() -> void:
	var fall := _process_of(Vector3(17, 0.5, 15), Vector3(-0.16, -1, 0.05), 24.0, 3.0)
	fall.particle_flag_align_y = true
	_emit(fall, _card(Vector2(0.028, 1.1), Color(0.66, 0.76, 0.94, 0.4)), 1400, 0.62, Vector3(2, 14, 0), 0.0)
	var splash := _process_of(Vector3(13, 0.05, 12), Vector3.UP, 1.1, 0.6)
	splash.gravity = Vector3(0, -7, 0)
	splash.spread = 50.0
	_emit(splash, _card(Vector2(0.07, 0.07), Color(0.75, 0.85, 1.0, 0.5), true), 260, 0.32, Vector3(0, 0.08, 0), 0.15)
	_add_leaves(Color("#c23a62"), 26)


func _build_mist() -> void:
	_add_mist(Color("#7f6cb4"))
	for color: Color in [Color("#9dffb0"), Color("#6fe6ff")]:
		var drift := _process_of(Vector3(14, 1.2, 12), Vector3.UP, 0.25, 0.15)
		drift.spread = 180.0
		drift.turbulence_enabled = true
		drift.turbulence_noise_strength = 1.1
		drift.turbulence_noise_scale = 2.0
		drift.color_ramp = _blinks(color)
		_emit(drift, _card(Vector2(0.4, 0.4), Color(1.6, 1.6, 1.6, 1), true, true), 48, 6.0, Vector3(0, 1.5, 0), -1.0)
	_add_leaves(Color("#b052b0"), 30)


func _build_snow() -> void:
	var gust := _process_of(Vector3(18, 5, 14), Vector3(-1, -0.22, 0.25), 17.0, 5.0)
	gust.particle_flag_align_y = true
	_emit(gust, _card(Vector2(0.035, 0.7), Color(0.88, 0.94, 1.0, 0.42)), 520, 1.5, Vector3(12, 5, -2), 0.3)
	var drift := _process_of(Vector3(17, 0.3, 14), Vector3(-1, 0.02, 0.2), 8.0, 3.0)
	_emit(drift, _card(Vector2(2.6, 0.9), Color(0.85, 0.92, 1.0, 0.28), true, true), 70, 1.9, Vector3(7, 0.5, 0), 0.25)
	_overlay = CanvasLayer.new()
	_overlay.layer = -1
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frost = ShaderMaterial.new()
	_frost.shader = preload("res://assets/shaders/frost_edge.gdshader")
	_frost.set_shader_parameter("noise", _noise_texture())
	rect.material = _frost
	_overlay.add_child(rect)
	add_child(_overlay)


func _build_ash() -> void:
	var ash := _process_of(Vector3(15, 4, 13), Vector3(0.2, -1, 0.1), 0.7, 0.3)
	ash.turbulence_enabled = true
	ash.turbulence_noise_strength = 0.6
	_emit(ash, _card(Vector2(0.09, 0.06), Color(0.5, 0.44, 0.43, 0.85), true), 240, 7.0, Vector3(0, 5, 0), -0.6)
	var dust := _process_of(Vector3(13, 0.2, 12), Vector3.DOWN, 2.0, 1.0)
	dust.gravity = Vector3(0, -8, 0)
	_emit(dust, _card(Vector2(0.09, 0.09), Color(0.5, 0.42, 0.38, 0.9), true), 170, 1.3, Vector3(0, 8, 0), 0.45)
	var haze := _process_of(Vector3(13, 0.3, 12), Vector3.UP, 0.4, 0.2)
	_emit(haze, _card(Vector2(3.4, 1.7), Color(0.85, 0.45, 0.28, 0.2), true, true), 26, 5.0, Vector3(0, 0.6, 0), -0.4)


## Cinza que sobe em vez de cair, e fagulhas de hora perdida.
func _build_still() -> void:
	var ash := _process_of(Vector3(16, 3, 14), Vector3(0.12, 1, 0.05), 0.55, 0.3)
	ash.turbulence_enabled = true
	ash.turbulence_noise_strength = 0.7
	_emit(ash, _card(Vector2(0.09, 0.06), Color(0.42, 0.38, 0.5, 0.85), true), 230, 7.0, Vector3(0, 1.5, 0), -0.6)
	for color: Color in [Color("#b98aff"), Color("#ffb867")]:
		var spark := _process_of(Vector3(14, 1.6, 12), Vector3.UP, 0.45, 0.25)
		spark.spread = 35.0
		spark.turbulence_enabled = true
		spark.turbulence_noise_strength = 0.8
		spark.color_ramp = _blinks(color)
		_emit(spark, _card(Vector2(0.3, 0.3), Color(1.5, 1.5, 1.5, 1), true, true), 34, 5.0, Vector3(0, 1.4, 0), -1.0)


## Dois lados no mesmo mapa: pétalas, sementes de luz e garoa dourada de manhã; brasas roxas e pó de vidro de noite.
func _build_dew() -> void:
	_add_mist(Color("#5a4c9a"))
	var before := _emitters.size()
	for color: Color in [Color("#e58fb0"), Color("#f2d9a0"), Color("#9ac46a")]:
		_add_leaves(color, 15)
	for color: Color in [Color("#ffe7a0"), Color("#a6ffd8")]:
		_add_motes(color, 34, 0.35)
	var drizzle := _process_of(Vector3(16, 0.5, 14), Vector3(-0.08, -1, 0.04), 13.0, 2.0)
	drizzle.particle_flag_align_y = true
	_emit(drizzle, _card(Vector2(0.02, 0.5), Color(1.0, 0.95, 0.72, 0.4)), 460, 0.9, Vector3(1, 11, 0), 0.45)
	for emitter: GPUParticles3D in _emitters.keys().slice(before):
		_of_day[emitter] = true
	before = _emitters.size()
	_add_dusk()
	for emitter: GPUParticles3D in _emitters.keys().slice(before):
		_of_day[emitter] = false


func _build_dusk() -> void:
	_add_mist(Color("#4a3f8c"))
	_add_dusk()


func _add_dusk() -> void:
	for color: Color in [Color("#a98aff"), Color("#6f9cff")]:
		_add_motes(color, 34, 0.45)
	var dust := _process_of(Vector3(15, 3, 13), Vector3(0.3, -1, 0.1), 0.6, 0.3)
	dust.turbulence_enabled = true
	dust.turbulence_noise_strength = 0.7
	_emit(dust, _card(Vector2(0.07, 0.1), Color(0.42, 0.36, 0.66, 0.85), true), 190, 7.0, Vector3(0, 4, 0), -0.6)


## Pontos de luz que vagam e piscam.
func _add_motes(color: Color, count: int, speed: float) -> void:
	var drift := _process_of(Vector3(14, 1.4, 12), Vector3.UP, speed, 0.2)
	drift.spread = 120.0
	drift.turbulence_enabled = true
	drift.turbulence_noise_strength = 0.9
	drift.color_ramp = _blinks(color)
	_emit(drift, _card(Vector2(0.3, 0.3), Color(1.5, 1.5, 1.5, 1), true, true), count, 5.5, Vector3(0, 1.5, 0), -1.0)


## Neblina rente ao chão, com a cor do lugar.
func _add_mist(color: Color) -> void:
	_mist = ShaderMaterial.new()
	_mist.shader = preload("res://assets/shaders/ground_mist.gdshader")
	_mist.set_shader_parameter("noise", _noise_texture())
	_mist.set_shader_parameter("mist_color", color)
	var plane := MeshInstance3D.new()
	plane.mesh = PlaneMesh.new()
	(plane.mesh as PlaneMesh).size = Vector2(90, 90)
	plane.material_override = _mist
	plane.position.y = 0.75
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plane)


func _add_leaves(color: Color, count: int) -> void:
	var fall := _process_of(Vector3(15, 2, 13), Vector3(-0.7, -1, 0.1), 1.6, 0.8)
	fall.turbulence_enabled = true
	fall.turbulence_noise_strength = 1.4
	fall.angle_max = 360.0
	fall.angular_velocity_min = -160.0
	fall.angular_velocity_max = 160.0
	var leaf := _card(Vector2(0.3, 0.17), color, true)
	(leaf.material as StandardMaterial3D).albedo_texture = _leaf_texture()
	_emit(fall, leaf, count, 6.0, Vector3(3, 6, 0), -1.0)


## Folha com a ponta fina e a nervura mais escura.
static func _leaf_texture() -> ImageTexture:
	var shelf := MeshKit.shelf("weather_leaf")
	if shelf.is_empty():
		var image := Image.create_empty(32, 18, true, Image.FORMAT_RGBA8)
		for x in 32:
			for y in 18:
				var along := (x + 0.5) / 32.0
				var across := absf(y + 0.5 - 9.0) / 9.0
				var shade := 0.72 if across < 0.12 else 1.0 - 0.18 * across
				image.set_pixel(x, y, Color(shade, shade, shade, clampf((sin(PI * pow(along, 0.8)) - across) * 6.0, 0.0, 1.0)))
		image.generate_mipmaps()
		shelf["texture"] = ImageTexture.create_from_image(image)
	return shelf["texture"]


func _process_of(box: Vector3, way: Vector3, speed: float, variation: float) -> ParticleProcessMaterial:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = box
	process.direction = way
	process.spread = 2.0
	process.initial_velocity_min = speed - variation
	process.initial_velocity_max = speed + variation
	process.gravity = Vector3.ZERO
	process.scale_min = 0.7
	process.scale_max = 1.3
	return process


func _emit(process: ParticleProcessMaterial, mesh: Mesh, count: int, life: float, at: Vector3, from: float) -> void:
	var emitter := GPUParticles3D.new()
	emitter.process_material = process
	emitter.draw_pass_1 = mesh
	emitter.amount = count
	emitter.lifetime = life
	emitter.preprocess = life
	emitter.randomness = 0.4
	emitter.position = at
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitter.visibility_aabb = AABB(Vector3(-32, -22, -32), Vector3(64, 44, 64))
	add_child(emitter)
	_emitters[emitter] = from


## Folha de papel que cada partícula desenha; "soft" usa um borrão redondo.
func _card(size: Vector2, color: Color, faces_camera := false, soft := false) -> QuadMesh:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material.albedo_color = color
	material.disable_receive_shadows = true
	# Gotas e flocos somem ao passar rente à câmera.
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material.distance_fade_min_distance = 5.0
	material.distance_fade_max_distance = 10.0
	if faces_camera:
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	if soft:
		material.albedo_texture = Steampunk.halo_texture()
	var mesh := QuadMesh.new()
	mesh.size = size
	mesh.material = material
	return mesh


## Vaga-lumes acendem e apagam três vezes durante a vida.
func _blinks(color: Color) -> GradientTexture1D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.15, 0.32, 0.5, 0.67, 0.85, 1.0])
	var dark := Color(color, 0.0)
	gradient.colors = PackedColorArray([dark, color, dark, color, dark, color, dark])
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	return ramp


static func _noise_texture() -> NoiseTexture2D:
	if _noise == null:
		_noise = NoiseTexture2D.new()
		_noise.seamless = true
		_noise.width = 256
		_noise.height = 256
		var source := FastNoiseLite.new()
		source.frequency = 0.012
		source.fractal_octaves = 4
		_noise.noise = source
	return _noise
