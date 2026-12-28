class_name Sfx
extends RefCounted
## Toca um efeito de assets/audio/ em um ponto do mundo e descarta o tocador no fim.

const DIR := "res://assets/audio/%s.wav"

## Sons já lidos, para passos e golpes não voltarem ao disco.
static var _streams: Dictionary[String, AudioStream] = {}


static func _stream(sound: String) -> AudioStream:
	if not _streams.has(sound):
		_streams[sound] = load(DIR % sound)
	return _streams[sound]


## Som de menu: não depende da posição e toca com o jogo pausado.
static func play_ui(sound: String, at: Node, volume_db := -10.0) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = _stream(sound)
	player.bus = GameAudio.EFFECTS_BUS
	player.volume_db = volume_db
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	at.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


static func play(sound: String, at: Node3D, volume_db := -8.0, pitch_variation := 0.08) -> void:
	if not at.is_inside_tree():
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = _stream(sound)
	player.bus = GameAudio.EFFECTS_BUS
	player.volume_db = volume_db
	player.unit_size = 14.0
	player.max_distance = 45.0
	player.pitch_scale = randf_range(1.0 - pitch_variation, 1.0 + pitch_variation)
	at.get_tree().current_scene.add_child(player)
	player.global_position = at.global_position
	player.finished.connect(player.queue_free)
	player.play()
