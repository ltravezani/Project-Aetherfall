extends MonsterVisual
## Esqueleto das Brasas: modelo e animações próprios do Quaternius, com brasas acesas nos ossos.

const RUN_SPEED := 4.4
const GLOW := 0.05

static var _library: AnimationLibrary

var _busy := false
var _speed := 0.0
var _materials: Array[ShaderMaterial] = []
var _player: AnimationPlayer


func _ready() -> void:
	_player = $Body.find_children("*", "AnimationPlayer", true, false)[0]
	if _library == null:
		_library = _clean_animations()
	_player.add_animation_library("ossos", _library)
	for mesh: MeshInstance3D in $Body.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var toon := ShaderMaterial.new()
			toon.shader = CharacterModel.TOON_SHADER
			toon.set_shader_parameter("albedo_color", (mesh.mesh.surface_get_material(surface) as BaseMaterial3D).albedo_color * Color(0.95, 0.82, 0.72))
			mesh.set_surface_override_material(surface, toon)
			_materials.append(toon)
	_set_glow(Color("#ff6a1f"), GLOW)
	_play("Idle")
	_player.seek(randf())


func set_motion(speed: float) -> void:
	_speed = speed
	if not _busy:
		if speed < 0.2:
			_play("Idle")
		else:
			_play("Running", maxf(0.45, speed / RUN_SPEED))


func wind_up(duration: float) -> void:
	_busy = true
	_player.stop(true)
	_play("Attack", _player.get_animation("ossos/Attack").length * 0.45 / duration)


func strike() -> void:
	Sfx.play("swing", self, -12.0)
	create_tween().tween_callback(func() -> void: _busy = false).set_delay(0.4)


func set_stunned(stunned: bool) -> void:
	_busy = stunned
	if stunned:
		_play("Idle", 0.2)


## Os ossos se montam a partir do chão quando Ignis os invoca.
func rise() -> void:
	_busy = true
	_play("Spawn", 1.4)
	create_tween().tween_callback(func() -> void: _busy = false).set_delay(_player.get_animation("ossos/Spawn").length / 1.4)


func flash() -> void:
	_set_glow(Color.WHITE, 0.8)
	create_tween().tween_callback(_set_glow.bind(Color("#ff6a1f"), GLOW)).set_delay(0.09)


func die() -> float:
	_busy = true
	_play("Death", 1.3)
	return 2.2


func _play(animation: String, speed := 1.0) -> void:
	_player.play("ossos/" + animation, 0.12, speed)


func _set_glow(color: Color, amount: float) -> void:
	for material in _materials:
		material.set_shader_parameter("upgrade_glow_color", color)
		material.set_shader_parameter("upgrade_glow_intensity", amount)


## Troca "SkeletonArmature|Skeleton_Idle" por "Idle" e marca as animações que se repetem.
func _clean_animations() -> AnimationLibrary:
	var library := AnimationLibrary.new()
	for original in _player.get_animation_list():
		var animation: Animation = _player.get_animation(original).duplicate()
		var short := original.get_slice("Skeleton_", 1)
		animation.loop_mode = Animation.LOOP_LINEAR if short in ["Idle", "Running"] else Animation.LOOP_NONE
		library.add_animation(short, animation)
	return library
