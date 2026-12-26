class_name Steampunk
extends Node3D
## Peças a vapor montadas por código: engrenagens que giram, caldeiras, canos, chaminés com fumaça e lampiões.

const IRON := Color(0.15, 0.14, 0.16)
const BRASS := Color(0.72, 0.47, 0.18)
const COPPER := Color(0.6, 0.27, 0.15)
const GLOW := Color(1.0, 0.55, 0.2)
## Camada "objetos".
const OBJECT_LAYER := 16
const DETAIL_RANGE := 55.0

static var _materials: Dictionary[Color, StandardMaterial3D] = {}
static var _glow_material: StandardMaterial3D
static var _gears: Dictionary[Vector2, ArrayMesh] = {}
static var _halo_mesh: QuadMesh
static var _halo_texture: GradientTexture2D
static var _halo_materials: Dictionary[Color, StandardMaterial3D] = {}
static var _smoke_mesh: QuadMesh
static var _smoke_process: ParticleProcessMaterial
static var _steam_process: ParticleProcessMaterial

## Engrenagem -> voltas em radianos por segundo.
var _spinning: Dictionary[Node3D, float] = {}


func _process(delta: float) -> void:
	for gear in _spinning:
		gear.rotate_object_local(Vector3.BACK, _spinning[gear] * delta)


# --- Conjuntos -------------------------------------------------------------------------------


## Chaminé no telhado, engrenagens na fachada e, se pedido, uma caldeira na lateral.
func dress_building(building: Node3D, with_boiler: bool) -> void:
	var model := building.get_node("Model") as MeshInstance3D
	var box := model.mesh.get_aabb()
	var place := building.global_transform
	var top := box.end.y
	var center := box.get_center()
	add_smokestack(place * Vector3(center.x + box.size.x * 0.2, top - 3.4, center.z - box.size.z * 0.12), 4.8)
	var triangles := model.mesh.generate_triangle_mesh()
	var spots: Array[Vector3] = [Vector3(center.x + 1.35, top * 0.47, 0.85), Vector3(center.x + 0.3, top * 0.47 + 0.75, 0.5)]
	var direction := 1.0
	for spot in spots:
		var hit := triangles.intersect_ray(Vector3(spot.x, spot.y, box.end.z + 1.0), Vector3.FORWARD)
		if not hit.is_empty() and absf(hit["normal"].z) > 0.8:
			var gear := add_gear(spot.z, 12 if spot.z > 0.6 else 8, 0.16, BRASS if spot.z > 0.6 else COPPER, 0.5 * direction * 0.85 / spot.z)
			gear.global_transform = Transform3D(place.basis.orthonormalized(), place * (hit["position"] + Vector3(0, 0, 0.12)))
		direction = -direction
	if with_boiler:
		add_boiler(place * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(box.end.x + 0.75, 0.0, center.z - 0.6)))


## Caldeira de cobre com cintas, fornalha acesa, manômetro, canos e vapor.
func add_boiler(place: Transform3D, size := 1.0) -> void:
	var metal := _Batch.new()
	metal.cylinder(COPPER, Vector3(0, 1.35, 0), 0.72, 1.9)
	metal.dome(COPPER, Vector3(0, 2.3, 0), 0.72, 0.45)
	metal.cylinder(IRON, Vector3(0, 0.2, 0), 0.84, 0.4)
	for height: float in [0.62, 1.35, 2.1]:
		metal.cylinder(BRASS, Vector3(0, height, 0), 0.76, 0.1)
	metal.box(IRON, Vector3(0, 0.78, 0.68), Vector3(0.62, 0.5, 0.2))
	metal.cylinder(BRASS, Vector3(0, 1.72, 0.7), 0.2, 0.12, Vector3(PI / 2.0, 0, 0))
	metal.cylinder(BRASS, Vector3(0, 2.9, 0), 0.13, 0.7)
	metal.cylinder(IRON, Vector3(0.95, 1.0, 0), 0.11, 2.0)
	metal.cylinder(IRON, Vector3(0.8, 2.0, 0), 0.11, 0.42, Vector3(0, 0, PI / 2.0))
	var boiler := Node3D.new()
	add_child(boiler)
	boiler.global_transform = place.scaled_local(Vector3.ONE * size)
	metal.build(boiler)
	var fire := MeshInstance3D.new()
	var plate := BoxMesh.new()
	plate.size = Vector3(0.42, 0.28, 0.05)
	fire.mesh = plate
	fire.material_override = glow_material()
	fire.position = Vector3(0, 0.78, 0.78)
	boiler.add_child(fire)
	_add_light(boiler, Vector3(0, 0.9, 1.5), 5.0, 1.6)
	add_plume(boiler, Vector3(0, 3.25, 0), false)
	_add_collision(boiler, 0.85 * size, 2.6)


