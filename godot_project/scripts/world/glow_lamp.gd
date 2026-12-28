class_name GlowLamp
extends StaticBody3D
## Lampião de vaga-lumes: acende quando o herói chega perto e abre um círculo claro no escuro.

signal lit(lamp: GlowLamp)

const LIGHT := Color("#9cf5d0")
const TOUCH := 2.6

var is_lit := false
## Raio do círculo claro.
var reach := 5.0
## Segundos até apagar sozinho; zero nunca apaga.
var burn_time := 0.0
## Falso quando só outra coisa pode acendê-lo.
var by_touch := true
var player: Player

var _left := 0.0
var _bulb: MeshInstance3D
var _halo: MeshInstance3D
var _light: OmniLight3D


static func create(at: Vector3, hero: Player, new_reach := 5.0, seconds := 0.0) -> GlowLamp:
	var lamp := GlowLamp.new()
	lamp.position = at
	lamp.player = hero
	lamp.reach = new_reach
	lamp.burn_time = seconds
	lamp.collision_layer = 16
	lamp.collision_mask = 0
	return lamp


func _ready() -> void:
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = 0.4
	shape.shape.height = 2.4
	shape.position.y = 1.2
	add_child(shape)
	var shelf := MeshKit.shelf("glow_lamp")
	if shelf.is_empty():
		var post := MeshKit.begin()
		ElfKit.braid(post, ElfKit.curve([Vector3(0, -0.1, 0), Vector3(0.05, 0.9, 0), Vector3(-0.04, 1.9, 0), Vector3(0.3, 2.6, 0), Vector3(0.72, 2.55, 0)], 5), 0.11, 3, 8.0, 0.4)
		MeshKit.lathe(post, [Vector2(0.42, 0.0), Vector2(0.3, 0.12), Vector2(0.12, 0.22)], 9)
		shelf["post"] = post.commit()
		var bulb := MeshKit.begin()
		var cage := MeshKit.begin()
		ElfKit.lantern(bulb, cage, Vector3(0.72, 2.42, 0), 0.42)
		shelf["bulb"] = bulb.commit()
		shelf["cage"] = cage.commit()
	_piece(shelf["post"], ElfKit.bark())
	_piece(shelf["cage"], ElfKit.silver())
	_bulb = _piece(shelf["bulb"], ElfKit.glow(LIGHT, 2.0))
	_halo = Steampunk.add_halo(self, Vector3(0.72, 2.0, 0), LIGHT, 3.4)
	_light = OmniLight3D.new()
	_light.light_color = LIGHT
	_light.light_energy = 1.8
	_light.omni_range = 8.0
	_light.position = Vector3(0.72, 2.0, 0)
	add_child(_light)
	_show()


func _piece(mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	add_child(node)
	return node


func _physics_process(delta: float) -> void:
	var near := by_touch and Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length() < TOUCH
	if near and not is_lit:
		set_lit(true)
	elif is_lit and burn_time > 0.0:
		_left = burn_time if near else _left - delta
		_light.light_energy = 1.8 * clampf(_left / 2.0, 0.25, 1.0)
		if _left <= 0.0:
			set_lit(false)


func set_lit(value: bool) -> void:
	if value == is_lit:
		return
	is_lit = value
	_left = burn_time
	if not is_inside_tree():
		return
	_show()
	if value:
		Sfx.play("harp_note", self, -8.0, 0.12)
		SkillFx.burst(self, global_position + Vector3(0.72, 2.0, 0), "star", LIGHT, 10, 1.2)
		Vfx.shockwave(self, global_position, reach, Color(LIGHT, 0.6), 0.5)
		lit.emit(self)


func _show() -> void:
	_bulb.material_override = ElfKit.glow(LIGHT, 2.0) if is_lit else ElfKit.glow(Color("#3c4a5c"), 0.1)
	_halo.visible = is_lit
	_light.visible = is_lit
