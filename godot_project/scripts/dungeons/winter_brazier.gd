class_name WinterBrazier
extends StaticBody3D
## Braseiro do Salão da Regente. Na nevasca de Hiberna, só fica a salvo quem está perto de um aceso.

const FIRE := Color("#ffb060")

static var _bowl: ArrayMesh
static var _coal: ArrayMesh

var is_lit := true

var _flame: MeshInstance3D
var _light: OmniLight3D
var _halo: MeshInstance3D
var _coals: MeshInstance3D


static func create(at: Vector3) -> WinterBrazier:
	var brazier := WinterBrazier.new()
	brazier.position = at
	brazier.collision_layer = 16
	brazier.collision_mask = 0
	return brazier


func _ready() -> void:
	if _bowl == null:
		_make_meshes()
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = 0.8
	shape.shape.height = 2.0
	shape.position.y = 1.0
	add_child(shape)
	_mesh(_bowl, Steampunk.metal_material(Steampunk.IRON))
	_coals = _mesh(_coal, MeshKit.matte(Color("#ff7a30"), 1.4))
	_flame = MonsterVisual.blob(self, Vector3(0, 2.05, 0), Vector3(1.0, 1.7, 1.0), MonsterVisual.ethereal(Color("#ff6a1a"), Color("#ffe09a"), 1.7), MonsterVisual.cone(1.0, 0.5))
	_light = OmniLight3D.new()
	_light.light_color = FIRE
	_light.light_energy = 2.6
	_light.omni_range = 12.0
	_light.position.y = 2.4
	add_child(_light)
	_halo = Steampunk.add_halo(self, Vector3(0, 2.0, 0), FIRE, 4.2)
	set_lit(is_lit)


func _process(_delta: float) -> void:
	var beat := 1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.011 + position.x)
	_flame.scale.y = 1.7 * beat
	_light.light_energy = 2.6 * beat


func set_lit(value: bool) -> void:
	if value and not is_lit and is_inside_tree():
		Vfx.shockwave(self, global_position, 5.0, Color(1.0, 0.7, 0.3, 0.9), 0.5)
		Sfx.play("fire", self, -2.0)
	is_lit = value
	_flame.visible = value
	_light.visible = value
	_halo.visible = value
	_coals.visible = value
	set_process(value)


func _mesh(mesh: ArrayMesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	add_child(node)
	return node


static func _make_meshes() -> void:
	var bowl := MeshKit.begin()
	MeshKit.lathe(bowl, [Vector2(0.62, 0.0), Vector2(0.62, 0.14), Vector2(0.3, 0.3), Vector2(0.17, 0.6), Vector2(0.2, 0.9), Vector2(0.62, 1.18), Vector2(0.78, 1.5), Vector2(0.7, 1.5), Vector2(0.55, 1.3), Vector2(0.0, 1.25)], 16)
	for i in 6:
		var way := Vector3(sin(TAU * i / 6.0), 0, cos(TAU * i / 6.0))
		MeshKit.tube(bowl, [way * 0.72 + Vector3.UP * 1.35, way * 0.86 + Vector3.UP * 1.62, way * 0.76 + Vector3.UP * 1.9], [0.05, 0.045, 0.01], 6)
	_bowl = bowl.commit()
	var coal := MeshKit.begin()
	MeshKit.lathe(coal, [Vector2(0.58, 1.33), Vector2(0.42, 1.44), Vector2(0.0, 1.5)], 12)
	_coal = coal.commit()