func add_smokestack(foot: Vector3, height: float) -> void:
	var metal := _Batch.new()
	metal.cylinder(IRON, Vector3(0, height * 0.5, 0), 0.3, height)
	metal.cylinder(BRASS, Vector3(0, height - 0.18, 0), 0.4, 0.22)
	metal.cylinder(COPPER, Vector3(0, height * 0.72, 0), 0.34, 0.16)
	var stack := Node3D.new()
	add_child(stack)
	stack.global_position = foot
	metal.build(stack)
	add_plume(stack, Vector3(0, height + 0.2, 0), true)


## Grade no chão que solta vapor.
func add_vent(at: Vector3) -> void:
	var metal := _Batch.new()
	metal.cylinder(BRASS, Vector3(0, 0.03, 0), 0.62, 0.08)
	metal.cylinder(IRON, Vector3(0, 0.05, 0), 0.5, 0.08)
	for i in 4:
		metal.box(BRASS, Vector3(-0.3 + i * 0.2, 0.1, 0), Vector3(0.05, 0.03, 0.8 if i in [1, 2] else 0.55))
	var vent := Node3D.new()
	add_child(vent)
	vent.global_position = at
	metal.build(vent)
	add_plume(vent, Vector3(0, 0.15, 0), false)


## Cano grosso entre dois pontos no chão, com flanges e pés de apoio.
func add_pipe(from: Vector3, to: Vector3, radius := 0.22, color := COPPER) -> void:
	var length := from.distance_to(to)
	var metal := _Batch.new()
	metal.cylinder(color, Vector3(0, 0, -length / 2.0), radius, length, Vector3(PI / 2.0, 0, 0))
	for i in ceili(length / 2.5) + 1:
		var along := minf(i * 2.5, length)
		metal.cylinder(BRASS, Vector3(0, 0, -along), radius * 1.35, 0.14, Vector3(PI / 2.0, 0, 0))
		metal.box(IRON, Vector3(0, -0.3, -along), Vector3(0.14, 0.6, 0.14))
	var pipe := Node3D.new()
	add_child(pipe)
	pipe.global_position = from
	pipe.look_at(to, Vector3.UP)
	metal.build(pipe)
	var body := StaticBody3D.new()
	body.collision_layer = OBJECT_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(radius * 2.0, 1.4, length)
	shape.shape = box
	shape.position = Vector3(0, 0, -length / 2.0)
	body.add_child(shape)
	pipe.add_child(body)


