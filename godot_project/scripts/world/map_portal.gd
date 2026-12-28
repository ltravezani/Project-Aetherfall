class_name MapPortal
extends Node3D
## Portal para outro mapa, acionado com E.

signal entered(portal: MapPortal)

const COLORS := {
	"sylvara_canopy": [Color("#2D8A68"), Color("#7CE0C3")],
	"frostspire_citadel": [Color("#3A5FA8"), Color("#D6F2FF")],
	"valen_bastion": [Color("#2F5FC4"), Color("#A8D8FF")],
	"crypt_of_embers": [Color("#8E2A1C"), Color("#FF9A3C")],
	"lost_tower": [Color("#2A2F7A"), Color("#9FE8FF")],
	"tomorrow_ruins": [Color("#5A1F7A"), Color("#FFB04A")],
	"ysmerel_realm": [Color("#1c8f7a"), Color("#c9ffe6")],
	"ithravel_castle": [Color("#2a1a6a"), Color("#b9a4ff")],
}

var to_map := ""
var data := {}

var _gears: Array[Node3D] = []
## Os portais de Ysmerel têm forma própria ("shape" em maps.json), sem a máquina.
var _elven: ElfPortal
@onready var _label: Label3D = $Label


## Chame antes de adicionar à cena.
func setup(portal: Dictionary) -> void:
	data = portal
	to_map = data["to_map"]
	$Label.text = data["label"]
	var colors: Array = COLORS.get(data["to_map"], [Color.SKY_BLUE, Color.WHITE])
	var material: ShaderMaterial = $Swirl.material_override.duplicate()
	material.set_shader_parameter("color_a", colors[0])
	material.set_shader_parameter("color_b", colors[1])
	$Swirl.material_override = material
	$Light.light_color = colors[1]
	if data.has("shape"):
		_elven = ElfPortal.create(data["shape"], colors)
		add_child(_elven)
		for part: String in ["Base", "Ring", "RingGold", "Swirl", "Light"]:
			(get_node(part) as Node3D).hide()
		$Label.position.y = 9.6
	else:
		_add_machine(colors[1])


func _ready() -> void:
	if _elven != null:
		_elven.set_open(is_open(), false)
	if data.has("needs_quest"):
		QuestLog.changed.connect(_update_lock)
		HeroProgress.changed.connect(_update_lock)
		_update_lock()


func is_open() -> bool:
	return PlayerSession.is_portal_open(data)


## Fechado, o portal fica apagado e com as engrenagens paradas.
func _update_lock() -> void:
	if _elven != null:
		if is_open() and _elven.opened <= 0.0:
			_elven.set_open(true, true)
		return
	$Swirl.visible = is_open()
	$Light.visible = is_open()


## Arco de pedra escura montado em uma máquina de latão: coroa dentada que gira, engrenagens de apoio e runas na base.
func _add_machine(glow: Color) -> void:
	var stone := MapLook.stone_material(Color("#6d6470"), 0.45)
	$Base.material_override = stone
	$Ring.material_override = stone
	$RingGold.material_override = Steampunk.metal_material(Steampunk.BRASS)
	# Coroa dentada em volta do arco, igual pela frente e por trás.
	var teeth := MeshKit.begin()
	for i in 26:
		var angle := TAU * i / 26.0
		MeshKit.box(teeth, Transform3D(Basis(Vector3.BACK, angle), Vector3(cos(angle), sin(angle), 0.0) * 2.98), Vector3(0.62, 0.36, 0.34))
	var crown := MeshKit.instance(self, teeth, Steampunk.metal_material(Steampunk.COPPER))
	crown.position.y = 2.6
	_gears.append(crown)
	for side: float in [-1.0, 1.0]:
		_add_gear(0.95, 12, 0.3, Steampunk.BRASS, Vector3(side * 3.0, 0.9, 0.25))
	var bolts := MeshKit.begin()
	var runes := MeshKit.begin()
	for i in 12:
		var way := Vector3(cos(TAU * i / 12.0), sin(TAU * i / 12.0), 0.0)
		MeshKit.box(bolts, Transform3D(Basis(Vector3.BACK, TAU * i / 12.0), Vector3(0, 2.6, 0.0) + way * 2.55), Vector3(0.5, 0.22, 0.84))
	for i in 18:
		var angle := TAU * (i + 0.5) / 18.0
		MeshKit.box(runes, Transform3D(Basis(Vector3.UP, -angle), Vector3(cos(angle) * 3.2, 0.205, sin(angle) * 3.2)), Vector3(0.12, 0.02, 0.5))
	MeshKit.instance(self, bolts, Steampunk.metal_material(Steampunk.BRASS))
	MeshKit.instance(self, runes, MeshKit.matte(glow, 1.2))


func _add_gear(radius: float, teeth: int, thickness: float, color: Color, at: Vector3) -> void:
	var gear := MeshInstance3D.new()
	gear.mesh = Steampunk.gear_mesh(radius, teeth, thickness)
	gear.material_override = Steampunk.metal_material(color)
	gear.position = at
	add_child(gear)
	_gears.append(gear)


## Com o portal entre a câmera e o herói, o nome cobriria a tela: ele some, e o aviso da tecla E continua dizendo o destino.
func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var ahead := -camera.global_basis.z
		var hero := get_tree().get_first_node_in_group("player") as Node3D
		var is_in_front := hero != null and (global_position - camera.global_position).dot(ahead) < (hero.global_position - camera.global_position).dot(ahead) - 0.5
		var is_near := _label.global_position.distance_to(camera.global_position) < 9.0
		_label.modulate.a = move_toward(_label.modulate.a, 0.0 if is_in_front or is_near else 1.0, delta * 5.0)
		_label.outline_modulate.a = _label.modulate.a
		_label.visible = _label.modulate.a > 0.01
	if data.has("needs_quest") and not is_open():
		return
	for i in _gears.size():
		_gears[i].rotate_object_local(Vector3.BACK, delta * (0.12 if i == 0 else -0.42))


func prompt_text() -> String:
	var place: String = GameDatabase.get_map_by_id(to_map)["name"]
	return "viajar para %s" % place if is_open() else "examinar a porta (%s)" % place


func interact(_player: Node3D) -> void:
	entered.emit(self)
