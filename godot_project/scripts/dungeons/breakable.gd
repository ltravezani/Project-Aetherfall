class_name Breakable
extends StaticBody3D
## Barril, caixa ou vaso: quebra com um golpe e às vezes solta ouro ou uma poção.

const DIR := "res://assets/environment/dungeon/%s.fbx"
const RADIUS := 0.6
const GOLD_CHANCE := 0.4
const POTION_CHANCE := 0.1
## Caixas com frascos à vista: quase sempre rendem uma poção.
const SUPPLIES := "crates_stacked"
const SUPPLIES_CHANCE := 0.75
## Modelo -> [escala, tamanho da colisão, cor dos pedaços].
const KINDS := {
	"barrel": [0.9, Vector3(0.95, 1.2, 0.95), Color("#7a4f38")],
	"barrel2": [0.9, Vector3(0.95, 1.2, 0.95), Color("#7a4f38")],
	"crate": [0.75, Vector3(1.0, 1.0, 1.0), Color("#6f4634")],
	"vase": [2.6, Vector3(0.8, 0.95, 0.8), Color("#8a7350")],
	SUPPLIES: [0.6, Vector3(1.25, 1.25, 1.3), Color("#5a3624")],
}

static var _shards: Dictionary[String, StandardMaterial3D] = {}

var kind := "barrel"

var _broken := false


static func create(model: String, at: Vector3, yaw: float) -> Breakable:
	var prop := Breakable.new()
	prop.kind = model
	prop.position = at
	prop.rotation.y = yaw
	return prop


func _ready() -> void:
	add_to_group("breakables")
	collision_layer = 16
	collision_mask = 0
	var info: Array = KINDS[kind]
	var model: Node3D = DungeonMap.create_salvage(kind) if kind == SUPPLIES else load(DIR % kind).instantiate()
	model.scale = Vector3.ONE * float(info[0])
	# O vaso veio do pacote deslocado da origem.
	if kind == "vase":
		model.position.z = 1.085 * float(info[0])
	add_child(model)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = 45.0
	var box := BoxShape3D.new()
	box.size = info[1]
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = box.size.y / 2.0
	add_child(shape)


func shatter() -> void:
	if _broken:
		return
	_broken = true
	remove_from_group("breakables")
	collision_layer = 0
	Sfx.play("break", self, -8.0)
	var world: Node3D = get_parent()
	for i in 6:
		_throw_shard(world)
	var drops: Array[Dictionary] = []
	if randf() < GOLD_CHANCE:
		var amount := randi_range(8, 24)
		drops.append(LootTable.gold_drop(amount))
	if randf() < (SUPPLIES_CHANCE if kind == SUPPLIES else POTION_CHANCE):
		drops.append({"kind": "potion", "name": "Poção de vida", "color": LootTable.POTION_COLOR})
	if not drops.is_empty():
		LootDrop.scatter(world, Vfx.terrain, global_position, drops)
	queue_free()


func _throw_shard(world: Node) -> void:
	if not _shards.has(kind):
		_shards[kind] = StandardMaterial3D.new()
		_shards[kind].albedo_color = KINDS[kind][2]
	var box := BoxMesh.new()
	box.size = Vector3(randf_range(0.12, 0.3), 0.06, randf_range(0.25, 0.5))
	box.material = _shards[kind]
	var shard := MeshInstance3D.new()
	shard.mesh = box
	world.add_child(shard)
	var from := global_position + Vector3.UP * randf_range(0.3, 0.9)
	var side := Vector2.from_angle(randf() * TAU) * randf_range(0.6, 1.6)
	var to := global_position + Vector3(side.x, 0.05, side.y)
	shard.position = from
	var turn := Vector3(randf(), randf(), randf()) * 7.0
	var tween := shard.create_tween()
	tween.tween_method(func(t: float) -> void:
		shard.position = from.lerp(to, t) + Vector3.UP * sin(t * PI) * 0.7
		shard.rotation = turn * t, 0.0, 1.0, 0.45)
	tween.tween_property(shard, "scale", Vector3.ONE * 0.05, 0.3).set_delay(0.6)
	tween.tween_callback(shard.queue_free)
