extends Node
## Autoload "GameAudio": trilha de cada lugar, com troca suave, e o volume de música e efeitos.

const SETTINGS := "user://ajustes.cfg"
const MASTER_BUS := "Master"
const MUSIC_BUS := "Musica"
const EFFECTS_BUS := "Efeitos"
const FADE_TIME := 1.5
const SILENCE := -50.0

## De 0 a 1, por barramento.
var volumes: Dictionary[String, float] = {MASTER_BUS: 1.0, MUSIC_BUS: 0.6, EFFECTS_BUS: 0.9}
var current := ""

var _player: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var config := ConfigFile.new()
	config.load(SETTINGS)
	for bus in volumes:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
		set_volume(bus, clampf(float(config.get_value("audio", bus, volumes[bus])), 0.0, 1.0))


## Toca "music_<theme>.wav" em laço; vazio silencia.
func play_music(theme: String) -> void:
	if theme == current:
		return
	current = theme
	if _player != null:
		var old := _player
		var fade_out := old.create_tween()
		fade_out.tween_property(old, "volume_db", SILENCE, FADE_TIME).set_ease(Tween.EASE_IN)
		fade_out.tween_callback(old.queue_free)
		_player = null
	if theme == "":
		return
	var stream: AudioStreamWAV = load("res://assets/audio/music_%s.wav" % theme)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	_player = AudioStreamPlayer.new()
	_player.stream = stream
	_player.bus = MUSIC_BUS
	_player.volume_db = SILENCE
	add_child(_player)
	_player.play()
	_player.create_tween().tween_property(_player, "volume_db", 0.0, FADE_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)


func set_volume(bus: String, value: float) -> void:
	volumes[bus] = value
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_linear(index, value)
	AudioServer.set_bus_mute(index, value <= 0.0)


func save_volumes() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS)
	for bus in volumes:
		config.set_value("audio", bus, volumes[bus])
	config.save(SETTINGS)
