class_name ElitePower
extends Node3D
## O que um monstro de elite tem a mais: o aro no chão, a aura e o poder.
## Veloz e Blindado mudam os números em Monster; o rastro de fogo e a explosão acontecem aqui.

## Poder -> [nome que segue o do monstro, cor].
const POWERS: Dictionary[String, Array] = {
	"swift": ["Veloz", Color("#6fe0ff")], "armored": ["Blindado", Color("#ffd27a")],
	"explosive": ["Explosivo", Color("#d08bff")], "fiery": ["Ardente", Color("#ff6a2c")],
}
const SIZE := 1.25
const ARMOR := 40.0
const BLAST_RADIUS := 3.4
const BLAST_DELAY := 1.2
## Múltiplos do ataque do monstro.
const BLAST_POWER := 1.6
const FIRE_POWER := 0.3
const FIRE_STEP := 1.4
const FIRE_TIME := 3.0
const FIRE_RADIUS := 0.85
const FIRE_INTERVAL := 0.6
const MOST_FIRES := 7

static var _ring: ArrayMesh
static var _flames: QuadMesh

var _monster: Monster
var _halo: MeshInstance3D
var _last_fire := Vector3.INF
var _fires: Array[Node3D] = []
var _until_burn := 0.0
var _until_spark := 0.0


static func color(power: String) -> Color:
	return POWERS[power][1]


static func create(monster: Monster) -> ElitePower:
	var node := ElitePower.new()
	node.name = "ElitePower"
	node._monster = monster
	return node


func _ready() -> void:
	_halo = MeshInstance3D.new()
	_halo.mesh = _ring_mesh()
	var look := MeshKit.matte(color(_monster.elite), 1.5)
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	_halo.material_override = look
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.scale = Vector3.ONE * (_monster.body_radius + 0.55)
	_halo.position.y = 0.09
	_halo.visibility_range_end = 40.0
	add_child(_halo)
	Steampunk.add_halo(self, Vector3.UP * _monster._behavior["height"] * 0.5, Color(color(_monster.elite), 0.55), _monster._behavior["height"] * 1.7)
	_monster.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	_halo.rotation.y += delta * (2.6 if _monster.elite == "swift" else 0.8)
	_update_fires(delta)
	if not _monster.is_alive() or not _monster._visual.visible:
		return
	_until_spark -= delta
	if _until_spark <= 0.0:
		_until_spark = randf_range(0.5, 0.9)
		var middle: Vector3 = _monster.global_position + Vector3.UP * _monster._behavior["height"] * 0.5
		match _monster.elite:
			"swift":
				SkillFx.burst(_monster, middle, "steam", Color(color("swift"), 0.4), 4, 0.8)
			"armored":
				SkillFx.burst(_monster, middle, "spark", color("armored"), 3, 0.5)
			"explosive":
				SkillFx.burst(_monster, middle, "star", color("explosive"), 4, 0.6)
			"fiery":
				SkillFx.burst(_monster, middle, "ember", color("fiery"), 6, 0.9)
	if _monster.elite == "fiery" and _monster.is_chasing() and _monster.global_position.distance_to(_last_fire) > FIRE_STEP:
		_last_fire = _monster.global_position
		_light_fire(_last_fire)


# --- Rastro de fogo --------------------------------------------------------------------------


func _light_fire(at: Vector3) -> void:
	_fires = _fires.filter(func(fire: Variant) -> bool: return is_instance_valid(fire))
	if _fires.size() >= MOST_FIRES:
		return
	var fire := Node3D.new()
	_monster.get_parent().add_child(fire)
	fire.global_position = at
	_fires.append(fire)
	for i in 3:
		var flame := MeshInstance3D.new()
		flame.mesh = _flame_mesh()
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.position = Vector3(cos(i * 2.1 + at.x), 0.0, sin(i * 2.1 + at.x)) * 0.38
		fire.add_child(flame)
		var tween := flame.create_tween()
		flame.scale = Vector3.ONE * 0.05
		tween.tween_property(flame, "scale", Vector3.ONE * (1.0 - i * 0.16), 0.2)
		for k in 6:
			tween.tween_property(flame, "scale:y", (0.75 if (k + i) % 2 == 0 else 1.15) * (1.0 - i * 0.16), (FIRE_TIME - 0.5) / 6.0)
		tween.tween_property(flame, "scale", Vector3.ONE * 0.05, 0.3)
	fire.create_tween().tween_callback(fire.queue_free).set_delay(FIRE_TIME)
	SkillFx.mark(_monster, at, "burn", 0.95, color("fiery"), FIRE_TIME / 0.6, 0.1)