## Cano preso à parede, sem colisão.
func add_wall_pipe(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	var metal := _Batch.new()
	metal.cylinder(COPPER, Vector3(0, 0, -length / 2.0), 0.13, length, Vector3(PI / 2.0, 0, 0))
	metal.cylinder(IRON, Vector3(0, 0.34, -length / 2.0), 0.09, length, Vector3(PI / 2.0, 0, 0))
	for i in ceili(length / 4.0):
		metal.cylinder(BRASS, Vector3(0, 0, -2.0 - i * 4.0), 0.2, 0.16, Vector3(PI / 2.0, 0, 0))
	var pipe := Node3D.new()
	add_child(pipe)
	pipe.global_position = from
	pipe.look_at(to, Vector3.UP)
	metal.build(pipe)


## Engrenagem solta, girando em torno do próprio eixo Z.
func add_gear(radius: float, teeth: int, thickness: float, color: Color, speed: float) -> Node3D:
	var gear := MeshInstance3D.new()
	gear.mesh = gear_mesh(radius, teeth, thickness)
	gear.material_override = metal_material(color)
	gear.visibility_range_end = DETAIL_RANGE
	add_child(gear)
	_spinning[gear] = speed
	return gear


## Muda a rotação de uma engrenagem de add_gear(); zero a deixa parada.
func set_speed(gear: Node3D, speed: float) -> void:
	_spinning[gear] = speed


## Luz quente no lampião de cada poste do cenário.
func light_lamp(post: Node3D) -> void:
	var lamp := Node3D.new()
	add_child(lamp)
	lamp.global_transform = post.global_transform
	_add_light(lamp, Vector3(0, 1.75, 0.87), 9.0, 2.6)


# --- Peças -----------------------------------------------------------------------------------


static func metal_material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.metallic = 0.45
		material.roughness = 0.42
		material.rim_enabled = true
		material.rim = 0.5
		material.rim_tint = 0.6
		_materials[color] = material
	return _materials[color]


static func glow_material() -> StandardMaterial3D:
	if _glow_material == null:
		_glow_material = StandardMaterial3D.new()
		_glow_material.albedo_color = GLOW
		_glow_material.emission_enabled = true
		_glow_material.emission = GLOW
		_glow_material.emission_energy_multiplier = 2.2
	return _glow_material


## Engrenagem com dentes, aro e raios, centrada na origem e com o eixo em Z.
static func gear_mesh(radius: float, teeth: int, thickness: float) -> ArrayMesh:
	var key := Vector2(radius, teeth + thickness)
	if _gears.has(key):
		return _gears[key]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := teeth * 4
	var inner := radius * 0.62
	for i in steps:
		var a := TAU * i / steps
		var b := TAU * (i + 1) / steps
		# Dois passos no topo do dente e dois no vão.
		var outer := radius if i % 4 < 2 else radius * 0.84
		_ring_part(tool, a, b, inner, outer, thickness)
		if i % 4 == 1:
			_wall(tool, b, radius * 0.84, radius, thickness, false)
		elif i % 4 == 3:
			_wall(tool, b, radius * 0.84, radius, thickness, true)
	var spokes := 5
	for i in spokes:
		var middle := TAU * i / spokes
		_ring_part(tool, middle - 0.16, middle + 0.16, radius * 0.2, inner * 1.02, thickness * 0.6)
	for i in 12:
		_ring_part(tool, TAU * i / 12.0, TAU * (i + 1) / 12.0, 0.0, radius * 0.24, thickness * 1.4)
	tool.generate_normals()
	_gears[key] = tool.commit()
	return _gears[key]


static func _ring_part(tool: SurfaceTool, a: float, b: float, inner: float, outer: float, thickness: float) -> void:
	var z := thickness / 2.0
	var da := Vector3(cos(a), sin(a), 0)
	var db := Vector3(cos(b), sin(b), 0)
	var up := Vector3(0, 0, z)
	_quad(tool, da * inner + up, da * outer + up, db * outer + up, db * inner + up)
	_quad(tool, db * inner - up, db * outer - up, da * outer - up, da * inner - up)
	_quad(tool, da * outer + up, da * outer - up, db * outer - up, db * outer + up)
	if inner > 0.0:
		_quad(tool, db * inner + up, db * inner - up, da * inner - up, da * inner + up)


static func _wall(tool: SurfaceTool, angle: float, inner: float, outer: float, thickness: float, flip: bool) -> void:
	var up := Vector3(0, 0, thickness / 2.0)
	var out := Vector3(cos(angle), sin(angle), 0)
	if flip:
		_quad(tool, out * inner + up, out * inner - up, out * outer - up, out * outer + up)
	else:
		_quad(tool, out * outer + up, out * outer - up, out * inner - up, out * inner + up)


## Quadrado visto de frente no sentido anti-horário; o Godot desenha a frente no sentido horário.
static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	tool.set_smooth_group(-1)
	for vertex: Vector3 in [a, c, b, a, d, c]:
		tool.add_vertex(vertex)


func _add_light(parent: Node3D, at: Vector3, reach: float, energy: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = GLOW.lerp(Color.WHITE, 0.15)
	light.light_energy = energy
	light.light_specular = 0.3
	light.omni_range = reach
	light.position = at
	light.distance_fade_enabled = true
	light.distance_fade_begin = 30.0
	light.distance_fade_length = 10.0
	parent.add_child(light)


## Clarão macio em volta de uma luz. Custa quase nada e aparece em todos os perfis.
static func add_halo(parent: Node3D, at: Vector3, color: Color, size: float) -> MeshInstance3D:
	if _halo_mesh == null:
		_halo_mesh = QuadMesh.new()
	if not _halo_materials.has(color):
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		material.billboard_keep_scale = true
		material.disable_fog = true
		material.albedo_texture = halo_texture()
		material.albedo_color = color
		_halo_materials[color] = material
	var halo := MeshInstance3D.new()
	halo.mesh = _halo_mesh
	halo.material_override = _halo_materials[color]
	halo.scale = Vector3.ONE * size
	halo.position = at
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.visibility_range_end = DETAIL_RANGE
	parent.add_child(halo)
	return halo


## Dá um clarão a cada luz do cenário. Substitui, no perfil Leve, o brilho em tela cheia, que ali pesa demais.
static func add_halos(scenery: Node) -> void:
	for light: OmniLight3D in scenery.find_children("*", "OmniLight3D", true, false):
		if light.name != "HeroLight":
			add_halo(light, Vector3.ZERO, light.light_color, clampf(light.omni_range * 0.36, 1.2, 4.5))


## Borrão redondo: forte no meio e transparente na borda.
static func halo_texture() -> GradientTexture2D:
	if _halo_texture == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
		gradient.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.06), Color(1, 1, 1, 0)])
		_halo_texture = GradientTexture2D.new()
		_halo_texture.gradient = gradient
		_halo_texture.fill = GradientTexture2D.FILL_RADIAL
		_halo_texture.fill_from = Vector2(0.5, 0.5)
		_halo_texture.fill_to = Vector2(1.0, 0.5)
	return _halo_texture


