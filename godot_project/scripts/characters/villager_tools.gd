class_name VillagerTools
extends RefCounted
## O que os moradores levam nas mãos: lampião no cajado, martelo, espada, arco e carrinho.

static var _meshes: Dictionary[String, ArrayMesh] = {}


static func equip(villager: Villager, tool: String) -> void:
	match tool:
		"lantern":
			var staff := Node3D.new()
			_part(staff, "staff", Steampunk.metal_material(Steampunk.IRON))
			_part(staff, "cage", Steampunk.metal_material(Steampunk.BRASS))
			_part(staff, "flame", MeshKit.matte(Color("#ffb04a"), 2.6))
			WeaponGrip.equip(villager.character, staff, WeaponGrip.Style.STAFF)
			Steampunk.add_halo(staff, Vector3(0, 0.92, 0.2), Color("#ff9a45"), 1.5)
		"hammer":
			var hammer := Node3D.new()
			_part(hammer, "handle", MeshKit.matte(Color("#5a3c28")))
			_part(hammer, "head", Steampunk.metal_material(Steampunk.IRON))
			WeaponGrip.equip(villager.character, hammer)
		"sword", "bow":
			guard_weapon(villager.character, "wpn_iron_greatsword" if tool == "sword" else "wpn_windsong_bow", WeaponGrip.Style.SWORD if tool == "sword" else WeaponGrip.Style.BOW)
		"cart":
			var cart := Node3D.new()
			_part(cart, "cart", MeshKit.matte(Color.WHITE))
			_part(cart, "wheel", Steampunk.metal_material(Steampunk.BRASS))
			cart.position.z = 0.95
			villager.add_child(cart)


static func guard_weapon(character: CharacterModel, item_id: String, style: WeaponGrip.Style) -> void:
	var weapon := WeaponVisual.new()
	WeaponGrip.equip(character, weapon, style)
	weapon.show_item(Inventory.make_item(GameDatabase.get_item_by_id(item_id), "normal"))


static func _part(parent: Node3D, mesh: String, material: Material) -> void:
	if _meshes.is_empty():
		_make_meshes()
	var node := MeshInstance3D.new()
	node.mesh = _meshes[mesh]
	node.material_override = material
	parent.add_child(node)


static func _make_meshes() -> void:
	var staff := MeshKit.begin()
	MeshKit.tube(staff, [Vector3(0, -0.95, 0), Vector3(0, 1.1, 0), Vector3(0, 1.22, 0.08), Vector3(0, 1.2, 0.2)], [0.022, 0.022, 0.02, 0.014], 6)
	_meshes["staff"] = staff.commit()
	var cage := MeshKit.begin()
	MeshKit.lathe(cage, [Vector2(0.0, 1.18), Vector2(0.05, 1.15), Vector2(0.11, 1.06), Vector2(0.09, 1.05)], 8, Color.WHITE, Vector3(0, 0, 0.2))
	MeshKit.lathe(cage, [Vector2(0.0, 0.78), Vector2(0.09, 0.79), Vector2(0.09, 0.83), Vector2(0.0, 0.83)], 8, Color.WHITE, Vector3(0, 0, 0.2))
	for i in 4:
		var side := Vector3(0.08, 0, 0).rotated(Vector3.UP, TAU * i / 4.0) + Vector3(0, 0, 0.2)
		MeshKit.tube(cage, [side + Vector3.UP * 0.8, side + Vector3.UP * 1.08], [0.009, 0.009], 4)
	_meshes["cage"] = cage.commit()
	var flame := MeshKit.begin()
	MeshKit.lathe(flame, [Vector2(0.0, 0.83), Vector2(0.05, 0.88), Vector2(0.03, 0.97), Vector2(0.0, 1.03)], 7, Color.WHITE, Vector3(0, 0, 0.2))
	_meshes["flame"] = flame.commit()
	var handle := MeshKit.begin()
	MeshKit.tube(handle, [Vector3(0, -0.14, 0), Vector3(0, 0.42, 0)], [0.02, 0.018], 7)
	_meshes["handle"] = handle.commit()
	var head := MeshKit.begin()
	MeshKit.box(head, Transform3D(Basis.IDENTITY, Vector3(0, 0.42, 0)), Vector3(0.24, 0.1, 0.1))
	_meshes["head"] = head.commit()
	var cart := MeshKit.begin()
	var wood := Color("#6b4a30")
	MeshKit.box(cart, Transform3D(Basis.IDENTITY, Vector3(0, 0.52, 0.25)), Vector3(0.72, 0.06, 1.0), wood.darkened(0.2))
	for side: float in [-1.0, 1.0]:
		MeshKit.box(cart, Transform3D(Basis(Vector3.BACK, -side * 0.2), Vector3(side * 0.39, 0.67, 0.25)), Vector3(0.05, 0.3, 1.0), wood)
		MeshKit.tube(cart, [Vector3(side * 0.28, 0.5, -0.2), Vector3(side * 0.27, 0.98, -0.62)], [0.028, 0.024], 6, wood.darkened(0.3))
		MeshKit.tube(cart, [Vector3(side * 0.28, 0.5, -0.15), Vector3(side * 0.3, 0.02, -0.18)], [0.03, 0.026], 6, wood.darkened(0.3))
	for end: float in [-0.25, 0.75]:
		MeshKit.box(cart, Transform3D(Basis.IDENTITY, Vector3(0, 0.67, end)), Vector3(0.76, 0.3, 0.05), wood.lightened(0.05))
	for i in 9:
		var spot := Vector3(-0.22 + (i % 3) * 0.22, 0.7 + (i % 2) * 0.05, -0.02 + (i / 3) * 0.26)
		MeshKit.lathe(cart, [Vector2(0.0, -0.1), Vector2(0.1, -0.04), Vector2(0.11, 0.04), Vector2(0.0, 0.11)], 6, Color("#3a3438") if i % 4 != 0 else Color("#6b5a48"), spot)
	_meshes["cart"] = cart.commit()
	var wheel := SurfaceTool.new()
	wheel.append_from(Steampunk.gear_mesh(0.3, 14, 0.07), 0, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, 0.31, 0.6)))
	_meshes["wheel"] = wheel.commit()
