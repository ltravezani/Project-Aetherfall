class_name ResistanceGear
extends RefCounted
## O que a gente de Vésper veste por cima do traje: óculos de solda, lenço âmbar e ombreira de sucata. O lenço é o
## sinal da resistência; só quem luta usa a ombreira.

const AMBER := Color("#d98a35")
const LENS := Color("#ffc46a")


static func dress(character: CharacterModel, pieces: Array) -> void:
	for piece: String in pieces:
		match piece:
			"goggles":
				var head := _hang(character, "Head")
				_part(head, "strap", MeshKit.matte(Color("#3a2c30")), _strap)
				_part(head, "rims", Steampunk.metal_material(Steampunk.BRASS), _rims)
				_part(head, "lenses", MeshKit.matte(LENS, 0.9), _lenses)
			"scarf":
				_part(_hang(character, "spine_03"), "scarf", MeshKit.matte(AMBER), _scarf)
			"plate":
				var chest := _hang(character, "spine_03")
				_part(chest, "plate", Steampunk.metal_material(Steampunk.IRON), _plate)
				_part(chest, "rivets", Steampunk.metal_material(Steampunk.COPPER), _rivets)


static func _hang(character: CharacterModel, bone: String) -> Node3D:
	var holder := Node3D.new()
	character.attach_to_bone(holder, bone)
	return holder


static func _part(parent: Node3D, id: String, material: Material, shape: Callable) -> void:
	var shelf := MeshKit.shelf("resistance")
	if not shelf.has(id):
		var tool := MeshKit.begin()
		shape.call(tool)
		shelf[id] = tool.commit()
	var node := MeshInstance3D.new()
	node.mesh = shelf[id]
	node.material_override = material
	parent.add_child(node)


static func _strap(tool: SurfaceTool) -> void:
	MeshKit.hoop(tool, Vector3(0, 0.165, 0.005), 0.128, 0.013, 0.0, TAU, Basis(Vector3.RIGHT, PI / 2.0 - 0.15), 5)


static func _rims(tool: SurfaceTool) -> void:
	for side: float in [-0.045, 0.045]:
		MeshKit.hoop(tool, Vector3(side, 0.178, 0.132), 0.037, 0.01, 0.0, TAU, Basis(Vector3.RIGHT, -0.3), 6)


static func _lenses(tool: SurfaceTool) -> void:
	for side: float in [-0.045, 0.045]:
		MeshKit.tube(tool, [Vector3(side, 0.176, 0.124), Vector3(side, 0.18, 0.14)], [0.034, 0.028], 9)


static func _scarf(tool: SurfaceTool) -> void:
	for row in 2:
		MeshKit.hoop(tool, Vector3(0, 0.205 - row * 0.034, 0.012), 0.098 + row * 0.014, 0.028, 0.0, TAU, Basis(Vector3.RIGHT, PI / 2.0 + 0.22), 6)
	for tail: Array in [[0.05, 0.24], [0.1, 0.17]]:
		MeshKit.box(tool, Transform3D(Basis.from_euler(Vector3(-0.1, 0.2, 0.12)), Vector3(tail[0], 0.17 - tail[1] / 2.0, 0.15)), Vector3(0.05, tail[1], 0.012), Color(0.86, 0.86, 0.86))


static func _plate(tool: SurfaceTool) -> void:
	for row in 3:
		MeshKit.box(tool, Transform3D(Basis.from_euler(Vector3(0, 0, -0.35 - row * 0.32)), Vector3(0.17 + row * 0.036, 0.145 - row * 0.04, 0.0)), Vector3(0.13, 0.022, 0.19 - row * 0.02))


static func _rivets(tool: SurfaceTool) -> void:
	for z: float in [-0.06, 0.06]:
		MeshKit.lathe(tool, [Vector2(0.014, 0.0), Vector2(0.01, 0.012), Vector2(0.0, 0.015)], 6, Color.WHITE, Vector3(0.165, 0.158, z))
