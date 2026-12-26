class_name LootDrop
extends Node3D
## Item caído no chão: salta do monstro, flutua e, se for especial, ergue um feixe da cor da raridade.

signal collected(drop: LootDrop)

const SCENE_PATH := "res://scenes/items/loot_drop.tscn"
const POP_TIME := 0.55
const POP_HEIGHT := 1.7
## Maior que a distância em que os itens caem: o que cai aos pés do herói é recolhido sem outro passo.
const TOUCH_RADIUS := 1.7
const LIFETIME := 120.0
## Raridade -> [altura do feixe, intensidade]. As que não aparecem aqui caem sem feixe.
const BEAMS := {"magic": [3.0, 0.45], "rare": [6.0, 0.8], "excellent": [8.0, 0.95], "ancient": [11.0, 1.0]}
const UNIQUE_BEAM := [15.0, 1.0]
const MODELS := {
	"gold": ["props/coin_pile_2", 2.2, 0.0], "potion": ["props/potion_1", 2.6, 0.0],
}

static var _gold: StandardMaterial3D

var data := {}

var _age := 0.0
var _from := Vector3.ZERO
var _landing := Vector3.ZERO
var _taken := false
var _player: Player

@onready var _model: Node3D = $Model
@onready var _beam: MeshInstance3D = $Beam
@onready var _glow: MeshInstance3D = $Glow
@onready var _label: Label3D = $Label


## Solta os drops em volta do ponto, apoiados no terreno.
static func scatter(world: Node3D, terrain: Terrain3D, point: Vector3, drops: Array[Dictionary]) -> Array[LootDrop]:
	var created: Array[LootDrop] = []
	var start := randf() * TAU
	for i in drops.size():
		var offset := Vector2.from_angle(start + TAU * i / drops.size()) * randf_range(0.8, 1.4)
		var landing := point + Vector3(offset.x, 0.0, offset.y)
		landing.y = terrain.data.get_height(landing) if terrain != null else 0.0
		var drop: LootDrop = (load(SCENE_PATH) as PackedScene).instantiate()
		drop.data = drops[i]
		drop._from = point + Vector3.UP * 0.6
		drop._landing = landing
		drop.position = drop._from
		world.add_child(drop)
		created.append(drop)
	return created


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player")
	var kind: String = data.get("slot", data["kind"])
	var shape: Array = MODELS.get(kind, [])
	if kind == "weapon":
		var weapon := WeaponVisual.new()
		_model.add_child(weapon)
		weapon.position.y = 0.35
		weapon.show_item({"item_id": data["item_id"], "level": 0})
	elif shape.is_empty():
		_model.add_child(_shape(data.get("item_id", data.get("material_id", ""))))
	else:
		var item: Node3D = load("res://assets/environment/%s.gltf" % shape[0]).instantiate()
		for body in item.find_children("*", "StaticBody3D", true, false):
			body.free()
		item.scale = Vector3.ONE * shape[1]
		item.position.y = shape[2]
		_model.add_child(item)
		if kind == "gold":
			for mesh: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
				mesh.material_override = _gold_material()
	_label.text = data["name"]
	_label.modulate = data["color"]
	var beam: Array = UNIQUE_BEAM if data.get("is_unique", false) else BEAMS.get(data.get("rarity", ""), [])
	_beam.visible = false
	_glow.visible = false
	if not beam.is_empty():
		_beam.scale = Vector3(1.0, beam[0] / 7.0, 1.0)
		_beam.position.y = beam[0] / 2.0
		_beam.set_instance_shader_parameter("beam_color", Color(data["color"], beam[1]))
		_glow.set_instance_shader_parameter("ring_color", Color(data["color"], 0.8 * beam[1]))
		_glow.set_instance_shader_parameter("fill", 0.5)
	GraphicsQuality.options_changed.connect(_apply_filter)
	_apply_filter()


## Nas opções, o jogador escolhe a raridade mínima do que aparece no chão. Ouro, frascos, materiais e únicos sempre aparecem.
func _apply_filter() -> void:
	visible = passes("loot_filter")


## Diz se este item passa por um dos filtros de raridade das opções: "loot_filter" (o chão) ou "luma_filter" (o que a Luma busca).
func passes(filter: String) -> bool:
	if data["kind"] != "equipment" or data.get("is_unique", false):
		return true
	return LootTable.rarity_rank(data["rarity"]) >= int(GraphicsQuality.options[filter])


func _process(delta: float) -> void:
	var was_flying := _age < POP_TIME
	_age += delta
	if _age < POP_TIME:
		var t := _age / POP_TIME
		position = _from.lerp(_landing, t) + Vector3.UP * sin(t * PI) * POP_HEIGHT
	elif was_flying:
		_land()
	_model.rotation.y += delta * 1.6
	_model.position.y = 0.12 + sin(_age * 2.4) * 0.06
	if can_be_collected() and _player != null and _player.can_be_hit() and global_position.distance_to(_player.global_position) < TOUCH_RADIUS:
		collect()
	elif _age > LIFETIME:
		queue_free()


func has_beam() -> bool:
	return BEAMS.has(data.get("rarity", ""))


func can_be_collected() -> bool:
	# Sem espaço para mais poções, ela fica no chão.
	return not _taken and _age > POP_TIME + 0.25 and visible and not (data["kind"] == "potion" and Inventory.potions >= Inventory.MAX_POTIONS)


## Manda o item para o inventário. Só funciona uma vez.
func collect() -> void:
	if not can_be_collected():
		return
	_taken = true
	Inventory.add_drop(data)
	Sfx.play("pickup", self, -10.0)
	collected.emit(self)
	_beam.hide()
	_glow.hide()
	_label.hide()
	var tween := create_tween()
	tween.tween_property(_model, "scale", Vector3.ONE * 0.05, 0.16)
	tween.tween_callback(queue_free)


## Joias e materiais têm modelo; peças de roupa aparecem como a foto do ícone.
func _shape(id: String) -> Node3D:
	var model := ItemShape.build(id)
	if model != null:
		model.scale = Vector3.ONE * 0.75
		model.position.y = 0.5
		return model
	var picture := Sprite3D.new()
	picture.texture = ItemIcon.texture(ItemIcon.PICTURES % id)
	picture.pixel_size = 0.0066
	picture.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	picture.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	picture.position.y = 0.55
	return picture


static func _gold_material() -> StandardMaterial3D:
	if _gold == null:
		_gold = StandardMaterial3D.new()
		_gold.albedo_color = Color("#ffc93d")
		_gold.emission_enabled = true
		_gold.emission = Color("#7a4d00")
		_gold.roughness = 0.45
	return _gold


func _land() -> void:
	position = _landing
	if has_beam():
		_beam.show()
		_glow.mesh = Vfx.draped_plane(_landing, 1.6, 0.07)
		_glow.position.y = 0.0
		_glow.show()
		if data["rarity"] != "magic":
			Sfx.play("crystal", self, -4.0, 0.03)
