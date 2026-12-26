class_name CryptObject
extends StaticBody3D
## Algo que se aciona com E uma vez: baú ou altar. Quem cria decide o que acontece.

signal used

var id := ""
var verb := "abrir o baú"


static func create(object_id: String, text: String, at: Vector3, size: Vector3) -> CryptObject:
	var object := CryptObject.new()
	object.id = object_id
	object.name = object_id
	object.verb = text
	object.position = at
	object.collision_layer = 16
	object.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = size.y / 2.0
	object.add_child(shape)
	var area := Area3D.new()
	area.name = "InteractionArea"
	area.add_to_group("interactable")
	area.collision_layer = 4
	area.collision_mask = 0
	area.monitoring = false
	area.position.y = 0.9
	var reach := SphereShape3D.new()
	reach.radius = maxf(size.x, size.z) / 2.0 + 0.4
	var area_shape := CollisionShape3D.new()
	area_shape.shape = reach
	area.add_child(area_shape)
	object.add_child(area)
	return object


func prompt_text() -> String:
	return verb


func interact(_player: Node3D) -> void:
	used.emit()


## Deixa de responder ao E.
func set_usable(value: bool) -> void:
	($InteractionArea as Area3D).collision_layer = 4 if value else 0
