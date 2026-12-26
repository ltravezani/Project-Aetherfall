class_name FireBolt
extends Node3D
## Bola de fogo dos cultistas: voa reto e explode no jogador ou na parede. O dash a atravessa.

const SPEED := 10.5
const LIFETIME := 2.4
const HIT_RADIUS := 0.75
const WALLS := 16

static var _material: ShaderMaterial

var _direction := Vector3.FORWARD
var _damage := 0.0
var _left := LIFETIME
var _player: Player
var _source: Node3D


static func launch(from: Node3D, player: Player, damage: float) -> FireBolt:
	var bolt := FireBolt.new()
	var start := from.global_position + Vector3.UP * 1.2
	var aim := (player.global_position - from.global_position) * Vector3(1, 0, 1)
	bolt._direction = aim.normalized() if aim.length() > 0.1 else -from.global_basis.z
	bolt._damage = damage
	bolt._player = player
	bolt._source = from
	bolt.position = start + bolt._direction * 0.7
	player.get_parent().add_child(bolt)
	return bolt


func _ready() -> void:
	if _material == null:
		_material = MonsterVisual.ethereal(Color("#ff7a1f"), Color("#ffe08a"), 2.0)
	Steampunk.add_halo(self, Vector3.ZERO, Color("#ff8a3a"), 2.2)
	MonsterVisual.blob(self, Vector3.ZERO, Vector3.ONE * 0.42, _material)
	MonsterVisual.blob(self, -_direction * 0.28, Vector3.ONE * 0.28, _material)
	MonsterVisual.blob(self, -_direction * 0.5, Vector3.ONE * 0.16, _material)


func _physics_process(delta: float) -> void:
	_left -= delta
	var step := _direction * SPEED * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + step, WALLS)
	if _left <= 0.0 or not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		_burst()
		return
	global_position += step
	var offset := (_player.global_position - global_position) * Vector3(1, 0, 1)
	if offset.length() < HIT_RADIUS and _player.can_be_hit():
		_player.health.take_damage(_damage * randf_range(0.9, 1.1), false, _source if is_instance_valid(_source) else null, true)
		_burst()


func _burst() -> void:
	Vfx.shockwave(self, global_position * Vector3(1, 0, 1) + Vector3.UP * 0.1, 1.2, Color(1.0, 0.5, 0.15, 0.9), 0.25)
	queue_free()
