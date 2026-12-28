class_name HibernaBoss
extends BossMonster
## Hiberna, a Regente do Inverno. As três fases e os limites de vida vêm de combat_and_monsters.json:
## 1) lanças de gelo em linha e lanceiros; 2) ponteiros do relógio, que giram aos saltos; 3) nevasca com abrigo nos braseiros.

const LANCE_LENGTH := 26.0
const LANCE_WIDTH := 2.3
const LANCE_DELAY := 1.05
const MAX_LANCERS := 3
const HANDS_WARNING := 1.8
const HANDS_TIME := 11.0
const HAND_WIDTH := 2.2
const HAND_HIT_INTERVAL := 0.9
const TICK := 0.62
## Antes de cada salto, uma sombra do ponteiro mostra onde ele vai parar.
const PREVIEW := 0.36
const MINUTE_STEP := TAU / 24.0
const HOUR_STEP := -TAU / 36.0
## Até onde cada ponteiro chega, em metros a partir do centro do salão.
const MINUTE_LENGTH := 32.0
const HOUR_LENGTH := 18.0
## Raio do abrigo em volta de um braseiro aceso, quanto ele dura e o tempo em que o próximo já está aceso também.
const WARMTH := 5.5
const FIRE_TIME := 10.0
const FIRE_OVERLAP := 3.6
const COLD_INTERVAL := 0.8
const COLD_POWER := 0.3
const FROST := Color(0.62, 0.9, 1.0, 0.95)

static var _spikes: ArrayMesh
static var _ice: StandardMaterial3D

## Braseiros do salão, na ordem em que se acendem. Quem põe é o mapa.
var braziers: Array[WinterBrazier] = []

var _summon_left := 0.0
var _dial := Node3D.new()
## Ponteiro -> [ângulo pedido, passo por tique, comprimento].
var _hands: Dictionary[MeshInstance3D, Array] = {}
## Ponteiro -> a sombra que mostra o próximo salto.
var _previews: Dictionary[MeshInstance3D, MeshInstance3D] = {}
var _hands_age := -1.0
var _tick_left := 0.0
var _hand_hit_left := 0.0
var _storm: ShaderMaterial
var _storm_floor: MeshInstance3D
var _is_storm := false
var _shelter := 0
var _fire_left := 0.0
var _cold_left := 0.0


func _ready() -> void:
	super()
	tone = FROST
	element = "gelo"
	blast_effect = "agua"
	is_fire = false
	_create_hands()
	_create_storm()


func _use_special() -> void:
	_visual.cast(0.9)
	_busy_left = 0.9
	Sfx.play("crystal", self, -4.0)
	if phase == 1 and _hands_age < 0.0:
		_start_hands()
		_special_left = HANDS_WARNING + 2.6
		return
	if phase < 2 and _summon_left <= 0.0:
		_summon()
	_ice_lances(3 if phase == 0 else 5)
	_special_left = [4.6, 5.2, 4.2][phase]


func _update_hazards(_from_center: float, delta: float) -> void:
	_summon_left -= delta
	_update_hands(delta)
	_update_storm(delta)


# --- Lanças ----------------------------------------------------------------------------------


## Leque de linhas que parte da chefe: a do meio mira o herói. Entre duas linhas há sempre passagem.
func _ice_lances(count: int) -> void:
	var to_player := (_player.global_position - global_position) * Vector3(1, 0, 1)
	var middle := atan2(-to_player.x, -to_player.z)
	for i in count:
		_ice_lance(global_position, middle + (i - (count - 1) / 2.0) * 0.42, i * 0.07)


func _ice_lance(from: Vector3, yaw: float, wait: float) -> void:
	var lane := _create_beam(LANCE_WIDTH, LANCE_LENGTH)
	lane.top_level = true
	add_child(lane)
	lane.global_position = from + Vector3.UP * 0.1
	lane.rotation.y = yaw
	lane.set_instance_shader_parameter("power", 0.3)
	lane.create_tween().tween_method(func(value: float) -> void: lane.set_instance_shader_parameter("power", value), 0.15, 0.55, LANCE_DELAY)
	var place := lane.global_transform
	# O aviso some junto com a luta, se ela recomeçar antes do golpe.
	lane.add_to_group("hiberna_lanes")
	_after(LANCE_DELAY + wait, func() -> void:
		lane.queue_free()
		_erupt(place)
		var local := place.affine_inverse() * _player.global_position
		if absf(local.x) < LANCE_WIDTH / 2.0 and local.z < 0.5 and local.z > -LANCE_LENGTH:
			_hurt(0.95))


