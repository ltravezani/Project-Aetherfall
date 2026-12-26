class_name Mount
extends Node3D
## Montaria mecânica do herói: os cavalos do estábulo do Toren, com sela e as cores de cada modelo.
## Preço, nível e velocidade vêm de "mounts" em economy_and_balance.json. Olha para -Z, como o herói.

const LOOKS := {
	"mnt_brass_steed": {"tone": Color("#e8b25c"), "cloth": Color("#6e2620"), "glow": Color("#ffb04a")},
	"mnt_steam_stag": {"tone": Color("#8fc0a0"), "cloth": Color("#2c4a36"), "glow": Color("#8dffb8"), "antlers": true},
	"mnt_winter_courser": {"tone": Color("#a9c8f0"), "cloth": Color("#27375e"), "glow": Color("#9fe6ff"), "crystals": true},
}
## Altura em que o herói se senta.
const SEAT := 0.62
const GALLOP := 5.0

static var _shape := {}
static var _parts: Dictionary[String, ArrayMesh] = {}

var mount_id := ""
## Quanto o assento sobe e desce no galope.
var bounce := 0.0

var _body := Node3D.new()
var _head: MeshInstance3D
var _tail: MeshInstance3D
var _legs: Array[MeshInstance3D] = []
var _phase := 0.0
var _steam: GPUParticles3D


static func data(id: String) -> Dictionary:
	for entry: Dictionary in GameDatabase.economy.get("mounts", []):
		if entry["id"] == id:
			return entry
	return {}


static func create(id: String) -> Mount:
	var mount := Mount.new()
	mount.name = "Mount"
	mount.mount_id = id
	return mount


func _ready() -> void:
	if _shape.is_empty():
		_shape = CritterShapes.build("horse")
		_make_parts()
	var look: Dictionary = LOOKS[mount_id]
	var metal := Steampunk.metal_material(look["tone"])
	rotation.y = PI
	add_child(_body)
	_piece(_body, _shape["body"], metal)
	_head = _piece(_body, _shape["head"], metal, _shape["head_at"])
	_tail = _piece(_body, _shape["tail"], metal, _shape["tail_at"])
	for at: Vector3 in _shape["legs_at"]:
		_legs.append(_piece(_body, _shape["leg"], metal, at))
	_piece(_body, _shape["metal"], Steampunk.metal_material(Steampunk.BRASS))
	_piece(_body, _parts["saddle"], MeshKit.matte(Color("#5a3622")))
	_piece(_body, _parts["blanket"], MeshKit.matte(look["cloth"]))
	_piece(_body, _parts["tack"], Steampunk.metal_material(Steampunk.BRASS))
	_piece(_head, _parts["bridle"], MeshKit.matte(Color("#3b2418")))
	_piece(_body, _parts["core"], MeshKit.matte(look["glow"], 1.8))
	if look.has("antlers"):
		_piece(_head, _parts["antlers"], Steampunk.metal_material(Steampunk.COPPER.lightened(0.2)))
		_piece(_head, _parts["tips"], MeshKit.matte(look["glow"], 1.6))
	if look.has("crystals"):
		_piece(_head, _parts["mane"], MeshKit.matte(look["glow"], 0.9))
		_piece(_body, _parts["shards"], MeshKit.matte(look["glow"], 0.7))


