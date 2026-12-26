class_name PatrolGuard
extends Node3D
## Guarda que faz a ronda por uma lista de pontos, ida e volta, com pausas.

## Velocidade em que a animação de caminhada foi feita.
const WALK_ANIMATION_SPEED := 0.975
const SPEED := 1.4
const PAUSE := 3.0
const TURN_SPEED := 6.0

var _route: PackedVector2Array
var _terrain: Terrain3D
var _next := 1
var _direction := 1
var _pause_left := 0.0

@onready var character: CharacterModel = $Character


## Chame antes de adicionar à cena. A rota usa coordenadas x, z do mapa.
func setup(route: PackedVector2Array, terrain: Terrain3D) -> void:
	_route = route
	_terrain = terrain
	NpcLooks.apply("guard", $Character)
	position = _on_ground(route[0])


func _ready() -> void:
	VillagerTools.guard_weapon(character, "wpn_iron_greatsword", WeaponGrip.Style.SWORD)
	character.play("Walk", SPEED / WALK_ANIMATION_SPEED)


func _physics_process(delta: float) -> void:
	if _pause_left > 0.0:
		_pause_left -= delta
		if _pause_left <= 0.0:
			character.play("Walk", SPEED / WALK_ANIMATION_SPEED)
		return

	var here := Vector2(position.x, position.z)
	var to_target := _route[_next] - here
	if to_target.length() < 0.1:
		_advance()
		return
	position = _on_ground(here.move_toward(_route[_next], SPEED * delta))
	rotation.y = lerp_angle(rotation.y, atan2(to_target.x, to_target.y), 1.0 - exp(-TURN_SPEED * delta))


func _advance() -> void:
	var is_end := _next == 0 or _next == _route.size() - 1
	if is_end:
		_direction *= -1
		_pause_left = PAUSE
		character.play("Idle")
	_next += _direction


func _on_ground(point: Vector2) -> Vector3:
	var result := Vector3(point.x, 0.0, point.y)
	result.y = _terrain.data.get_height(result)
	return result