## Os cristais rompem o chão ao longo da linha e afundam em seguida.
func _erupt(place: Transform3D) -> void:
	if _spikes == null:
		_make_spikes()
	var row := MeshInstance3D.new()
	row.mesh = _spikes
	row.material_override = _ice
	get_parent().add_child(row)
	row.global_transform = place
	row.scale = Vector3(1, 0.02, 1)
	Sfx.play("break", self, -10.0, 0.2)
	var tween := row.create_tween()
	tween.tween_property(row, "scale:y", 1.0, 0.09).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.45)
	tween.tween_property(row, "scale:y", 0.02, 0.3).set_ease(Tween.EASE_IN)
	tween.tween_callback(row.queue_free)


func _summon() -> void:
	_summon_left = 26.0
	for side: float in [-1.0, 1.0]:
		_call_helper("frost_lancer", global_position + global_basis.x * side * 4.5, MAX_LANCERS)


# --- Ponteiros -------------------------------------------------------------------------------


func _start_hands() -> void:
	_hands_age = 0.0
	_tick_left = HANDS_WARNING
	var start := randf() * TAU
	for hand in _hands:
		_hands[hand][0] = start
		hand.rotation.y = start
		start += PI
	_dial.show()
	Sfx.play("bell", self, 2.0, 0.0)


func _update_hands(delta: float) -> void:
	if _hands_age < 0.0:
		return
	_hands_age += delta
	_hand_hit_left -= delta
	_tick_left -= delta
	var is_active := _hands_age > HANDS_WARNING
	if _tick_left <= 0.0:
		_tick_left = TICK
		Sfx.play("tick", _player, -4.0, 0.04)
		for hand in _hands:
			_hands[hand][0] += _hands[hand][1]
	var is_hit := false
	for hand in _hands:
		# Salta para a hora seguinte e para, como um relógio de verdade.
		hand.rotation.y = lerpf(hand.rotation.y, _hands[hand][0], 1.0 - exp(-16.0 * delta))
		hand.set_instance_shader_parameter("power", 1.0 if is_active else 0.2 + 0.25 * _hands_age / HANDS_WARNING)
		_previews[hand].visible = _tick_left < PREVIEW
		_previews[hand].rotation.y = _hands[hand][0] + _hands[hand][1]
		var local := hand.global_transform.affine_inverse() * _player.global_position
		is_hit = is_hit or absf(local.x) < HAND_WIDTH / 2.0 and local.z < 0.0 and local.z > -float(_hands[hand][2])
	if is_active and is_hit and _hand_hit_left <= 0.0 and _hurt(0.7):
		_hand_hit_left = HAND_HIT_INTERVAL
	if _hands_age > HANDS_WARNING + HANDS_TIME:
		_stop_hands()


func _stop_hands() -> void:
	_hands_age = -1.0
	_dial.hide()


# --- Nevasca ---------------------------------------------------------------------------------


func _update_storm(delta: float) -> void:
	if not _is_storm:
		return
	_storm.set_shader_parameter("power", minf(1.0, float(_storm.get_shader_parameter("power")) + delta * 0.8))
	_fire_left -= delta
	var next := (_shelter + 1) % braziers.size()
	if _fire_left <= FIRE_OVERLAP and not braziers[next].is_lit:
		braziers[next].set_lit(true)
	if _fire_left <= 0.0:
		braziers[_shelter].set_lit(false)
		_shelter = next
		_fire_left = FIRE_TIME
	_show_shelters()
	_cold_left -= delta
	if _cold_left <= 0.0 and not is_sheltered(_player.global_position):
		_cold_left = COLD_INTERVAL
		_hurt(COLD_POWER)


func is_sheltered(point: Vector3) -> bool:
	for brazier in braziers:
		if brazier.is_lit and _flat(point - brazier.global_position) < WARMTH:
			return true
	return false


