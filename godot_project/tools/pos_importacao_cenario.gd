@tool
extends EditorScenePostImport
## Roda quando o Godot importa um modelo de assets/environment/: troca os materiais do glTF
## pelos compartilhados e cria uma colisão simples nos objetos que barram o caminho.

const MATERIALS := "res://assets/environment/materials"
## Camada 5, "objetos": barra o jogador, mas não empurra a câmera.
const PROP_LAYER := 16
const TRUNKS := {"commontree": 0.35, "pine": 0.35, "deadtree": 0.5}
## Modelos sem colisão: peças de casa (a casa tem a sua), plantas e miudezas.
const NO_COLLISION: PackedStringArray = [
	"wall", "corner", "door", "window", "roof", "floor", "prop_chimney", "prop_vine", "prop_brick",
	"prop_support", "bush", "fern", "flower", "mushroom", "plant", "banner", "book_", "bookgroup",
	"bottle", "candle_", "coin", "lantern", "peg", "pickaxe", "potion", "scroll", "sword", "torch",
	"shield", "farmcrate", "bucket", "vase", "stool",
	"top", "shortwall", "platform", "cable", "light", "vent", "accesspoint", "rail",
]


func _post_import(scene: Node) -> Object:
	var model := get_source_file().get_file().get_basename()
	var bounds := AABB()
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		# As bandeiras trazem ossos que não são usados; o vento vem do shader.
		node.skin = null
		node.skeleton = NodePath()
		for i in node.mesh.get_surface_count():
			var material_name: String = node.mesh.surface_get_material(i).resource_name
			var path := "%s/%s.tres" % [MATERIALS, material_name.trim_prefix("MI_").to_snake_case()]
			if ResourceLoader.exists(path):
				node.mesh.surface_set_material(i, load(path))
			else:
				push_error("%s: falta o material compartilhado %s" % [model, path])
		var box := _to_scene(node, scene) * node.mesh.get_aabb()
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	_add_collision(scene, model, bounds)
	_limit_visibility(scene, bounds.size.length())
	return scene


## Objetos pequenos somem de longe e os miúdos não projetam sombra, para poupar a placa de vídeo.
func _limit_visibility(scene: Node, size: float) -> void:
	for node: GeometryInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if size < 0.9:
			node.visibility_range_end = 35.0
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif size < 4.5:
			node.visibility_range_end = 75.0


func _add_collision(scene: Node, model: String, bounds: AABB) -> void:
	for prefix in NO_COLLISION:
		if model.begins_with(prefix):
			return
	var collision := CollisionShape3D.new()
	var trunk: Variant = TRUNKS.get(model.get_slice("_", 0))
	if trunk != null:
		collision.shape = CylinderShape3D.new()
		collision.shape.radius = trunk
		collision.shape.height = 3.0
		collision.position.y = 1.5
	else:
		collision.shape = BoxShape3D.new()
		collision.shape.size = bounds.size * (0.75 if model.begins_with("rock") else 1.0)
		collision.position = bounds.get_center()
	var body := StaticBody3D.new()
	body.name = "Collision"
	body.collision_layer = PROP_LAYER
	body.collision_mask = 0
	scene.add_child(body)
	body.owner = scene
	body.add_child(collision)
	collision.owner = scene


func _to_scene(node: Node3D, scene: Node) -> Transform3D:
	var transform := node.transform
	var parent := node.get_parent()
	while parent != scene and parent is Node3D:
		transform = (parent as Node3D).transform * transform
		parent = parent.get_parent()
	return transform
