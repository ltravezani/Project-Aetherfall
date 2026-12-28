class_name MonsterVisual
extends Node3D
## Base dos modelos de monstros. A IA só chama estas funções; cada espécie decide como mostrá-las.


## Velocidade atual no chão, em m/s.
func set_motion(_speed: float) -> void:
	pass


## Preparação do golpe, que acontece depois de "duration" segundos.
func wind_up(_duration: float) -> void:
	pass


## Preparação de quem levanta ajudantes.
func raise_up(duration: float) -> void:
	wind_up(duration)


func strike() -> void:
	pass


func set_stunned(_stunned: bool) -> void:
	pass


## As estátuas param no meio do passo enquanto o herói está parado.
func set_frozen(_frozen: bool) -> void:
	pass


func flash() -> void:
	pass


## Devolve quanto dura a animação de morte.
func die() -> float:
	return 0.5


## Peça arredondada com o shader etéreo, usada pelo slime e pela Luma.
static func blob(parent: Node3D, at: Vector3, size: Vector3, material: Material, mesh: Mesh = null) -> MeshInstance3D:
	if mesh == null:
		var sphere := SphereMesh.new()
		sphere.radius = 0.5
		sphere.height = 1.0
		sphere.radial_segments = 16
		sphere.rings = 8
		mesh = sphere
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.scale = size
	parent.add_child(node)
	return node


static func cone(height: float, radius: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 1
	return mesh


static func ethereal(base: Color, glow: Color, strength := 0.6) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/ethereal_toon.gdshader")
	material.set_shader_parameter("base_color", base)
	material.set_shader_parameter("glow_color", glow)
	material.set_shader_parameter("glow", strength)
	return material
