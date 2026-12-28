extends GameMap
## Bosque de Sylvara: floresta escura e luminosa em volta da Árvore-Mãe, com rio, santuário e covil.

const SPAWN_POINT := Vector3(10.0, 0.0, 150.0)
const TREE := Vector2(-40, 6)
const WATER := preload("res://assets/shaders/water.gdshader")
const SAP := Color("#5affd8")

## Traçado do rio e dos lagos; o mesmo do gerador do terreno.
const RIVER: Array[Vector2] = [Vector2(48, -92), Vector2(66, -66), Vector2(78, -46), Vector2(78, -18), Vector2(68, 14), Vector2(48, 40), Vector2(26, 60)]
const POOLS: Array[Vector4] = [Vector4(24, 64, 13, -0.2), Vector4(-95, -128, 12, 1.8), Vector4(48, -92, 5, -0.2)]


func _init() -> void:
	map_id = "sylvara_canopy"
	music = "sylvara"
	spawn_point = SPAWN_POINT
	stash_spot = Vector2(SPAWN_POINT.x + 5.0, SPAWN_POINT.z + 2.5)


func _build_world() -> void:
	terrain.set_camera(player.camera_rig.camera)
	MapLook.apply(MapLook.SYLVARA, terrain)
	_add_water()
	_add_mother_tree()
	_add_machines()


## Nada nasce dentro do rio nem dos lagos.
func is_passage(point: Vector2) -> bool:
	for i in RIVER.size() - 1:
		if Geometry2D.get_closest_point_to_segment(point, RIVER[i], RIVER[i + 1]).distance_to(point) < 7.0:
			return true
	return POOLS.any(func(pool: Vector4) -> bool: return point.distance_to(Vector2(pool.x, pool.y)) < pool.z * 1.1 + 1.0)


func _add_water() -> void:
	var points := PackedVector3Array()
	var curve := Curve3D.new()
	for i in RIVER.size():
		var tangent := (RIVER[mini(i + 1, RIVER.size() - 1)] - RIVER[maxi(i - 1, 0)]) / 6.0
		curve.add_point(Vector3(RIVER[i].x, -0.2, RIVER[i].y), Vector3(-tangent.x, 0, -tangent.y), Vector3(tangent.x, 0, tangent.y))
	points = curve.get_baked_points()
	var tool := MeshKit.begin()
	tool.set_normal(Vector3.UP)
	const HALF := 4.7
	var step := 6
	var travelled := 0.0
	for i in range(0, points.size() - step, step):
		var ends: Array[Array] = []
		for index: int in [i, i + step]:
			var along := (points[mini(index + step, points.size() - 1)] - points[maxi(index - step, 0)]).normalized()
			var side := along.cross(Vector3.UP) * HALF
			ends.append([points[index] - side, points[index] + side])
		var next := travelled + points[i].distance_to(points[i + step])
		var corners := [[ends[0][0], Vector2(0, travelled)], [ends[0][1], Vector2(1, travelled)], [ends[1][1], Vector2(1, next)], [ends[1][0], Vector2(0, next)]]
		for corner: int in [0, 1, 2, 0, 2, 3]:
			tool.set_uv(corners[corner][1])
			tool.add_vertex(corners[corner][0])
		travelled = next
	_add_water_surface(tool, false)
	for pool in POOLS:
		var disc := MeshKit.begin()
		disc.set_normal(Vector3.UP)
		for i in 32:
			for corner: Vector2 in [Vector2(0, 0), Vector2(i, 1), Vector2(i + 1, 1)]:
				var angle := TAU * corner.x / 32.0
				disc.set_uv(Vector2(corner.y, 0))
				disc.add_vertex(Vector3(pool.x + cos(angle) * pool.z * corner.y * 1.08, pool.w + 0.02, pool.y + sin(angle) * pool.z * corner.y * 1.08))
		_add_water_surface(disc, true)


func _add_water_surface(tool: SurfaceTool, is_pool: bool) -> void:
	var material := ShaderMaterial.new()
	material.shader = WATER
	material.set_shader_parameter("pool", is_pool)
	material.set_shader_parameter("flow", 0.2 if is_pool else 0.7)
	var node := MeshKit.instance(self, tool, material)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Tronco enorme com raízes, veios de seiva acesa e lanternas dos Guardiões.
