class_name PlayerBolt
extends Node3D
## Projétil do herói: esfera arcana, flecha ou disparo rúnico. Voa rente ao chão e fere os monstros no caminho.

signal hit(monster: Monster)

const SPEEDS := {"orb": 17.0, "arrow": 25.0, "rune": 27.0}
## O que sobra quando o projétil acaba.
const END_KINDS := {"orb": "star", "arrow": "leaf", "rune": "spark"}
const HIT_RADIUS := 0.45
const HEIGHT := 1.05
const WALLS := 16

static var _materials: Dictionary[Color, ShaderMaterial] = {}
static var _arrow_mesh: ArrayMesh

var pierces := false
## Parte do dano com que o projétil volta para o herói depois de ir até o fim; zero não volta.
var returns := 0.0
## Parte do dano de cada um dos dois disparos que saem quando este passa por uma torreta; zero não divide.
var splits := 0.0
var _combat: PlayerCombat
var _kind := "orb"
var _color := Color.WHITE
var _direction := Vector3.FORWARD
var _power := 1.0
var _left := 1.0
var _struck: Array[Monster] = []
var _is_returning := false


static func launch(combat: PlayerCombat, yaw: float, kind: String, color: Color, power: float, from: Variant = null, reach := 14.0) -> PlayerBolt:
	var bolt := PlayerBolt.new()
	bolt._combat = combat
	bolt._kind = kind
	bolt._color = Color(color, 1.0)
	bolt._power = power
	bolt._direction = Vector3(-sin(yaw), 0.0, -cos(yaw))
	bolt._left = reach / SPEEDS[kind]
	var start: Vector3 = from if from != null else combat.player.global_position + Vector3.UP * HEIGHT + bolt._direction * 0.5
	bolt.position = start
	bolt.rotation.y = yaw
	combat.player.get_parent().add_child(bolt)
	return bolt


static func glow_material(color: Color) -> ShaderMaterial:
	if not _materials.has(color):
		_materials[color] = MonsterVisual.ethereal(color.darkened(0.15), color.lerp(Color.WHITE, 0.25), 0.75)
	return _materials[color]


func _ready() -> void:
	var material := glow_material(_color)
	Steampunk.add_halo(self, Vector3.ZERO, _color, 1.2 if _kind == "arrow" else 2.0)
	var width: float = {"arrow": 0.13, "rune": 0.2, "orb": 0.34}[_kind]
	FxRibbon.follow(self, _color, width, 0.2 if _kind == "arrow" else 0.24)
	if _combat.edge_color().a > 0.0:
		FxRibbon.follow(self, _combat.edge_color(), width * 0.3, 0.32)
	match _kind:
		"arrow":
			var arrow := MeshInstance3D.new()
			arrow.mesh = _get_arrow()
			arrow.material_override = MeshKit.matte(Color("#d9c39a"))
			add_child(arrow)
		"rune":
			MonsterVisual.blob(self, Vector3.ZERO, Vector3(0.18, 0.18, 0.9), material)
		_:
			MonsterVisual.blob(self, Vector3.ZERO, Vector3.ONE * 0.36, material)
			MonsterVisual.blob(self, Vector3.ZERO, Vector3.ONE * 0.2, glow_material(Color.WHITE))


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_end()
		return
	if _is_returning:
		var home := (_combat.player.global_position - global_position) * Vector3(1, 0, 1)
		if home.length() < 0.8:
			_end()
			return
		_direction = home.normalized()
		rotation.y = atan2(-_direction.x, -_direction.z)
	elif splits > 0.0:
		_split_at_turret()
	var next: Vector3 = global_position + _direction * SPEEDS[_kind] * delta
	if Vfx.terrain != null:
		var ground := Vfx.terrain.data.get_height(next)
		if not is_nan(ground):
			next.y = lerpf(next.y, ground + HEIGHT, 1.0 - exp(-20.0 * delta))
	var query := PhysicsRayQueryParameters3D.create(global_position, next, WALLS)
	if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		_end()
		return
	# O passo é maior que um monstro pequeno; confere também o meio do caminho.
	for point: Vector3 in [global_position.lerp(next, 0.5), next]:
		for monster in _combat.monsters_within(point, HIT_RADIUS):
			if monster in _struck:
				continue
			_struck.append(monster)
			_combat.strike([monster], _power)
			hit.emit(monster)
			if not pierces:
				global_position = next
				_end()
				return
	global_position = next


## O prisma da torreta abre o disparo em mais dois.
func _split_at_turret() -> void:
	for turret: Node3D in get_tree().get_nodes_in_group("player_turrets"):
		if _combat.flat_distance(global_position, turret.global_position) > 0.9:
			continue
		for side: float in [-0.26, 0.26]:
			PlayerBolt.launch(_combat, rotation.y + side, _kind, SkillFx.PALETTE["gold"][0], _power * splits, global_position).pierces = true
		SkillFx.flash(self, global_position, SkillFx.PALETTE["gold"][1], 1.8, "estrela")
		splits = 0.0
		return


func _end() -> void:
	if returns > 0.0:
		_is_returning = true
		_power *= returns
		returns = 0.0
		_left = 2.0
		_struck.clear()
		SkillFx.flash(self, global_position, SkillFx.PALETTE["gold"][1], 0.8)
		return
	_combat.break_props_at(global_position, 0.7)
	SkillFx.flash(self, global_position, _color, 0.9)
	SkillFx.burst(self, global_position, END_KINDS[_kind], _color.lerp(Color.WHITE, 0.3), 5, 0.6, -_direction + Vector3.UP * 0.4, 60.0)
	queue_free()


static func _get_arrow() -> ArrayMesh:
	if _arrow_mesh == null:
		var tool := MeshKit.begin()
		MeshKit.tube(tool, [Vector3(0, 0, 0.45), Vector3(0, 0, -0.35)], [0.018, 0.018], 5)
		MeshKit.tube(tool, [Vector3(0, 0, -0.33), Vector3(0, 0, -0.36), Vector3(0, 0, -0.55)], [0.02, 0.06, 0.004], 5, Color("#8fa0b4"))
		for i in 3:
			var out := Vector3(cos(TAU * i / 3.0), sin(TAU * i / 3.0), 0) * 0.08
			for flip in 2:
				var points := [Vector3(0, 0, 0.22), Vector3(out.x, out.y, 0.34), Vector3(out.x, out.y, 0.5), Vector3(0, 0, 0.42)]
				if flip == 1:
					points.reverse()
				MeshKit.quad(tool, points[0], points[1], points[2], points[3], Color("#e8e2d0"))
		_arrow_mesh = tool.commit()
	return _arrow_mesh
