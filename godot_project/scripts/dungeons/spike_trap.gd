class_name SpikeTrap
extends Node3D
## Espinhos do chão: brilham por um instante, sobem, ferem quem está em cima e descem. O dash passa ileso.

const DIR := "res://assets/environment/dungeon/%s.fbx"
const REST_TIME := 1.7
const WARNING_TIME := 0.75
const UP_TIME := 0.7
const CYCLE := REST_TIME + WARNING_TIME + UP_TIME
const HALF_SIZE := 1.0
const DAMAGE_RATIO := 0.16
const HIDDEN_DEPTH := -1.15

## Atraso no ciclo, para as placas subirem em onda.
var phase := 0.0

static var _metal: StandardMaterial3D

var _time := 0.0
var _has_hit := false
var _spikes: Node3D
var _glow: MeshInstance3D
var _player: Player


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player")
	if _metal == null:
		_metal = StandardMaterial3D.new()
		_metal.albedo_color = Color("#8d8791")
		_metal.metallic = 0.3
		_metal.roughness = 0.55
	add_child(load(DIR % "trap_empty").instantiate())
	_spikes = load(DIR % "trap_spikes").instantiate()
	_spikes.position.y = HIDDEN_DEPTH
	add_child(_spikes)
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = 40.0
		mesh.material_override = _metal
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * HALF_SIZE * 1.9
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 0.42, 0.12, 0.0)
	plane.material = material
	_glow = MeshInstance3D.new()
	_glow.mesh = plane
	_glow.position.y = 0.15
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow)
	_time = fposmod(phase, CYCLE)


func is_up() -> bool:
	return _time > REST_TIME + WARNING_TIME


func _physics_process(delta: float) -> void:
	_time += delta
	if _time >= CYCLE:
		_time -= CYCLE
		_has_hit = false
	var warning := clampf((_time - REST_TIME) / WARNING_TIME, 0.0, 1.0)
	_glow.visible = warning > 0.0
	(_glow.mesh as PlaneMesh).material.albedo_color.a = warning * 0.42
	_spikes.position.y = move_toward(_spikes.position.y, 0.0 if is_up() else HIDDEN_DEPTH, delta * 12.0)
	_spikes.visible = _spikes.position.y > HIDDEN_DEPTH
	if is_up() and not _has_hit and _is_over(_player):
		_has_hit = true
		# Fere uma parte da vida máxima, sem contar a defesa.
		_player.health.take_damage(_player.health.maximum * DAMAGE_RATIO * (100.0 + _player.health.defense) / 100.0, false, self)


func _is_over(player: Player) -> bool:
	var local := to_local(player.global_position)
	return absf(local.x) < HALF_SIZE and absf(local.z) < HALF_SIZE and local.y < 0.6 and player.can_be_hit()