func _piece(parent: Node3D, mesh: Mesh, material: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node


## Passo parado, trote ou galope, conforme a velocidade.
func animate(speed: float, delta: float) -> void:
	var stride := clampf(speed / GALLOP, 0.0, 1.0)
	_phase += delta * (1.6 + 10.5 * stride)
	for i in _legs.size():
		# No galope, as patas da frente vão quase juntas, e as de trás respondem.
		var beat := _phase + (0.0 if i < 2 else PI * 0.85) + (0.55 if i % 2 == 1 else 0.0)
		_legs[i].rotation.x = sin(beat) * 0.78 * stride
		_legs[i].position.y = _shape["legs_at"][i].y + maxf(0.0, cos(beat)) * 0.07 * stride
	bounce = (absf(sin(_phase * 0.5)) * 0.11 - 0.02) * stride + sin(_phase * 0.8) * 0.008 * (1.0 - stride)
	_body.position.y = bounce
	_body.rotation.x = sin(_phase + 0.6) * 0.05 * stride
	_head.rotation.x = 0.16 * stride + sin(_phase + 1.4) * 0.09 * stride + sin(_phase * 0.4) * 0.05 * (1.0 - stride)
	_head.rotation.y = sin(_phase * 0.23) * 0.2 * (1.0 - stride)
	_tail.rotation.x = 0.75 * stride + sin(_phase) * 0.12
	_tail.rotation.y = sin(_phase * 0.7) * 0.18


static func _make_parts() -> void:
	var saddle := MeshKit.begin()
	# Assento curvo, com o arção na frente e o encosto atrás.
	MeshKit.tube(saddle, [Vector3(0, 1.39, -0.24), Vector3(0, 1.36, -0.12), Vector3(0, 1.345, 0.02), Vector3(0, 1.37, 0.16), Vector3(0, 1.42, 0.2)], [0.09, 0.13, 0.125, 0.09, 0.0], 9)
	MeshKit.tube(saddle, [Vector3(-0.15, 1.38, -0.24), Vector3(0, 1.5, -0.27), Vector3(0.15, 1.38, -0.24)], [0.035, 0.05, 0.035], 7)
	MeshKit.tube(saddle, [Vector3(0, 1.38, 0.17), Vector3(0, 1.52, 0.2)], [0.04, 0.045], 7)
	for side: float in [-1.0, 1.0]:
		MeshKit.plate(saddle, [Vector2(-0.17, 0.0), Vector2(0.14, 0.0), Vector2(0.17, -0.36), Vector2(0.0, -0.46), Vector2(-0.13, -0.34)], 0.03, 0.012, Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3(side * 0.27, 1.3, 0.0)))
	_parts["saddle"] = saddle.commit()
	var blanket := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		MeshKit.plate(blanket, [Vector2(-0.34, 0.02), Vector2(0.3, 0.02), Vector2(0.34, -0.42), Vector2(0.17, -0.5), Vector2(0.0, -0.44), Vector2(-0.17, -0.5), Vector2(-0.36, -0.42)], 0.02, 0.006, Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3(side * 0.292, 1.24, -0.06)))
	MeshKit.tube(blanket, [Vector3(0, 1.1, -0.42), Vector3(0, 1.09, -0.06), Vector3(0, 1.11, 0.3)], [0.282, 0.296, 0.282], 14)
	_parts["blanket"] = blanket.commit()
	var tack := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		MeshKit.hoop(tack, Vector3(side * 0.36, 0.72, 0.05), 0.075, 0.014, 0.0, TAU, Basis(Vector3.UP, PI / 2.0))
		MeshKit.tube(tack, [Vector3(side * 0.31, 1.2, 0.04), Vector3(side * 0.36, 0.79, 0.05)], [0.012, 0.012], 5)
	_parts["tack"] = tack.commit()
	var bridle := MeshKit.begin()
	MeshKit.hoop(bridle, Vector3(0, 0.36, 0.42), 0.088, 0.013, 0.0, TAU, Basis(Vector3.RIGHT, -0.7))
	MeshKit.hoop(bridle, Vector3(0, 0.47, 0.2), 0.125, 0.013, 0.0, TAU, Basis(Vector3.RIGHT, -0.5))
	for side: float in [-1.0, 1.0]:
		MeshKit.tube(bridle, [Vector3(side * 0.09, 0.36, 0.42), Vector3(side * 0.17, 0.3, 0.1), Vector3(side * 0.13, 0.4, -0.28)], [0.011, 0.011, 0.011], 5)
	_parts["bridle"] = bridle.commit()
	var core := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		MeshKit.lathe(core, [Vector2(0, -0.05), Vector2(0.05, 0), Vector2(0, 0.05)], 8, Color.WHITE, Vector3(side * 0.31, 1.0, 0.36))
	MeshKit.lathe(core, [Vector2(0, -0.07), Vector2(0.075, 0), Vector2(0, 0.07)], 9, Color.WHITE, Vector3(0, 1.13, 0.66))
	_parts["core"] = core.commit()
	var antlers := MeshKit.begin()
	var tips := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		var root := Vector3(side * 0.05, 0.56, 0.08)
		MeshKit.tube(antlers, [root, root + Vector3(side * 0.16, 0.2, -0.08), root + Vector3(side * 0.26, 0.48, 0.0)], [0.026, 0.022, 0.01], 6)
		MeshKit.tube(antlers, [root + Vector3(side * 0.13, 0.16, -0.06), root + Vector3(side * 0.12, 0.32, 0.12)], [0.02, 0.009], 6)
		MeshKit.tube(antlers, [root + Vector3(side * 0.2, 0.3, -0.06), root + Vector3(side * 0.38, 0.4, 0.04)], [0.018, 0.008], 6)
		for end: Vector3 in [Vector3(side * 0.26, 0.48, 0.0), Vector3(side * 0.12, 0.32, 0.12), Vector3(side * 0.38, 0.4, 0.04)]:
			MeshKit.lathe(tips, [Vector2(0, -0.035), Vector2(0.024, 0), Vector2(0, 0.06)], 6, Color.WHITE, root + end)
	_parts["antlers"] = antlers.commit()
	_parts["tips"] = tips.commit()
	var mane := MeshKit.begin()
	for i in 7:
		MeshKit.crystal(mane, Vector3(0, -0.02 + i * 0.085, -0.1 + i * 0.04), Vector3(0.18 * (1 if i % 2 == 0 else -1), 0.75, -1.0).normalized(), 0.26 - absf(i - 3) * 0.025, 0.035, Color.WHITE)
	MeshKit.crystal(mane, Vector3(0, 0.52, 0.2), Vector3(0, 0.8, 0.7).normalized(), 0.3, 0.032, Color.WHITE)
	_parts["mane"] = mane.commit()
	var shards := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		for i in 3:
			MeshKit.crystal(shards, Vector3(side * 0.13, 1.28, -0.5 - i * 0.07), Vector3(side * (0.5 + i * 0.2), 1.0, -0.5).normalized(), 0.24 - i * 0.04, 0.035, Color.WHITE)
	_parts["shards"] = shards.commit()
