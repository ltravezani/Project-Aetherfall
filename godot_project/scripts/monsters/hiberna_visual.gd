extends HumanoidVisual
## Hiberna, a Regente do Inverno: rainha coberta de geada, com coroa de cristal, um mostrador de relógio
## girando às costas e uma foice em forma de ponteiro.

const ICE := Color("#a8e8ff")
## Deita uma argola no plano do chão.
const FLAT := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)

var _hands: Array[Node3D] = []
var _dial := Node3D.new()
var _pace := 1.0
var _light: OmniLight3D


func _ready() -> void:
	super()
	_add_crown()
	_add_dial()
	_add_gown()
	_add_scythe()
	var frost := GPUParticles3D.new()
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	process.emission_ring_axis = Vector3.UP
	process.emission_ring_radius = 0.75
	process.emission_ring_inner_radius = 0.3
	process.emission_ring_height = 0.2
	process.direction = Vector3.UP
	process.spread = 25.0
	process.initial_velocity_min = 0.2
	process.initial_velocity_max = 0.6
	process.gravity = Vector3(0, 0.1, 0)
	process.orbit_velocity_min = 0.1
	process.orbit_velocity_max = 0.2
	var flake := QuadMesh.new()
	flake.size = Vector2.ONE * 0.05
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.albedo_texture = Steampunk.halo_texture()
	look.albedo_color = Color(0.85, 0.96, 1.0, 1.0)
	flake.material = look
	frost.process_material = process
	frost.draw_pass_1 = flake
	frost.amount = 40
	frost.lifetime = 2.2
	add_child(frost)
	_light = OmniLight3D.new()
	_light.light_color = ICE
	_light.light_energy = 1.5
	_light.omni_range = 6.0
	_light.position.y = 1.2
	add_child(_light)


func _process(delta: float) -> void:
	_hands[0].rotate_object_local(Vector3.BACK, -delta * 1.5 * _pace)
	_hands[1].rotate_object_local(Vector3.BACK, -delta * 0.35 * _pace)
	_dial.rotate_object_local(Vector3.BACK, delta * 0.12 * _pace)


func cast(duration: float) -> void:
	_busy = true
	character.animation_player.stop(true)
	character.play("Spell_Simple_Shoot", character.animation_player.get_animation("Spell_Simple_Shoot").length / duration)
	create_tween().tween_callback(func() -> void: _busy = false).set_delay(duration)


## A cada fase os ponteiros correm mais e a geada brilha mais.
func set_phase(phase: int) -> void:
	_pace = 1.0 + 2.2 * phase
	_light.light_energy = 1.5 + 0.7 * phase
	character.glow = 0.1 + 0.09 * phase
	character.set_flash(0.0)


## O gelo se parte e o relógio para.
func die() -> float:
	_pace = 0.0
	Sfx.play("break", self, -4.0)
	return super()


func _add_crown() -> void:
	var ice := MeshKit.begin()
	for i in 9:
		var angle := PI * (i - 4) / 7.0
		var tall := 0.34 - absf(i - 4) * 0.045
		MeshKit.crystal(ice, Vector3(sin(angle) * 0.105, 0.19, cos(angle) * 0.09 + 0.01), Vector3(sin(angle) * 0.42, 1.0, cos(angle) * 0.22).normalized(), tall, 0.026, Color.WHITE)
	var band := MeshKit.begin()
	MeshKit.hoop(band, Vector3(0, 0.185, 0.01), 0.115, 0.013, 0.0, TAU, FLAT)
	_attach("Head", ice, MeshKit.matte(ICE, 0.75))
	_attach("Head", band, Steampunk.metal_material(Steampunk.BRASS))


