extends HumanoidVisual
## Lanceiro Gélido: soldado da antiga guarnição, coberto de gelo e armado com uma lança de cristal.

const ICE := Color("#8fe0ff")

static var _meshes: Dictionary[String, ArrayMesh] = {}


func _ready() -> void:
	super()
	if _meshes.is_empty():
		_make_meshes()
	var spear := Node3D.new()
	for part: Array in [["shaft", Steampunk.metal_material(Steampunk.IRON)], ["tip", MeshKit.matte(ICE, 0.7)]]:
		var mesh := MeshInstance3D.new()
		mesh.mesh = _meshes[part[0]]
		mesh.material_override = part[1]
		spear.add_child(mesh)
	WeaponGrip.equip(character, spear)
	_wear("spine_03", "shards", MeshKit.matte(ICE, 0.3))
	_wear("Head", "crown", MeshKit.matte(ICE, 0.5))


func _wear(bone: String, mesh: String, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = _meshes[mesh]
	node.material_override = material
	character.attach_to_bone(node, bone)


## Quebra em pedaços de gelo.
func die() -> float:
	Vfx.shockwave(self, global_position, 1.8, ICE, 0.4)
	Sfx.play("crystal", self, -8.0, 0.2)
	return super()


static func _make_meshes() -> void:
	var shaft := MeshKit.begin()
	MeshKit.tube(shaft, [Vector3(0, -1.0, 0), Vector3(0, 1.1, 0)], [0.025, 0.025], 7)
	MeshKit.lathe(shaft, [Vector2(0.03, 1.0), Vector2(0.08, 1.08), Vector2(0.03, 1.16)], 8)
	_meshes["shaft"] = shaft.commit()
	var tip := MeshKit.begin()
	MeshKit.crystal(tip, Vector3(0, 1.1, 0), Vector3.UP, 0.75, 0.085, Color.WHITE)
	for side: float in [-1.0, 1.0]:
		MeshKit.crystal(tip, Vector3(0, 1.12, 0), Vector3(side, 0.7, 0).normalized(), 0.3, 0.045, Color.WHITE)
	_meshes["tip"] = tip.commit()
	var shards := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		for k in 4:
			MeshKit.crystal(shards, Vector3(side * (0.13 + k * 0.03), 0.12, -0.03 + k * 0.03), Vector3(side * (0.35 + k * 0.3), 1.0, 0.1 - k * 0.12).normalized(), 0.42 - k * 0.06, 0.055, Color.WHITE)
	_meshes["shards"] = shards.commit()
	var crown := MeshKit.begin()
	for k in 7:
		var angle := TAU * k / 7.0
		MeshKit.crystal(crown, Vector3(cos(angle) * 0.1, 0.14, sin(angle) * 0.1), Vector3(cos(angle) * 0.4, 1.0, sin(angle) * 0.4).normalized(), 0.2 + 0.08 * (k % 2), 0.03, Color.WHITE)
	_meshes["crown"] = crown.commit()
