class_name HeroView
extends SubViewportContainer
## Boneco do herói em um quadro próprio, com a classe e o equipamento. Serve aos menus e ao retrato.

## Retrato: câmera no rosto, desenhada uma vez só.
var is_portrait := false
var turn_speed := 0.5

var _viewport: SubViewport
var _stand: Node3D


static func create(view_size: Vector2, portrait := false) -> HeroView:
	var view := HeroView.new()
	view.custom_minimum_size = view_size
	view.is_portrait = portrait
	return view


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	add_child(_viewport)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color.TRANSPARENT
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.5, 0.52, 0.66)
	world.environment.ambient_light_energy = 0.8
	_viewport.add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(-0.6, 0.6, 0.0)
	light.light_color = Color(1.0, 0.82, 0.6)
	light.light_energy = 1.3
	_viewport.add_child(light)
	var camera := Camera3D.new()
	camera.fov = 30.0
	camera.position = Vector3(0.0, 1.58, 0.82) if is_portrait else Vector3(0.0, 1.0, 4.1)
	_viewport.add_child(camera)
	if not is_portrait:
		var pedestal := MeshInstance3D.new()
		pedestal.mesh = Steampunk.gear_mesh(0.75, 18, 0.08)
		pedestal.material_override = Steampunk.metal_material(Steampunk.BRASS)
		pedestal.rotation.x = -PI / 2.0
		pedestal.position.y = -0.05
		_viewport.add_child(pedestal)
	_stand = Node3D.new()
	_viewport.add_child(_stand)


func _process(delta: float) -> void:
	if is_visible_in_tree() and not is_portrait:
		_stand.rotation.y += delta * turn_speed


func show_hero(class_id: String, equipped: Dictionary) -> void:
	UiStyle.clear(_stand)
	_stand.rotation.y = 0.35
	# Os mesmos nomes e eixos da cena do herói, para as asas se prenderem do mesmo jeito.
	var model := Node3D.new()
	model.name = "Model"
	model.rotation.y = PI
	var character := CharacterModel.new()
	character.name = "Character"
	character.rotation.y = PI
	character.animation_source = load("res://assets/characters/quaternius/animations_ual1.glb")
	ClassLook.apply(class_id, character)
	model.add_child(character)
	_stand.add_child(model)
	character.play("Idle")
	var armor := ArmorVisual.new()
	armor.setup_on(model)
	armor.show_items(equipped)
	if is_portrait:
		_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		get_tree().create_timer(0.4).timeout.connect(func() -> void:
			if is_instance_valid(self):
				_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED)
		return
	var weapon := WeaponVisual.new()
	WeaponGrip.equip(character, weapon, WeaponGrip.STYLES[class_id])
	weapon.show_item(equipped.get("weapon", {}))
	var wings := WingVisual.new()
	wings.setup_on(model)
	wings.show_item(equipped.get("wings", {}))
