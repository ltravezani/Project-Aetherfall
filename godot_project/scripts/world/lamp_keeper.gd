class_name LampKeeper
extends Node
## Mantém acesas só as luzes que alcançam a tela. O renderizador usa no máximo oito luzes por peça, e o chão é uma peça
## só em volta do herói: sem este controle, um poste fora da tela tiraria a vez de outro que aparece.
## Também repassa ao chão a luz ambiente do mapa, que o shader dele soma sozinho.

## Total de luzes por vez, contando a do herói, as dos chefes e as dos golpes.
const LIMIT := 8
## Lampiões que ficam acesos mesmo quando os golpes ocupam as vagas.
const LEAST := 4
const PACE := 0.15
## Trecho do chão que a câmera mostra em volta do herói, com uma folga para ela se mexer.
const VIEW := Rect2(-16.0, -25.0, 32.0, 33.0)

var _map: Node3D
var _player: Player
var _environment: Environment
var _terrain: Terrain3D
var _lamps: Array[OmniLight3D] = []
var _spots := PackedVector3Array()
var _others: Array[OmniLight3D] = []
var _lit: Dictionary[OmniLight3D, bool] = {}
var _ambient := Vector3(-1, 0, 0)
var _wait := 0.0


func setup(map: Node3D, player: Player, terrain: Terrain3D) -> void:
	_map = map
	_player = player
	_terrain = terrain
	var world: WorldEnvironment = map.get_node_or_null("WorldEnvironment")
	if world != null:
		_environment = world.environment
	for light: OmniLight3D in map.find_children("*", "OmniLight3D", true, false):
		_add(light)
	get_tree().node_added.connect(_on_node_added)


## Quantos lampiões do mapa estão acesos agora.
func lit_count() -> int:
	return _lit.size()


func _on_node_added(node: Node) -> void:
	if node is OmniLight3D and _map.is_ancestor_of(node):
		# Quem cria a luz ainda vai dizer onde ela fica.
		_add.call_deferred(node)


## Sem tipo no argumento: quem criou a luz pode ter saído de cena antes desta chamada adiada.
func _add(light: Variant) -> void:
	if not is_instance_valid(light) or not light.is_inside_tree() or light in _others or light in _lamps:
		return
	if light.distance_fade_enabled:
		_lamps.append(light)
		_spots.append(light.global_position)
		RenderingServer.instance_set_visible(light.get_instance(), false)
	else:
		_others.append(light)


func _process(delta: float) -> void:
	_share_ambient()
	_wait -= delta
	if _wait <= 0.0:
		_wait = PACE
		refresh()


func refresh() -> void:
	var here := _player.global_position
	var used := 0
	for i in range(_others.size() - 1, -1, -1):
		if not is_instance_valid(_others[i]):
			_others.remove_at(i)
		elif _others[i].is_visible_in_tree() and _others[i].light_energy > 0.0 and _reach(_others[i].global_position - here) < _others[i].omni_range:
			used += 1
	var near: Array[Array] = []
	for i in range(_lamps.size() - 1, -1, -1):
		var lamp: Variant = _lamps[i]
		if not is_instance_valid(lamp):
			_lamps.remove_at(i)
			_spots.remove_at(i)
			continue
		var offset := _spots[i] - here
		if absf(offset.x) < 40.0 and absf(offset.z) < 50.0:
			var gap := _reach(offset)
			if gap < lamp.omni_range and lamp.is_visible_in_tree():
				# Entre os que aparecem, valem mais os que estão perto do herói.
				near.append([offset.length_squared(), lamp])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var now: Dictionary[OmniLight3D, bool] = {}
	for entry in near.slice(0, maxi(LIMIT - used, LEAST)):
		now[entry[1]] = true
		RenderingServer.instance_set_visible((entry[1] as OmniLight3D).get_instance(), true)
	for lamp: Variant in _lit:
		if is_instance_valid(lamp) and not now.has(lamp):
			RenderingServer.instance_set_visible(lamp.get_instance(), false)
	_lit = now


## Distância entre a luz e o trecho de chão que aparece na tela.
static func _reach(offset: Vector3) -> float:
	var flat := Vector2(offset.x, offset.z)
	return flat.distance_to(flat.clamp(VIEW.position, VIEW.end))


func _share_ambient() -> void:
	if _terrain == null or _environment == null:
		return
	var color := _environment.ambient_light_color.srgb_to_linear() * _environment.ambient_light_energy
	var ambient := Vector3(color.r, color.g, color.b)
	if not ambient.is_equal_approx(_ambient):
		_ambient = ambient
		_terrain.material.set_shader_param("ground_ambient", ambient)
