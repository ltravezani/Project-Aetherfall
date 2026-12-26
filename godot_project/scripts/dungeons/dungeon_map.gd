class_name DungeonMap
extends GameMap
## Base das masmorras: salas em grade de DungeonBuilder, tochas, colunas, luzes e peças do pacote de masmorra.

const PIECES := "res://assets/environment/dungeon/%s.fbx"
## Objetos do KayKit, com as cores do jogo.
const SALVAGE := "res://assets/environment/salvage/%s.glb"

static var _salvage_material: StandardMaterial3D

var builder := DungeonBuilder.new()
## Cor das tochas. As luzes de outra cor puxam para ela o quanto "own_light" deixar.
var flame_color := Color("#ff8a35")
var own_light := 1.0

var _rng := RandomNumberGenerator.new()
var _flames: Array[MeshInstance3D] = []
var _flame_material: ShaderMaterial


func is_town() -> bool:
	return false


func has_floor(point: Vector2) -> bool:
	return builder.is_floor(Vector3(point.x, 0.0, point.y), 0.6)


func _add_torch(at: Vector3, yaw: float) -> void:
	_piece("torch", at, yaw).scale = Vector3.ONE * 1.3
	var tip := at + Vector3.UP * 1.05 + Vector3(sin(yaw), 0, cos(yaw)) * 0.1
	_flames.append(MonsterVisual.blob(self, tip, Vector3(0.34, 0.6, 0.34), _flame_material, MonsterVisual.cone(1.0, 0.5)))
	_add_light(tip + Vector3(sin(yaw), 0.1, cos(yaw)) * 0.7, 9.0, 1.7)


func _add_light(at: Vector3, reach: float, energy: float, color := flame_color) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = flame_color.lerp(color, own_light) if color != flame_color else color
	light.light_energy = energy
	light.omni_range = reach
	light.position = at
	light.distance_fade_enabled = true
	light.distance_fade_begin = 28.0
	light.distance_fade_length = 10.0
	add_child(light)
	return light


func _add_column(piece: String, at: Vector3) -> void:
	_piece(piece, at, 0.0)
	_add_box(at, Vector3(1.1, 4.0, 1.1))


func _add_flat(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 45.0
	add_child(node)
	return node


func _piece(piece: String, at: Vector3, yaw: float) -> Node3D:
	var node: Node3D = load(PIECES % piece).instantiate()
	node.position = at
	node.rotation.y = yaw
	add_child(node)
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = 50.0
	return node


## Objeto do pacote "salvage". "size" é a largura em relação ao modelo original.
func _salvage(piece: String, at: Vector3, yaw: float, size := 1.0) -> Node3D:
	var node := create_salvage(piece)
	node.position = at
	node.rotation.y = yaw
	node.scale = Vector3.ONE * size
	add_child(node)
	return node


static func create_salvage(piece: String) -> Node3D:
	if _salvage_material == null:
		_salvage_material = StandardMaterial3D.new()
		_salvage_material.albedo_texture = load("res://assets/environment/salvage/salvage_colors.png")
		_salvage_material.roughness = 0.75
		_salvage_material.metallic_specular = 0.35
	var node: Node3D = load(SALVAGE % piece).instantiate()
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _salvage_material
		mesh.visibility_range_end = 45.0
	return node


## Mesa posta, com velas acesas e uma cadeira de cada lado.
func _add_table(at: Vector3, yaw: float, on_top: PackedStringArray) -> void:
	_salvage("table_medium", at, yaw, 0.85)
	_add_box(at, Vector3(1.7, 0.9, 1.7))
	var turn := Basis(Vector3.UP, yaw)
	for side: float in [-1.0, 1.0]:
		_salvage("chair", at + turn * Vector3(side * 1.35, 0, 0.1), yaw - side * PI / 2.0 + _rng.randf_range(-0.3, 0.3), 0.85)
	for i in on_top.size():
		var spot := at + turn * Vector3(-0.38 + 0.76 * i, 0.85, 0.12 - 0.3 * (i % 2))
		_salvage(on_top[i], spot, yaw + i * 1.3, 0.62 if on_top[i] != "keyring" else 0.45)
		if on_top[i] == "candles":
			_add_light(spot + Vector3.UP * 1.1, 5.0, 0.7, Color("#ffb060"))


## Moedas empilhadas dos dois lados de um baú.
func _add_hoard(at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	_salvage("coin_stack", at + turn * Vector3(-1.5, 0, 0.1), yaw + 0.4, 0.6)
	_salvage("coin_stack", at + turn * Vector3(1.45, 0, -0.2), yaw - 1.1, 0.48)
	_salvage("coin_stack", at + turn * Vector3(1.75, 0, 0.55), yaw + 2.0, 0.34)


func _add_box(at: Vector3, size: Vector3) -> StaticBody3D:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = size.y / 2.0
	var body := StaticBody3D.new()
	body.collision_layer = 16
	body.collision_mask = 0
	body.position = at
	body.add_child(shape)
	add_child(body)
	return body