static func _add_collision(parent: Node3D, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = OBJECT_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = height
	shape.shape = cylinder
	shape.position.y = height / 2.0
	body.add_child(shape)
	parent.add_child(body)


static func add_plume(parent: Node3D, at: Vector3, dark: bool) -> void:
	if _smoke_mesh == null:
		_create_smoke()
	var particles := GPUParticles3D.new()
	particles.amount = 9 if dark else 7
	particles.lifetime = 4.5 if dark else 2.2
	particles.preprocess = particles.lifetime
	particles.process_material = _smoke_process if dark else _steam_process
	particles.draw_pass_1 = _smoke_mesh
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(8, 9, 6))
	particles.visibility_range_end = DETAIL_RANGE
	particles.position = at
	parent.add_child(particles)


static func _create_smoke() -> void:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.95, 0.5)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = texture
	_smoke_mesh = QuadMesh.new()
	_smoke_mesh.size = Vector2.ONE
	_smoke_mesh.material = material
	_smoke_process = _create_plume(Color(0.16, 0.14, 0.15, 0.6), 1.0, 1.7, 1.1, 2.6)
	_steam_process = _create_plume(Color(0.8, 0.77, 0.74, 0.3), 0.7, 1.3, 0.5, 1.5)


static func _create_plume(color: Color, speed_min: float, speed_max: float, size_min: float, size_max: float) -> ParticleProcessMaterial:
	var plume := ParticleProcessMaterial.new()
	plume.direction = Vector3.UP
	plume.spread = 9.0
	plume.initial_velocity_min = speed_min
	plume.initial_velocity_max = speed_max
	plume.gravity = Vector3(0.28, 0.1, 0.0)
	plume.scale_min = size_min
	plume.scale_max = size_max
	var growth := Curve.new()
	growth.add_point(Vector2(0, 0.35))
	growth.add_point(Vector2(1, 1))
	var growth_texture := CurveTexture.new()
	growth_texture.curve = growth
	plume.scale_curve = growth_texture
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	fade.colors = PackedColorArray([Color(color, 0.0), color, Color(color, 0.0)])
	var fade_texture := GradientTexture1D.new()
	fade_texture.gradient = fade
	plume.color_ramp = fade_texture
	return plume


## Junta as peças de mesma cor em uma malha só, para desenhar com poucas chamadas.
class _Batch:
	var _tools: Dictionary[Color, SurfaceTool] = {}

	func cylinder(color: Color, at: Vector3, radius: float, height: float, rotation := Vector3.ZERO) -> void:
		var mesh := CylinderMesh.new()
		mesh.top_radius = radius
		mesh.bottom_radius = radius
		mesh.height = height
		mesh.radial_segments = 14
		mesh.rings = 1
		_append(color, mesh, Transform3D(Basis.from_euler(rotation), at))

	func dome(color: Color, at: Vector3, radius: float, height: float) -> void:
		var mesh := SphereMesh.new()
		mesh.radius = radius
		mesh.height = height
		mesh.is_hemisphere = true
		mesh.radial_segments = 14
		mesh.rings = 4
		_append(color, mesh, Transform3D(Basis.IDENTITY, at))

	func box(color: Color, at: Vector3, size: Vector3) -> void:
		var mesh := BoxMesh.new()
		mesh.size = size
		_append(color, mesh, Transform3D(Basis.IDENTITY, at))

	func _append(color: Color, mesh: Mesh, place: Transform3D) -> void:
		if not _tools.has(color):
			_tools[color] = SurfaceTool.new()
			_tools[color].begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[color].append_from(mesh, 0, place)

	func build(parent: Node3D) -> void:
		var mesh := ArrayMesh.new()
		for color in _tools:
			_tools[color].set_material(Steampunk.metal_material(color))
			_tools[color].commit(mesh)
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		parent.add_child(instance)