## Mostrador às costas: aro de latão, doze marcas de gelo e dois ponteiros.
func _add_dial() -> void:
	var root := Node3D.new()
	root.position = Vector3(0, 0.2, -0.24)
	var rim := MeshKit.begin()
	MeshKit.hoop(rim, Vector3.ZERO, 0.6, 0.026)
	MeshKit.hoop(rim, Vector3.ZERO, 0.47, 0.012)
	var marks := MeshKit.begin()
	for i in 12:
		var way := Vector3(sin(TAU * i / 12.0), cos(TAU * i / 12.0), 0)
		MeshKit.crystal(marks, way * 0.5, way, 0.34 if i % 3 == 0 else 0.2, 0.035, Color.WHITE)
	MeshKit.instance(_dial, rim, Steampunk.metal_material(Steampunk.BRASS))
	MeshKit.instance(_dial, marks, MeshKit.matte(ICE, 0.6))
	root.add_child(_dial)
	for hand: Array in [[0.44, 0.03], [0.3, 0.042]]:
		var tool := MeshKit.begin()
		MeshKit.plate(tool, [Vector2(-hand[1], 0.0), Vector2(0.0, -0.08), Vector2(hand[1], 0.0), Vector2(0.0, hand[0])], 0.02)
		var pointer := MeshKit.instance(root, tool, Steampunk.metal_material(Color("#cfd8e6")))
		pointer.position.z = -0.02 - 0.02 * _hands.size()
		_hands.append(pointer)
	character.attach_to_bone(root, "spine_03")


## Saia de placas de gelo e ombreiras de cristal.
func _add_gown() -> void:
	var skirt := MeshKit.begin()
	for i in 14:
		var angle := TAU * i / 14.0
		var way := Vector3(sin(angle), 0, cos(angle))
		# Aberta na frente, para as pernas se mexerem.
		var tall := 0.62 if absf(angle_difference(angle, 0.0)) > 0.5 else 0.3
		MeshKit.crystal(skirt, way * 0.15 + Vector3.UP * 0.02, (way * 0.38 + Vector3.DOWN).normalized(), tall, 0.062, Color.WHITE)
	_attach("pelvis", skirt, MeshKit.matte(Color("#6fb4e6"), 0.28))
	var belt := MeshKit.begin()
	MeshKit.hoop(belt, Vector3(0, 0.03, 0), 0.165, 0.022, 0.0, TAU, FLAT)
	_attach("pelvis", belt, Steampunk.metal_material(Steampunk.BRASS))
	var shoulders := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		for k in 5:
			MeshKit.crystal(shoulders, Vector3(side * (0.14 + k * 0.016), 0.13, -0.03 + k * 0.016), Vector3(side * (0.5 + k * 0.35), 1.0, 0.25 - k * 0.14).normalized(), 0.4 - k * 0.045, 0.044, Color.WHITE)
	_attach("spine_03", shoulders, MeshKit.matte(ICE, 0.5))


func _add_scythe() -> void:
	var staff := Node3D.new()
	var shaft := MeshKit.begin()
	MeshKit.tube(shaft, [Vector3(0, -0.95, 0), Vector3(0, 1.15, 0)], [0.022, 0.024], 7)
	for y: float in [-0.6, 0.35, 1.05]:
		MeshKit.lathe(shaft, [Vector2(0.022, y - 0.04), Vector2(0.045, y), Vector2(0.022, y + 0.04)], 8)
	MeshKit.instance(staff, shaft, Steampunk.metal_material(Steampunk.BRASS))
	var blade := MeshKit.begin()
	# Lâmina curva, que afina até a ponta.
	var outline := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		outline.append(Vector2(sin(t * 1.75) * 0.78, 1.02 + cos(t * 1.75) * 0.3 - t * 0.1))
	for i in range(7, -1, -1):
		var t := i / 8.0
		outline.append(Vector2(sin(t * 1.75) * 0.72, 1.02 + cos(t * 1.75) * 0.3 - t * 0.1 - 0.17 * (1.0 - t) - 0.02))
	MeshKit.plate(blade, outline, 0.03, 0.02)
	MeshKit.instance(staff, blade, MeshKit.matte(ICE, 0.8))
	var tip := MeshKit.begin()
	MeshKit.crystal(tip, Vector3(0, 1.12, 0), Vector3.UP, 0.5, 0.05, Color.WHITE)
	MeshKit.crystal(tip, Vector3(0, 1.08, 0), Vector3(-1, 0.4, 0).normalized(), 0.26, 0.04, Color.WHITE)
	MeshKit.instance(staff, tip, MeshKit.matte(ICE, 0.8))
	WeaponGrip.equip(character, staff)


func _attach(bone: String, tool: SurfaceTool, material: Material) -> void:
	var holder := Node3D.new()
	MeshKit.instance(holder, tool, material)
	character.attach_to_bone(holder, bone)
