class_name BuiltVisual
extends MonsterVisual
## Base das criaturas montadas por código: clarão ao ser atingida e peças presas a articulações.

static var _flash_material: StandardMaterial3D

var _speed := 0.0
var _busy := false
var _body: Node3D
var _parts: Array[MeshInstance3D] = []


func _ready() -> void:
	if _flash_material == null:
		_flash_material = StandardMaterial3D.new()
		_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash_material.albedo_color = Color(1, 1, 1, 0.7)
	_body = Node3D.new()
	add_child(_body)
	_build()


## Cada criatura cria aqui as suas peças em _body.
func _build() -> void:
	pass


func set_motion(speed: float) -> void:
	_speed = speed


func set_stunned(stunned: bool) -> void:
	_busy = stunned


func flash() -> void:
	for part in _parts:
		part.material_overlay = _flash_material
	create_tween().tween_callback(func() -> void:
		for part in _parts:
			part.material_overlay = Outline.overlay()).set_delay(0.09)


## Articulação: um nó vazio que gira as peças presas a ele.
func _joint(parent: Node3D, at: Vector3, turn := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.position = at
	node.rotation = turn
	parent.add_child(node)
	return node


## Peça com malha compartilhada entre todas as criaturas da espécie.
func _part(parent: Node3D, mesh: Mesh, material: Material, place := Transform3D()) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.transform = place
	parent.add_child(node)
	_parts.append(node)
	return node
