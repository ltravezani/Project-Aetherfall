class_name BiomeAir
extends Node
## O ar de cada bioma: neblina, luz e som mudam aos poucos conforme o lugar em que o herói está.
## Só mexe nas cores; a força da luz e da neblina continua com Weather.

const FADE := 0.6
const LOUD := -11.0
const SILENT := -60.0

## Ar de quem não está em bioma nenhum.
var base := {}
## Cada bioma: {"places": [[centro, raio], …], "fog", "ambient", "sun": cores, "sound": laço em assets/audio}.
var biomes: Array[Dictionary] = []

var _map: GameMap
var _environment: Environment
var _sun: DirectionalLight3D
var _weights := PackedFloat32Array()
var _players: Array[AudioStreamPlayer] = []


func setup(map: GameMap, sun: DirectionalLight3D) -> void:
	name = "BiomeAir"
	_map = map
	_sun = sun
	_environment = (map.get_node("WorldEnvironment") as WorldEnvironment).environment


func _ready() -> void:
	_weights.resize(biomes.size())
	for biome in biomes:
		var player := AudioStreamPlayer.new()
		var stream: AudioStreamWAV = load("res://assets/audio/%s.wav" % biome["sound"])
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		player.stream = stream
		player.bus = GameAudio.EFFECTS_BUS
		player.volume_db = SILENT
		add_child(player)
		_players.append(player)
	_update.call_deferred(100.0)


func _process(delta: float) -> void:
	_update(delta)


## Quanto o bioma pesa em um ponto, de 0 a 1.
func weight_at(index: int, point: Vector2) -> float:
	var weight := 0.0
	for place: Array in biomes[index]["places"]:
		weight = maxf(weight, 1.0 - smoothstep(0.6, 1.0, point.distance_to(place[0]) / float(place[1])))
	return weight


func _update(delta: float) -> void:
	var here := Vector2(_map.player.global_position.x, _map.player.global_position.z)
	var fog: Color = base["fog"]
	var ambient: Color = base["ambient"]
	var sun: Color = base["sun"]
	for i in biomes.size():
		_weights[i] = move_toward(_weights[i], weight_at(i, here), delta * FADE)
		fog = fog.lerp(biomes[i]["fog"], _weights[i])
		ambient = ambient.lerp(biomes[i]["ambient"], _weights[i])
		sun = sun.lerp(biomes[i]["sun"], _weights[i])
		var player := _players[i]
		player.volume_db = linear_to_db(maxf(_weights[i] * db_to_linear(LOUD), 0.0005))
		if _weights[i] > 0.02 and not player.playing:
			player.play()
		elif _weights[i] <= 0.0 and player.playing:
			player.stop()
	_environment.fog_light_color = fog
	_environment.ambient_light_color = ambient
	_sun.light_color = sun
