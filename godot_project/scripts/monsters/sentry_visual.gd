extends HumanoidVisual
## Sentinela de Corda: armadura de latão sem ninguém dentro, com uma chave que gira nas costas e uma serra na ponta da haste.

const GLOW := Color("#7fe0ff")
## Deita uma argola no plano do chão.
const FLAT := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)

static var _meshes: Dictionary[String, ArrayMesh] = {}

var _key := Node3D.new()
var _saw: MeshInstance3D
var _saw_speed := 2.0


func _ready() -> void:
	super()
	if _meshes.is_empty():
		_make_meshes()
	var brass := Steampunk.metal_material(Steampunk.BRASS)
	var iron := Steampunk.metal_material(Steampunk.IRON)
	var light := MeshKit.matte(GLOW, 1.6)
	var staff := Node3D.new()
	_part(staff, _meshes["shaft"], iron)
	_saw = _part(staff, Steampunk.gear_mesh(0.27, 16, 0.035), Steampunk.metal_material(Color("#9aa6b8")))
	_saw.position.y = 1.12
	_part(staff, _meshes["fork"], brass)
	WeaponGrip.equip(character, staff)
	var head := Node3D.new()
	_part(head, _meshes["helmet"], brass)
	_part(head, _meshes["visor"], light)
	_part(head, _meshes["crest"], Steampunk.metal_material(Steampunk.COPPER))
	character.attach_to_bone(head, "Head")
	var chest := Node3D.new()
	_part(chest, _meshes["plate"], brass)
	_part(chest, _meshes["heart"], light)
	var gear := _part(chest, Steampunk.gear_mesh(0.11, 10, 0.03), Steampunk.metal_material(Steampunk.COPPER))
	gear.position = Vector3(0, 0.02, 0.2)
	_key.position = Vector3(0, 0.06, -0.2)
	_part(_key, _meshes["key"], brass)
	chest.add_child(_key)
	character.attach_to_bone(chest, "spine_03")


func _process(delta: float) -> void:
	_key.rotate_object_local(Vector3.BACK, delta * (0.9 + _speed * 0.7))
	_saw_speed = lerpf(_saw_speed, 26.0 if _busy else 2.0, 1.0 - exp(-5.0 * delta))
	_saw.rotate_object_local(Vector3.BACK, delta * _saw_speed)


func _part(parent: Node3D, mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	parent.add_child(node)
	return node


## A corda acaba: cai em um estalo de molas.
func die() -> float:
	set_process(false)
	Vfx.shockwave(self, global_position, 1.6, Color(1.0, 0.75, 0.35, 0.9), 0.35)
	Sfx.play("break", self, -8.0, 0.2)
	return super()


static func _make_meshes() -> void:
	var shaft := MeshKit.begin()
	MeshKit.tube(shaft, [Vector3(0, -0.9, 0), Vector3(0, 0.92, 0)], [0.026, 0.026], 7)
	MeshKit.lathe(shaft, [Vector2(0.0, -0.98), Vector2(0.05, -0.92), Vector2(0.03, -0.84)], 8)
	_meshes["shaft"] = shaft.commit()
	var fork := MeshKit.begin()
	MeshKit.lathe(fork, [Vector2(0.03, 0.8), Vector2(0.06, 0.84), Vector2(0.03, 0.9)], 8)
	for side: float in [-1.0, 1.0]:
		MeshKit.tube(fork, [Vector3(0, 0.86, side * 0.02), Vector3(0, 0.98, side * 0.05), Vector3(0, 1.12, side * 0.045)], [0.022, 0.02, 0.03], 6)
	_meshes["fork"] = fork.commit()
	var helmet := MeshKit.begin()
	MeshKit.lathe(helmet, [Vector2(0.115, -0.03), Vector2(0.15, 0.0), Vector2(0.155, 0.13), Vector2(0.14, 0.21), Vector2(0.09, 0.275), Vector2(0.0, 0.3)], 14, Color.WHITE, Vector3(0, 0, 0.02))
	MeshKit.hoop(helmet, Vector3(0, 0.015, 0.02), 0.155, 0.014, 0.0, TAU, FLAT)
	MeshKit.hoop(helmet, Vector3(0, 0.185, 0.02), 0.15, 0.012, 0.0, TAU, FLAT)
	_meshes["helmet"] = helmet.commit()
	var visor := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		MeshKit.box(visor, Transform3D(Basis(Vector3.UP, side * 0.42), Vector3(side * 0.062, 0.105, 0.165)), Vector3(0.075, 0.03, 0.02))
	_meshes["visor"] = visor.commit()
	var crest := MeshKit.begin()
	for i in 5:
		MeshKit.box(crest, Transform3D(Basis(Vector3.RIGHT, -0.75 + i * 0.42), Vector3(0, 0.255 - absf(i - 1.6) * 0.022, 0.12 - i * 0.055)), Vector3(0.022, 0.12, 0.05))
	_meshes["crest"] = crest.commit()
	var plate := MeshKit.begin()
	MeshKit.lathe(plate, [Vector2(0.15, -0.2), Vector2(0.205, -0.12), Vector2(0.215, 0.04), Vector2(0.17, 0.15), Vector2(0.1, 0.19)], 14, Color.WHITE, Vector3(0, 0, 0.0))
	for side: float in [-1.0, 1.0]:
		MeshKit.lathe(plate, [Vector2(0.0, 0.13), Vector2(0.08, 0.1), Vector2(0.115, 0.03), Vector2(0.11, -0.03)], 10, Color.WHITE, Vector3(side * 0.225, 0.1, -0.01))
	_meshes["plate"] = plate.commit()
	var heart := MeshKit.begin()
	MeshKit.lathe(heart, [Vector2(0.0, 0.035), Vector2(0.03, 0.02), Vector2(0.03, -0.02), Vector2(0.0, -0.035)], 8, Color.WHITE, Vector3(0, 0.02, 0.225))
	_meshes["heart"] = heart.commit()
	# Chave de dar corda: haste e duas argolas, como a de um brinquedo.
	var key := MeshKit.begin()
	MeshKit.tube(key, [Vector3(0, 0, 0.05), Vector3(0, 0, -0.17)], [0.022, 0.022], 7)
	for side: float in [-1.0, 1.0]:
		MeshKit.hoop(key, Vector3(side * 0.095, 0, -0.19), 0.075, 0.02, 0.0, TAU, FLAT)
	_meshes["key"] = key.commit()
