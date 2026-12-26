class_name ClockPendulum
extends Node3D
## Pêndulo do relógio da Torre: uma lâmina que varre o corredor de um lado ao outro. Fere quem está no caminho;
## o dash passa ileso, e junto às paredes ela sobe demais para alcançar alguém.

const PIVOT := 8.0
const ARM := 7.3
const SWING := 0.86
const PERIOD := 3.6
## Metade da largura do golpe, ao longo e ao longo do corredor, e a altura até onde a lâmina alcança.
const HALF_BLADE := 1.3
const HALF_DEPTH := 0.95
const REACH_HEIGHT := 2.0
const DAMAGE_RATIO := 0.2
const HIT_INTERVAL := 0.9

static var _iron: ArrayMesh
static var _brass: ArrayMesh
static var _blade: ArrayMesh

## Atraso, em segundos, para os pêndulos baterem fora de compasso.
var phase := 0.0

var _time := 0.0
var _hit_left := 0.0
var _side := 0.0
var _arm := Node3D.new()
var _mark: MeshInstance3D
var _player: Player


func _ready() -> void:
	if _iron == null:
		_make_meshes()
	_player = get_tree().get_first_node_in_group("player")
	_arm.position.y = PIVOT
	add_child(_arm)
	for part: Array in [[_iron, Steampunk.metal_material(Steampunk.IRON)], [_brass, Steampunk.metal_material(Steampunk.BRASS)], [_blade, Steampunk.metal_material(Color("#b8c8dc"))]]:
		var mesh := MeshInstance3D.new()
		mesh.mesh = part[0]
		mesh.material_override = part[1]
		mesh.visibility_range_end = 60.0
		_arm.add_child(mesh)
	# Risco no chão: mostra por onde a lâmina passa e onde ela está agora.
	var strip := _plane(Vector2(10.4, HALF_DEPTH * 2.0), Color(0.55, 0.85, 1.0, 0.13))
	strip.position.y = 0.05
	_mark = _plane(Vector2(HALF_BLADE * 2.0, HALF_DEPTH * 2.0), Color(1.0, 0.45, 0.2, 0.5))
	_mark.position.y = 0.07
	_time = phase


func _physics_process(delta: float) -> void:
	_time += delta
	_hit_left -= delta
	var angle := SWING * sin(TAU * _time / PERIOD)
	_arm.rotation.z = angle
	var blade := blade_point()
	_mark.position.x = blade.x
	_mark.visible = blade.y < REACH_HEIGHT
	if signf(angle) != _side and absf(angle) < 0.3:
		_side = signf(angle)
		if _player.global_position.distance_to(global_position) < 24.0:
			Sfx.play("swing", self, -14.0, 0.12)
	if _hit_left <= 0.0 and blade.y < REACH_HEIGHT and _is_touching(blade):
		_hit_left = HIT_INTERVAL
		# Fere uma parte da vida máxima, sem contar a defesa.
		_player.health.take_damage(_player.health.maximum * DAMAGE_RATIO * (100.0 + _player.health.defense) / 100.0, false, self)


## Ponta de baixo da lâmina, no espaço deste nó.
func blade_point() -> Vector3:
	return Vector3(sin(_arm.rotation.z) * ARM, PIVOT - cos(_arm.rotation.z) * ARM, 0.0)


func _is_touching(blade: Vector3) -> bool:
	var local := to_local(_player.global_position)
	return absf(local.x - blade.x) < HALF_BLADE and absf(local.z) < HALF_DEPTH and _player.can_be_hit()


func _plane(size: Vector2, color: Color) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = size
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	plane.material = material
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 45.0
	add_child(node)
	return node


static func _make_meshes() -> void:
	var iron := MeshKit.begin()
	MeshKit.tube(iron, [Vector3(0, 0.3, 0), Vector3(0, -ARM + 1.2, 0)], [0.09, 0.07], 6)
	MeshKit.tube(iron, [Vector3(0, 0, -0.5), Vector3(0, 0, 0.5)], [0.2, 0.2], 10)
	_iron = iron.commit()
	var brass := MeshKit.begin()
	MeshKit.tube(brass, [Vector3(0, -ARM + 1.75, -0.2), Vector3(0, -ARM + 1.75, 0.2)], [0.62, 0.62], 18)
	MeshKit.hoop(brass, Vector3(0, -ARM + 1.75, 0.0), 0.66, 0.09)
	_brass = brass.commit()
	var blade := MeshKit.begin()
	var outline := PackedVector2Array()
	for i in 13:
		var angle := lerpf(-1.05, 1.05, i / 12.0)
		outline.append(Vector2(sin(angle) * 1.45, -ARM + 1.45 - cos(angle) * 1.45))
	for i in 9:
		var angle := lerpf(0.75, -0.75, i / 8.0)
		outline.append(Vector2(sin(angle) * 1.3, -ARM + 1.95 - cos(angle) * 1.0))
	MeshKit.plate(blade, outline, 0.14, 0.09)
	_blade = blade.commit()