func _add_mother_tree() -> void:
	var tree := Node3D.new()
	tree.name = "MotherTree"
	tree.position = ground_point([TREE.x, 0.0, TREE.y])
	add_child(tree)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var bark := MeshKit.begin()
	var sap := MeshKit.begin()
	MeshKit.tube(bark, [Vector3(0, -0.6, 0), Vector3(0, 1.4, 0), Vector3(0.2, 4.0, -0.1), Vector3(0.1, 8.0, -0.4), Vector3(-0.3, 13.0, -0.8), Vector3(0, 18.0, -1.0)],
		[4.3, 3.4, 2.7, 2.35, 2.2, 2.6], 18, Color.WHITE)
	for i in 11:
		var angle := TAU * i / 11.0 + rng.randf_range(-0.15, 0.15)
		var reach := rng.randf_range(6.5, 10.5)
		var out := Vector3(cos(angle), 0, sin(angle))
		var bend := out.rotated(Vector3.UP, rng.randf_range(-0.35, 0.35))
		var thick := rng.randf_range(0.7, 1.05)
		var path := PackedVector3Array([out * 1.8 + Vector3.UP * 3.6, out * 3.4 + Vector3.UP * 1.7, out * 5.0 + Vector3.UP * 0.75, bend * reach * 0.8 + Vector3.UP * 0.35, bend * reach + Vector3.DOWN * 0.5])
		MeshKit.tube(bark, path, [thick * 0.8, thick, thick * 0.75, thick * 0.5, thick * 0.15], 9, Color(0.86, 0.82, 0.8))
		if i % 2 == 0:
			var vein := PackedVector3Array()
			for k in path.size():
				vein.append(path[k] + Vector3.UP * thick * [0.78, 0.98, 0.74, 0.48, 0.1][k] + out.cross(Vector3.UP) * 0.12 * sin(k * 2.0))
			MeshKit.tube(sap, vein, [0.1, 0.09, 0.08, 0.06, 0.02], 5)
	# Veios que sobem em espiral pelo tronco.
	for i in 4:
		var vein := PackedVector3Array()
		var radii := PackedFloat32Array()
		for k in 14:
			var height := 0.6 + k * 0.95
			var angle := TAU * i / 4.0 + k * 0.16 + sin(k * 1.3) * 0.1
			var radius := lerpf(3.75, 2.3, smoothstep(0.0, 8.0, height)) + 0.02
			vein.append(Vector3(cos(angle) * radius + 0.12, height, sin(angle) * radius - height * 0.05))
			radii.append(0.11 - k * 0.004)
		MeshKit.tube(sap, vein, radii, 5)
	var trunk_material := StandardMaterial3D.new()
	trunk_material.albedo_texture = preload("res://assets/environment/nature/Bark_NormalTree.png")
	trunk_material.albedo_color = Color(0.62, 0.58, 0.66)
	trunk_material.vertex_color_use_as_albedo = true
	trunk_material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	trunk_material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	trunk_material.uv1_scale = Vector3(4, 1, 1)
	MeshKit.instance(tree, bark, trunk_material)
	MeshKit.instance(tree, sap, MeshKit.matte(SAP, 1.7))
	for spot: Vector3 in [Vector3(0, 3.0, 5.5), Vector3(-5.5, 3.0, 0), Vector3(5.5, 3.0, 0)]:
		var light := OmniLight3D.new()
		light.light_color = SAP
		light.light_energy = 2.4
		light.light_specular = 0.2
		light.omni_range = 13.0
		light.position = spot
		light.distance_fade_enabled = true
		light.distance_fade_begin = 45.0
		light.distance_fade_length = 15.0
		tree.add_child(light)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = 5.0
	shape.shape.height = 8.0
	shape.position.y = 4.0
	body.add_child(shape)
	tree.add_child(body)


## O latão dos Guardiões: canos que levam a seiva às mudas, caldeiras e lampiões.
func _add_machines() -> void:
	var machines := Steampunk.new()
	machines.name = "Machines"
	add_child(machines)
	for post in $Dressing.find_children("LampPost*", "", true, false):
		machines.light_lamp(post)
	for spot: Vector3 in [Vector3(-28.5, 13.0, -0.6), Vector3(56.5, -14.6, 0.0), Vector3(-6.0, 155.0, 0.9)]:
		machines.add_boiler(Transform3D(Basis(Vector3.UP, spot.z), ground_point([spot.x, 0.0, spot.y])))
	for run: PackedVector2Array in [PackedVector2Array([Vector2(-34, 9.5), Vector2(-29.5, 12.4)]), PackedVector2Array([Vector2(-27.6, 13.6), Vector2(-22, 18)])]:
		machines.add_pipe(ground_point([run[0].x, 0.0, run[0].y]) + Vector3.UP * 0.55, ground_point([run[1].x, 0.0, run[1].y]) + Vector3.UP * 0.55)
	for spot: Vector2 in [Vector2(-48, 27), Vector2(62, -14), Vector2(18, 131)]:
		machines.add_vent(ground_point([spot.x, 0.0, spot.y]))
	for i in 3:
		var gear := machines.add_gear(0.9 + i * 0.25, 12 + i * 2, 0.18, [Steampunk.BRASS, Steampunk.COPPER, Steampunk.BRASS][i], 0.3 * (1 if i % 2 == 0 else -1))
		var angle := 0.9 + i * 0.42
		gear.position = ground_point([TREE.x, 0.0, TREE.y]) + Vector3(cos(angle) * 3.55, 2.5 + i * 0.8, sin(angle) * 3.55)
		gear.rotation.y = PI / 2.0 - angle


## As runas do Santuário mudam de vermelho para azul quando o herói quebra o feitiço do Culto.
func _on_poi_visited(poi_id: String) -> void:
	if poi_id == "poi_mirror_shrine":
		for stone in $Dressing/Santuario.get_children():
			if stone is NatureProp and stone.kind == "rune_stone":
				stone.awaken(SAP)


func _is_spawn_point(point: Vector3) -> bool:
	return point.y > -0.1


func _add_spawner(zone: Dictionary) -> MonsterSpawner:
	var spawner := super(zone)
	spawner.accepts = _is_spawn_point
	return spawner
