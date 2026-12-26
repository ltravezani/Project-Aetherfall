class_name SteamTurret
extends Node3D
## Torreta a vapor do Artífice: gira para o monstro mais próximo e atira até a pressão acabar.

const RANGE := 11.0
const INTERVAL := 0.7
## Segundos finais em que o vapor escapa.
const STEAM_FROM := 3.0

static var _meshes: Dictionary[String, ArrayMesh] = {}

## Marco da skill: quando a pressão acaba, a caldeira estoura.
var explodes := false

var _combat: PlayerCombat
var _left := 0.0
var _power := 1.0
var _until_shot := 0.6
var _until_steam := 0.0
var _head: Node3D
var _gear: MeshInstance3D


## Tira as torretas que ainda estiverem de pé, para as novas tomarem o lugar.
static func clear(combat: PlayerCombat) -> void:
	for old in combat.get_tree().get_nodes_in_group("player_turrets"):
		old.remove_from_group("player_turrets")
		old.queue_free()


static func place(combat: PlayerCombat, at: Vector3, seconds: float, power: float) -> SteamTurret:
	var turret := SteamTurret.new()
	turret._combat = combat
	turret._left = seconds
	turret._power = power
	turret.position = at
	combat.player.get_parent().add_child(turret)
	return turret


func _ready() -> void:
	add_to_group("player_turrets")
	if _meshes.is_empty():
		_make_meshes()
	_piece(self, "legs", Steampunk.IRON)
	_head = Node3D.new()
	_head.position.y = 1.0
	add_child(_head)
	_piece(_head, "body", Steampunk.COPPER)
	_piece(_head, "barrel", Steampunk.BRASS)
	var eye := MeshInstance3D.new()
	eye.mesh = _meshes["eye"]
	eye.material_override = PlayerBolt.glow_material(Color(_combat.effect_color(), 1.0))
	_head.add_child(eye)
	_gear = MeshInstance3D.new()
	_gear.mesh = Steampunk.gear_mesh(0.24, 9, 0.07)
	_gear.material_override = Steampunk.metal_material(Steampunk.BRASS)
	_gear.position = Vector3(0.27, 0.0, 0.05)
	_gear.rotation.y = PI / 2.0
	_head.add_child(_gear)
	scale = Vector3.ONE * 0.1
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	SkillFx.dust_ring(self, global_position, 0.7, 14)
	SkillFx.burst(self, global_position + Vector3.UP * 0.8, "steam", Color(0.88, 0.9, 0.94, 0.45), 8, 1.0)
	Sfx.play("anvil", self, -10.0)