## Braseiro para onde correr agora: o próximo, assim que ele se acende.
func shelter() -> WinterBrazier:
	var next := (_shelter + 1) % braziers.size()
	return braziers[next] if braziers[next].is_lit else braziers[_shelter]


func _start_storm() -> void:
	if braziers.is_empty():
		return
	_is_storm = true
	# O primeiro abrigo é o mais perto do herói, para dar tempo de entender.
	_shelter = 0
	for i in braziers.size():
		if _flat(_player.global_position - braziers[i].global_position) < _flat(_player.global_position - braziers[_shelter].global_position):
			_shelter = i
	for i in braziers.size():
		braziers[i].set_lit(i == _shelter)
	_fire_left = FIRE_TIME + 3.0
	_cold_left = 4.0
	_storm.set_shader_parameter("power", 0.0)
	_storm_floor.show()
	_show_shelters()
	Sfx.play("thunder", self, 0.0)


func _stop_storm() -> void:
	_is_storm = false
	_storm_floor.hide()
	for brazier in braziers:
		brazier.set_lit(true)


func _show_shelters() -> void:
	var lit := braziers.filter(func(brazier: WinterBrazier) -> bool: return brazier.is_lit)
	for i in 2:
		var place := Vector3.ZERO
		if i < lit.size():
			var at: Vector3 = lit[i].global_position - _home
			place = Vector3(at.x, at.z, WARMTH)
		_storm.set_shader_parameter(["shelter_a", "shelter_b"][i], place)


# --- Andamento da luta -----------------------------------------------------------------------


func _engage() -> void:
	_summon_left = 0.0
	super()


func _start_phase(next: int) -> void:
	_stop_hands()
	super(next)
	if next == 1:
		_special_left = 1.0
	elif next == 2:
		_start_storm()


func _clear_hazards() -> void:
	super()
	_stop_hands()
	if _is_storm:
		_stop_storm()
	get_tree().call_group("hiberna_lanes", "queue_free")


# --- Peças -----------------------------------------------------------------------------------


## Feixe no chão que sai da origem para a frente (-Z).
func _create_beam(width: float, length: float) -> MeshInstance3D:
	return beam(width, length, Color("#3f9dff"), Color("#e2f8ff"))


func _create_hands() -> void:
	_dial.top_level = true
	add_child(_dial)
	_dial.global_position = _home * Vector3(1, 0, 1) + Vector3.UP * 0.13
	for info: Array in [[MINUTE_STEP, MINUTE_LENGTH], [HOUR_STEP, HOUR_LENGTH]]:
		var hand := _create_beam(HAND_WIDTH, info[1])
		hand.position.y = 0.015 * _hands.size()
		_dial.add_child(hand)
		_hands[hand] = [0.0, info[0], info[1]]
		var preview := _create_beam(HAND_WIDTH, info[1])
		preview.position.y = hand.position.y - 0.03
		preview.set_instance_shader_parameter("power", 0.1)
		preview.hide()
		_dial.add_child(preview)
		_previews[hand] = preview
	_dial.hide()


func _create_storm() -> void:
	_storm = ShaderMaterial.new()
	_storm.shader = preload("res://assets/shaders/blizzard_floor.gdshader")
	_storm.set_shader_parameter("outer_radius", arena_radius)
	_storm.set_shader_parameter("power", 0.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * arena_radius * 2.0
	plane.material = _storm
	_storm_floor = MeshInstance3D.new()
	_storm_floor.mesh = plane
	_storm_floor.top_level = true
	_storm_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_storm_floor)
	_storm_floor.global_position = _home * Vector3(1, 0, 1) + Vector3.UP * 0.1
	_storm_floor.hide()


static func _make_spikes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var tool := MeshKit.begin()
	var z := -1.6
	while z > -LANCE_LENGTH:
		for k in 2:
			var lean := Vector3(rng.randf_range(-0.35, 0.35), 1.0, rng.randf_range(-0.5, 0.1)).normalized()
			MeshKit.crystal(tool, Vector3(rng.randf_range(-0.8, 0.8), -0.2, z + rng.randf_range(-0.4, 0.4)), lean, rng.randf_range(1.2, 2.5), rng.randf_range(0.16, 0.3), Color.WHITE)
		z -= 1.25
	_spikes = tool.commit()
	_ice = MeshKit.matte(Color("#a8e4ff"), 0.55)
