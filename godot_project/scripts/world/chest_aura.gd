class_name ChestAura
extends Node3D
## Aura do baú de prêmio: anel no chão, onda que se repete, feixe e faíscas. Some quando o baú é aberto.
## O anel é turquesa e o feixe é dourado: um dos dois sempre contrasta com o chão do mapa.

const RING := Color("#5ff0ff")
const GOLD := Color("#ffd257")
const RING_SIZE := 4.4
const WAVE_SIZE := 6.4
const WAVE_TIME := 1.8
const BEAM_HEIGHT := 9.0
const BEAM_SHADER := preload("res://assets/shaders/loot_beam.gdshader")

var _age := 0.0
## De 0 a 1: cresce quando o baú aparece e volta a zero quando é aberto.
var _strength := 0.0
var _ring: MeshInstance3D
var _wave: MeshInstance3D
var _beam: MeshInstance3D
var _halo: MeshInstance3D
var _sparks: CPUParticles3D


static func add_to(chest: CryptObject) -> ChestAura:
	var aura := ChestAura.new()
	aura.name = "Aura"
	chest.add_child(aura)
	chest.used.connect(aura.fade)
	return aura


func _ready() -> void:
	# O desenho do chão acompanha o terreno, por isso não gira com o baú.
	global_rotation = Vector3.ZERO
	_ring = _ground_ring(RING_SIZE, 0.09)
	_wave = _ground_ring(WAVE_SIZE, 0.12)
	_wave.set_instance_shader_parameter("fill", 0.0)
	_add_beam()
	_halo = Steampunk.add_halo(self, Vector3(0, 0.9, 0), GOLD, 4.2)
	_add_sparks()
	create_tween().tween_property(self, "_strength", 1.0, 0.5)
	_process(0.0)


func _process(delta: float) -> void:
	_age += delta
	var beat := 0.5 + 0.5 * sin(_age * 3.4)
	_ring.set_instance_shader_parameter("ring_color", Color(RING, _strength * lerpf(0.75, 1.0, beat)))
	_ring.set_instance_shader_parameter("fill", lerpf(0.22, 0.38, beat))
	var turn := fmod(_age, WAVE_TIME) / WAVE_TIME
	_wave.set_instance_shader_parameter("progress", lerpf(0.3, 1.0, turn))
	_wave.set_instance_shader_parameter("ring_color", Color(GOLD, _strength * (1.0 - turn)))
	_beam.set_instance_shader_parameter("beam_color", Color(GOLD, _strength * lerpf(0.75, 1.0, beat)))
	_halo.scale = Vector3.ONE * maxf(0.01, _strength * lerpf(3.8, 4.6, beat))


func fade() -> void:
	_sparks.emitting = false
	var tween := create_tween()
	tween.tween_property(self, "_strength", 0.0, 0.8)
	tween.tween_callback(queue_free)


func _ground_ring(size: float, lift: float) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = Vfx.RING_SHADER
	return _add_mesh(Vfx.draped_plane(global_position, size, lift), material)


func _add_beam() -> void:
	var tube := CylinderMesh.new()
	tube.top_radius = 0.75
	tube.bottom_radius = 0.75
	tube.height = BEAM_HEIGHT
	tube.radial_segments = 20
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	var material := ShaderMaterial.new()
	material.shader = BEAM_SHADER
	material.set_shader_parameter("beam_height", BEAM_HEIGHT)
	_beam = _add_mesh(tube, material)
	_beam.position.y = BEAM_HEIGHT / 2.0


func _add_sparks() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.2
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_texture = Steampunk.halo_texture()
	material.albedo_color = Color("#fff0b0")
	quad.material = material
	_sparks = CPUParticles3D.new()
	_sparks.mesh = quad
	_sparks.amount = 22
	_sparks.lifetime = 1.8
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_sparks.emission_ring_axis = Vector3.UP
	_sparks.emission_ring_radius = 1.9
	_sparks.emission_ring_inner_radius = 1.2
	_sparks.emission_ring_height = 0.1
	_sparks.direction = Vector3.UP
	_sparks.spread = 6.0
	_sparks.gravity = Vector3.ZERO
	_sparks.initial_velocity_min = 0.9
	_sparks.initial_velocity_max = 1.7
	add_child(_sparks)


func _add_mesh(mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node