## Botas da Corda Infinita: a mola volta a ser apertada.
func rewind(seconds: float) -> void:
	if _left <= 0.0:
		return
	_left += seconds
	var tone: Array = SkillFx.PALETTE["gold"]
	SkillFx.flash(self, global_position + Vector3.UP, tone[1], 1.8)
	SkillFx.burst(self, global_position + Vector3.UP, "gear", tone[0], 5, 0.7)
	SkillFx.lightning(self, global_position + Vector3.UP * 1.5, global_position + Vector3.UP * 0.2, tone[0], 0.25, 0.12)
	Vfx.floating_text(self, global_position + Vector3.UP * 1.9, "+%d s" % roundi(seconds), tone[1])
	Sfx.play("anvil", self, -8.0, 0.3)


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		set_physics_process(false)
		if explodes:
			var fire: Array = SkillFx.PALETTE["fire"]
			Vfx.shockwave(self, global_position, 3.0, Color(fire[0], 0.6), 0.35, _combat.edge_color())
			SkillFx.flash(self, global_position + Vector3.UP * 0.9, fire[1], 3.2)
			SkillFx.burst(self, global_position + Vector3.UP * 0.9, "gear", Steampunk.BRASS, 12, 1.1, Vector3.UP, 60.0)
			SkillFx.burst(self, global_position + Vector3.UP * 0.9, "spark", fire[1], 14, 1.1, Vector3.UP, 100.0)
			SkillFx.burst(self, global_position + Vector3.UP * 0.9, "smoke", Color(0.2, 0.17, 0.16, 0.5), 8, 1.2)
			SkillFx.mark(self, global_position, "burn", 1.8, fire[0], 2.0)
			SkillFx.light(self, global_position, fire[0])
			SkillFx.flip(self, global_position + Vector3.UP * 1.3, "explosion", Color.WHITE, 5.0)
			SkillFx.hold(self, 0.05)
			Sfx.play("impact", self, -4.0)
			_combat.strike(_combat.monsters_within(global_position, 3.0), 1.0)
		var tween := create_tween()
		tween.tween_property(self, "scale", Vector3.ONE * 0.05, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		tween.tween_callback(queue_free)
		return
	_gear.rotate_object_local(Vector3.BACK, delta * 4.0)
	# Nos últimos segundos a pressão escapa cada vez mais.
	_until_steam -= delta
	if _left < STEAM_FROM and _until_steam <= 0.0:
		var ending := 1.0 - _left / STEAM_FROM
		_until_steam = lerpf(0.55, 0.2, ending)
		SkillFx.burst(self, global_position + _head.global_basis * Vector3(-0.1, 0.42, 0.12) + Vector3.UP, "steam", Color(0.9, 0.92, 0.95, 0.3 + ending * 0.3), 4 + roundi(ending * 5.0), 0.8 + ending * 0.7, Vector3.UP, 25.0)
	var target: Monster = null
	var nearest := RANGE
	for monster in _combat.monsters_within(global_position, RANGE):
		var distance := _combat.flat_distance(global_position, monster.global_position)
		if distance < nearest:
			nearest = distance
			target = monster
	_until_shot -= delta
	if target == null:
		return
	var way := target.global_position - global_position
	var yaw := atan2(-way.x, -way.z)
	_head.rotation.y = lerp_angle(_head.rotation.y, yaw, 1.0 - exp(-14.0 * delta))
	if _until_shot <= 0.0:
		_until_shot = INTERVAL
		var ahead := Vector3(-sin(yaw), 0.0, -cos(yaw))
		PlayerBolt.launch(_combat, yaw, "rune", _combat.effect_color(), _power, global_position + Vector3.UP * PlayerBolt.HEIGHT + ahead * 0.5)
		SkillFx.flash(self, global_position + Vector3.UP * 1.02 + ahead * 0.85, _combat.effect_color(), 1.1, "clarao", 0.1)
		Sfx.play("swing", self, -14.0, 0.3)
		_head.position.z = 0.0
		var kick := create_tween()
		kick.tween_property(_head, "position", Vector3(0, 1.0, 0) - ahead * 0.12, 0.05)
		kick.tween_property(_head, "position", Vector3(0, 1.0, 0), 0.18)


func _piece(parent: Node3D, mesh: String, color: Color) -> void:
	var node := MeshInstance3D.new()
	node.mesh = _meshes[mesh]
	node.material_override = Steampunk.metal_material(color)
	parent.add_child(node)


static func _make_meshes() -> void:
	var legs := MeshKit.begin()
	for i in 3:
		var out := Vector3(cos(TAU * i / 3.0 + PI / 6.0), 0, sin(TAU * i / 3.0 + PI / 6.0))
		MeshKit.tube(legs, [Vector3(0, 0.85, 0), out * 0.32 + Vector3.UP * 0.55, out * 0.6], [0.07, 0.055, 0.035], 6)
	MeshKit.lathe(legs, [Vector2(0.0, 0.7), Vector2(0.16, 0.72), Vector2(0.12, 0.9), Vector2(0.0, 0.92)], 10)
	_meshes["legs"] = legs.commit()
	var body := MeshKit.begin()
	MeshKit.lathe(body, [Vector2(0.0, -0.24), Vector2(0.22, -0.16), Vector2(0.27, 0.02), Vector2(0.2, 0.2), Vector2(0.0, 0.27)], 12)
	_meshes["body"] = body.commit()
	var barrel := MeshKit.begin()
	MeshKit.tube(barrel, [Vector3(0, 0.02, -0.15), Vector3(0, 0.02, -0.62), Vector3(0, 0.02, -0.63), Vector3(0, 0.02, -0.74)], [0.075, 0.065, 0.1, 0.1], 9)
	MeshKit.tube(barrel, [Vector3(-0.1, 0.2, 0.1), Vector3(-0.1, 0.42, 0.12)], [0.05, 0.05], 7)
	_meshes["barrel"] = barrel.commit()
	var eye := MeshKit.begin()
	MeshKit.tube(eye, [Vector3(0, 0.02, -0.7), Vector3(0, 0.02, -0.76)], [0.07, 0.07], 8)
	MeshKit.lathe(eye, [Vector2(0.0, -0.05), Vector2(0.06, 0.0), Vector2(0.0, 0.05)], 8, Color.WHITE, Vector3(-0.12, 0.12, -0.17))
	_meshes["eye"] = eye.commit()