func _update_fires(delta: float) -> void:
	_until_burn -= delta
	if _fires.is_empty() or _until_burn > 0.0:
		return
	var player := _monster._player
	if not player.can_be_hit():
		return
	for fire: Variant in _fires:
		if is_instance_valid(fire) and _flat(fire.global_position - player.global_position) < FIRE_RADIUS:
			_until_burn = FIRE_INTERVAL
			player.health.take_damage(_monster.data["atk"] * FIRE_POWER, false, null, true)
			return


# --- Morte -----------------------------------------------------------------------------------


func _on_died(_dead: Monster) -> void:
	_halo.hide()
	if _monster.elite == "explosive":
		_arm_blast()


## A explosão vem depois da morte, com o círculo de aviso: dá tempo de sair.
func _arm_blast() -> void:
	var world := _monster.get_parent()
	var point := _monster.global_position
	var player := _monster._player
	var damage: float = _monster.data["atk"] * BLAST_POWER
	var tone := color("explosive")
	Vfx.telegraph(_monster, point, BLAST_RADIUS, BLAST_DELAY).set_instance_shader_parameter("ring_color", Color(tone, 0.8))
	var fuse := Node3D.new()
	world.add_child(fuse)
	fuse.global_position = point
	fuse.create_tween().tween_callback(func() -> void:
		Vfx.shockwave(fuse, point, BLAST_RADIUS, Color(tone, 0.8), 0.4)
		SkillFx.flash(fuse, point + Vector3.UP * 0.8, tone, 4.0)
		SkillFx.flip(fuse, point + Vector3.UP * 1.2, "blast", Color.WHITE, BLAST_RADIUS * 1.9)
		SkillFx.burst(fuse, point + Vector3.UP * 0.6, "star", tone, 20, 1.6, Vector3.UP, 120.0)
		SkillFx.mark(fuse, point, "burn", BLAST_RADIUS * 0.8, tone, 2.5)
		Sfx.play("impact", fuse, -4.0)
		if is_instance_valid(player) and player.can_be_hit() and _flat(player.global_position - point) < BLAST_RADIUS:
			player.health.take_damage(damage * randf_range(0.9, 1.1), false, null)
		fuse.queue_free()).set_delay(BLAST_DELAY)


static func _flat(offset: Vector3) -> float:
	return Vector2(offset.x, offset.z).length()


# --- Desenho ---------------------------------------------------------------------------------


## Aro com dentes de coroa, deitado sob o monstro.
static func _ring_mesh() -> ArrayMesh:
	if _ring == null:
		var tool := MeshKit.begin()
		for i in 36:
			var a := Vector3(cos(TAU * i / 36.0), 0, sin(TAU * i / 36.0))
			var b := Vector3(cos(TAU * (i + 1) / 36.0), 0, sin(TAU * (i + 1) / 36.0))
			MeshKit.quad(tool, a * 0.9, a, b, b * 0.9)
		for i in 6:
			var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 6.0)
			var side := way.cross(Vector3.UP) * 0.13
			MeshKit.triangle(tool, way * 1.0 - side, way * 1.26, way * 1.0 + side)
		_ring = tool.commit()
	return _ring


## Chama de frente para a câmera, com a base no chão.
static func _flame_mesh() -> QuadMesh:
	if _flames == null:
		_flames = QuadMesh.new()
		_flames.size = Vector2(1.3, 1.5)
		_flames.center_offset.y = 0.6
		var look := StandardMaterial3D.new()
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		look.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		look.billboard_keep_scale = true
		look.disable_fog = true
		look.albedo_texture = load(SkillFx.TEXTURES % "chama")
		look.albedo_color = Color("#ff6f24")
		_flames.material = look
	return _flames
