class_name ClockFace
extends Node3D
## Mostrador com aro, doze marcas acesas e dois ponteiros que andam, virado para +Z. Está no peito dos servos do
## Relógio sem Dono, nas costas das máquinas e nas torres das Ruínas do Amanhã.

## Velocidade dos ponteiros; negativa, eles andam para trás.
var pace := 1.0

var _hands: Array[Node3D] = []


static func create(radius: float, rim: Material, light: Material) -> ClockFace:
	var face := ClockFace.new()
	var shelf := MeshKit.shelf("clock_face")
	var id := roundi(radius * 1000.0)
	if not shelf.has(id):
		shelf[id] = _make(radius)
	var meshes: Array = shelf[id]
	face._add(meshes[0], rim, face)
	face._add(meshes[1], light, face)
	for i in 2:
		var hand := face._add(meshes[2 + i], rim, face)
		hand.position.z = radius * (0.05 + 0.04 * i)
		hand.rotation.z = randf() * TAU
		face._hands.append(hand)
	return face


func _process(delta: float) -> void:
	_hands[0].rotate_z(-2.2 * pace * delta)
	_hands[1].rotate_z(-0.5 * pace * delta)


func _add(mesh: Mesh, material: Material, parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	parent.add_child(node)
	return node


static func _make(radius: float) -> Array[ArrayMesh]:
	var rim := MeshKit.begin()
	MeshKit.hoop(rim, Vector3.ZERO, radius, radius * 0.09)
	MeshKit.hoop(rim, Vector3.ZERO, radius * 0.72, radius * 0.03)
	var marks := MeshKit.begin()
	for i in 12:
		var angle := TAU * i / 12.0
		var size := Vector3(radius * 0.07, radius * (0.2 if i % 3 == 0 else 0.12), radius * 0.05)
		MeshKit.box(marks, Transform3D(Basis(Vector3.BACK, -angle), Vector3(sin(angle), cos(angle), 0) * radius * 0.86), size)
	var made: Array[ArrayMesh] = [rim.commit(), marks.commit()]
	for long: float in [radius * 0.66, radius * 0.46]:
		var hand := MeshKit.begin()
		MeshKit.plate(hand, [Vector2(-radius * 0.05, 0.0), Vector2(0.0, -radius * 0.14), Vector2(radius * 0.05, 0.0), Vector2(0.0, long)], radius * 0.05)
		made.append(hand.commit())
	return made
