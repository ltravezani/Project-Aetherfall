extends GameMap
## Bastião de Valen: terreno esculpido, cidade e guardas em ronda.

const GUARD_SCENE := preload("res://scenes/characters/patrol_guard.tscn")
const SPAWN_POINT := Vector3(0.0, 0.0, 10.0)
## Grades de vapor no calçamento, em x, z.
const VENTS: PackedVector2Array = [Vector2(7, 7), Vector2(-7.5, -6), Vector2(-9, 12), Vector2(13, -11), Vector2(-24, 17)]

## Rotas de ronda em coordenadas x, z. Não é constante porque, em constantes, o Godot guarda
## cada rota como lista comum, e ler como PackedVector2Array dá valores errados de vez em quando.
static var guard_routes: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(-6, 6), Vector2(-20, 3), Vector2(-27, 14), Vector2(-36, 20)]),
	PackedVector2Array([Vector2(6, 3), Vector2(16, -9), Vector2(34, -26), Vector2(58, -36)]),
	PackedVector2Array([Vector2(2, -10), Vector2(4, -50), Vector2(-4, -98), Vector2(3, -140)]),
]


## Canos que correm ao lado das ruas.
static var pipe_runs: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(16.5, 3), Vector2(16, -4)]),
	PackedVector2Array([Vector2(-15, -12), Vector2(-16, -3)]),
]


func _init() -> void:
	map_id = "valen_bastion"
	music = "valen"
	spawn_point = SPAWN_POINT
	stash_spot = Vector2(5.5, 14.5)


func _build_world() -> void:
	terrain.set_camera(player.camera_rig.camera)
	MapLook.apply(MapLook.VALEN, terrain)
	_add_machines()
	for route in guard_routes:
		var guard: PatrolGuard = GUARD_SCENE.instantiate()
		guard.setup(route, terrain)
		add_child(guard)


## Caldeiras, chaminés, engrenagens e canos sobre as construções da cidade.
func _add_machines() -> void:
	var machines := Steampunk.new()
	machines.name = "Machines"
	add_child(machines)
	var count := 0
	for group in $Dressing.get_children():
		for child in group.get_children():
			if child.name.begins_with("LampPost"):
				machines.light_lamp(child)
			elif child.name.begins_with("House") or child.name in [&"Inn", &"Forge", &"Library"]:
				machines.dress_building(child, count % 2 == 0)
				count += 1
	for spot: Vector2 in VENTS:
		machines.add_vent(ground_point([spot.x, 0.0, spot.y]))
	for run: PackedVector2Array in pipe_runs:
		for i in run.size() - 1:
			machines.add_pipe(ground_point([run[i].x, 0.0, run[i].y]) + Vector3.UP * 0.55, ground_point([run[i + 1].x, 0.0, run[i + 1].y]) + Vector3.UP * 0.55)
	# Mecanismo do obelisco: três engrenagens deitadas ao redor do pilar.
	for i in 3:
		var angle := TAU * i / 3.0 + 0.5
		var gear := machines.add_gear(1.15, 14, 0.22, Steampunk.BRASS, 0.4 if i % 2 == 0 else -0.4)
		gear.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(cos(angle) * 1.9, 0.85, sin(angle) * 1.9))
	var crown := machines.add_gear(2.1, 20, 0.25, Steampunk.COPPER, 0.25)
	crown.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 6.6, 0))
