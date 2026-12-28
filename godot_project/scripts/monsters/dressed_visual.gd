class_name DressedVisual
extends HumanoidVisual
## Humanoides vestidos por código: cada peça é montada uma vez, guardada por nome e presa a um osso.

## Deita uma argola no plano do chão.
const FLAT := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)

## Quem estende escolhe a prateleira em _init().
var _meshes: Dictionary = {}
var _light: OmniLight3D


## Gesto dos golpes especiais do chefe.
func cast(duration: float) -> void:
	_busy = true
	character.animation_player.stop(true)
	character.play("Spell_Simple_Shoot", character.animation_player.get_animation("Spell_Simple_Shoot").length / duration)
	create_tween().tween_callback(func() -> void: _busy = false).set_delay(duration)


## Malha guardada por nome: cada peça é montada uma vez só.
func _mesh(id: String, shape: Callable) -> ArrayMesh:
	if not _meshes.has(id):
		var tool := MeshKit.begin()
		shape.call(tool)
		_meshes[id] = tool.commit()
	return _meshes[id]


func _part(parent: Node3D, id: String, material: Material, shape: Callable) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _mesh(id, shape)
	node.material_override = material
	parent.add_child(node)
	return node


func _on_bone(bone: String) -> Node3D:
	var holder := Node3D.new()
	character.attach_to_bone(holder, bone)
	return holder


func _metal(color: Color) -> Material:
	return Steampunk.metal_material(color)


## Luz própria dos chefes, que cresce a cada fase.
func _add_own_light(color: Color, energy: float, reach := 6.0) -> void:
	_light = OmniLight3D.new()
	_light.light_color = color
	_light.light_energy = energy
	_light.omni_range = reach
	_light.position.y = 1.2
	add_child(_light)


## Manto preso aos ombros, com dobras, que se abre para baixo.
func _cape(tool: SurfaceTool, top: float, bottom: float, length: float) -> void:
	const FOLDS := 8
	const ROWS := 5
	var at := func(column: int, row: int, back: float) -> Vector3:
		var t := row / float(ROWS)
		var x := (column / float(FOLDS) * 2.0 - 1.0) * lerpf(top, bottom, t)
		return Vector3(x, 0.14 - t * length, -0.2 - t * 0.16 - 0.03 * t * (1.0 if column % 2 == 0 else -1.0) + absf(x) * 0.12 - back)
	for row in ROWS:
		for column in FOLDS:
			MeshKit.quad(tool, at.call(column, row, 0.012), at.call(column, row + 1, 0.012), at.call(column + 1, row + 1, 0.012), at.call(column + 1, row, 0.012))
			MeshKit.quad(tool, at.call(column, row, 0.0), at.call(column + 1, row, 0.0), at.call(column + 1, row + 1, 0.0), at.call(column, row + 1, 0.0))
