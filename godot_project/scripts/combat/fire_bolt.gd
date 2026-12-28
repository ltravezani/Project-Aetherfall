class_name FireBolt
extends Node3D
## Bola de fogo dos cultistas, flecha d'água das arqueiras, faísca dos autômatos: voa reto e explode no jogador ou na parede. O dash a atravessa.

const SPEED := 10.5
const LIFETIME := 2.4
const HIT_RADIUS := 0.75
const WALLS := 16

## Cor de fora, de dentro, do halo e do estouro de cada elemento.
const LOOKS := {
	"fire": [Color("#ff7a1f"), Color("#ffe08a"), Color("#ff8a3a"), Color(1.0, 0.5, 0.15, 0.9)],
	"water": [Color("#1fb8d8"), Color("#d6fff6"), Color("#5fe8ff"), Color(0.4, 0.95, 1.0, 0.9)],
	"violet": [Color("#6a3fe0"), Color("#ecdcff"), Color("#a96bff"), Color(0.66, 0.42, 1.0, 0.9)],
	"hour": [Color("#3f5fd8"), Color("#e6f0ff"), Color("#8fb8ff"), Color(0.56, 0.72, 1.0, 0.9)],
	"moon": [Color("#4f7ae0"), Color("#f4f8ff"), Color("#a9c4ff"), Color(0.7, 0.82, 1.0, 0.9)],
	"noon": [Color("#e08a1f"), Color("#fff6d0"), Color("#ffd27a"), Color(1.0, 0.82, 0.48, 0.9)],
}

static var _materials: Dictionary[String, ShaderMaterial] = {}

var _direction := Vector3.FORWARD
var _element := "fire"
var _damage := 0.0
var _left := LIFETIME
var _player: Player
var _source: Node3D


## Sem "way", mira o herói.
static func launch(from: Node3D, player: Player, damage: float, element := "fire", way := Vector3.ZERO) -> FireBolt:
	var bolt := FireBolt.new()
	var start := from.global_position + Vector3.UP * 1.2
	var aim := (player.global_position - from.global_position) * Vector3(1, 0, 1)
	bolt._direction = way if way != Vector3.ZERO else aim.normalized() if aim.length() > 0.1 else -from.global_basis.z
	bolt._damage = damage
	bolt._element = element
	bolt._player = player
	bolt._source = from
	bolt.position = start + bolt._direction * 0.7
	player.get_parent().add_child(bolt)
	return bolt


func _ready() -> void:
	var look: Array = LOOKS[_element]
	if not _materials.has(_element):
		_materials[_element] = MonsterVisual.ethereal(look[0], look[1], 2.0)
	var material := _materials[_element]
	Steampunk.add_halo(self, Vector3.ZERO, look[2], 2.2)
	MonsterVisual.blob(self, Vector3.ZERO, Vector3.ONE * 0.42, material)
	MonsterVisual.blob(self, -_direction * 0.28, Vector3.ONE * 0.28, material)
	MonsterVisual.blob(self, -_direction * 0.5, Vector3.ONE * 0.16, material)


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
		_player.health.take_damage(_damage * randf_range(0.9, 1.1), false, _source if is_instance_valid(_source) else null, _element == "fire")
		_burst()


func _burst() -> void:
	Vfx.shockwave(self, global_position * Vector3(1, 0, 1) + Vector3.UP * 0.1, 1.2, LOOKS[_element][3], 0.25)
	queue_free()
