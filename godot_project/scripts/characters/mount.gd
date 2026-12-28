class_name Mount
extends Node3D
## Montaria mecânica do herói: os cavalos do estábulo do Toren, com sela e as cores de cada modelo.
## Preço, nível e velocidade vêm de "mounts" em economy_and_balance.json. Olha para -Z, como o herói.

const LOOKS := {
	"mnt_brass_steed": {"tone": Color("#e8b25c"), "cloth": Color("#6e2620"), "glow": Color("#ffb04a")},
	"mnt_steam_stag": {"tone": Color("#8fc0a0"), "cloth": Color("#2c4a36"), "glow": Color("#8dffb8"), "antlers": true},
	"mnt_winter_courser": {"tone": Color("#a9c8f0"), "cloth": Color("#27375e"), "glow": Color("#9fe6ff"), "crystals": true},
	# Os de placas perdem o castanho da malha e ficam só com a cor do metal.
	"mnt_black_iron": {"tone": Color("#8a88a0"), "plate": Color("#3c3a46"), "cloth": Color("#3a1a1c"), "glow": Color("#ff7a2a"), "plates": true, "stacks": true},
	"mnt_white_stag": {"shape": "great_stag", "tone": Color("#d6d0cc"), "cloth": Color("#3c4a8a"), "glow": Color("#8cf5d2"), "flowers": true},
	"mnt_bell_strider": {"tone": Color("#a08ee0"), "plate": Color("#7a68a4"), "cloth": Color("#2c2048"), "glow": Color("#ffb0f0"), "plates": true, "bell": true},
}
## Altura em que o herói se senta.
const SEAT := 0.62
const GALLOP := 5.0

static var _shapes: Dictionary[String, Dictionary] = {}
static var _parts: Dictionary[String, ArrayMesh] = {}

var mount_id := ""
## Quanto o assento sobe e desce no galope.
var bounce := 0.0

var _shape := {}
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
	var look: Dictionary = LOOKS[mount_id]
	_shape = _shape_of(look.get("shape", "horse"))
	rotation.y = PI
	add_child(_body)
	var suffix := "_gray" if look.has("plates") else ""
	var is_alive := look.has("flowers")
	var coat: Material = MeshKit.matte(look["tone"]) if is_alive else Surface.polished(look["tone"])
	var trim: Material = ElfKit.silver() if is_alive else Steampunk.metal_material(Steampunk.BRASS)
	_piece(_body, _shape["body" + suffix], coat)
	_head = _piece(_body, _shape["head" + suffix], coat, _shape["head_at"])
	_tail = _piece(_body, _shape["tail" + suffix], coat, _shape["tail_at"])
	for at: Vector3 in _shape["legs_at"]:
		_legs.append(_piece(_body, _shape["leg" + suffix], coat, at))
	_piece(_body, _parts["saddle"], Surface.create("pedra", Color("#cfc4ae") if is_alive else Color("#5a3622"), 1.6))
	_piece(_body, _parts["blanket"], MeshKit.matte(look["cloth"]))
	_piece(_body, _parts["tack"], trim)
	if is_alive:
		_piece(_head, _parts["garland"], ElfKit.leaf())
		_piece(_head, _parts["blossoms"], MeshKit.matte(look["glow"], 1.5))
		_piece(_body, _parts["moons"], trim)
		ElfKit.petals(_body, Vector3(0, 1.0, -0.4), 0.7, Color("#ffd9e6"), 10, 0.8)
		return
	_piece(_body, _shape["metal"], trim)
	_piece(_head, _parts["bridle"], MeshKit.matte(Color("#3b2418")))
	_piece(_body, _parts["core"], MeshKit.matte(look["glow"], 1.8))
	if look.has("antlers"):
		_piece(_head, _parts["antlers"], Steampunk.metal_material(Steampunk.COPPER.lightened(0.2)))
		_piece(_head, _parts["tips"], MeshKit.matte(look["glow"], 1.6))
	if look.has("plates"):
		_piece(_head, _parts["mask"], Surface.polished(look["plate"]))
		_piece(_body, _parts["barding"], Surface.polished(look["plate"]))
	if look.has("stacks"):
		_piece(_body, _parts["stacks"], Steampunk.metal_material(Steampunk.COPPER))
		_piece(_body, _parts["embers"], MeshKit.matte(look["glow"], 2.0))
		_piece(_head, _parts["horn"], Steampunk.metal_material(Steampunk.COPPER))
	if look.has("bell"):
		_piece(_body, _parts["dials"], Steampunk.metal_material(Steampunk.BRASS))
		_piece(_body, _parts["hours"], MeshKit.matte(look["glow"], 1.6))
		_piece(_head, _parts["bell"], Steampunk.metal_material(Steampunk.BRASS))
		_piece(_head, _parts["crest"], MeshKit.matte(look["glow"], 1.3))
	if look.has("crystals"):
		_piece(_head, _parts["mane"], MeshKit.matte(look["glow"], 0.9))
		_piece(_body, _parts["shards"], MeshKit.matte(look["glow"], 0.7))


static func _shape_of(kind: String) -> Dictionary:
	if _parts.is_empty():
		_make_parts()
	if not _shapes.has(kind):
		var shape := CritterShapes.build(kind).duplicate()
		if kind == "horse":
			for part: String in ["body", "head", "tail", "leg"]:
				shape[part + "_gray"] = _gray(shape[part])
		_shapes[kind] = shape
	return _shapes[kind]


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


## A mesma malha, com as cores trocadas pelo cinza de mesma luz.
static func _gray(source: ArrayMesh) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var colors := PackedColorArray()
		for color: Color in arrays[Mesh.ARRAY_COLOR]:
			var light := 0.3 + color.get_luminance() * 0.9
			colors.append(Color(light, light, light))
		arrays[Mesh.ARRAY_COLOR] = colors
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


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
	_make_armor()
	_make_flowers()


## Peças das montarias do Capítulo 3: placas de guerra, chaminés, relógios e o sino.
static func _make_armor() -> void:
	var mask := MeshKit.begin()
	MeshKit.plate(mask, [Vector2(-0.075, 0.0), Vector2(0.075, 0.0), Vector2(0.095, 0.2), Vector2(0.05, 0.34), Vector2(0.0, 0.38), Vector2(-0.05, 0.34), Vector2(-0.095, 0.2)], 0.03, 0.012, Transform3D(Basis(Vector3.RIGHT, -0.62), Vector3(0, 0.33, 0.5)))
	for i in 4:
		MeshKit.tube(mask, [Vector3(0, 0.02 + i * 0.12, -0.13 + i * 0.05), Vector3(0, 0.12 + i * 0.12, -0.2 + i * 0.05)], [0.09 - i * 0.008, 0.03], 6)
	_parts["mask"] = mask.commit()
	var barding := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		for i in 3:
			MeshKit.plate(barding, [Vector2(-0.13, 0.0), Vector2(0.13, 0.0), Vector2(0.15, -0.2), Vector2(0.0, -0.3), Vector2(-0.15, -0.2)], 0.03, 0.012, Transform3D(Basis(Vector3.UP, side * (PI / 2.0 - 0.35)) * Basis(Vector3.RIGHT, 0.12), Vector3(side * (0.29 - i * 0.02), 1.3 - i * 0.12, 0.46 + i * 0.05)))
		MeshKit.plate(barding, [Vector2(-0.2, 0.03), Vector2(0.2, 0.03), Vector2(0.23, -0.22), Vector2(0.05, -0.36), Vector2(-0.22, -0.26)], 0.03, 0.012, Transform3D(Basis(Vector3.UP, side * (PI / 2.0 + 0.2)) * Basis(Vector3.RIGHT, 0.14), Vector3(side * 0.31, 1.27, -0.58)))
	_parts["barding"] = barding.commit()
	var stacks := MeshKit.begin()
	var embers := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		for i in 2:
			var foot := Vector3(side * 0.15, 1.24, -0.52 - i * 0.17)
			var top := foot + Vector3(side * 0.09, 0.38 - i * 0.1, -0.1)
			MeshKit.tube(stacks, [foot, foot.lerp(top, 0.85), foot.lerp(top, 0.86), top], [0.05, 0.043, 0.06, 0.062], 9)
			MeshKit.lathe(embers, [Vector2(0, -0.02), Vector2(0.045, 0.0), Vector2(0, 0.045)], 8, Color.WHITE, top)
		MeshKit.tube(embers, [Vector3(side * 0.33, 1.02, -0.3), Vector3(side * 0.345, 0.98, 0.0), Vector3(side * 0.33, 1.02, 0.28)], [0.012, 0.016, 0.012], 6)
	_parts["stacks"] = stacks.commit()
	_parts["embers"] = embers.commit()
	var horn := MeshKit.begin()
	MeshKit.tube(horn, [Vector3(0, 0.56, 0.24), Vector3(0, 0.72, 0.38), Vector3(0, 0.95, 0.46)], [0.045, 0.032, 0.002], 8)
	_parts["horn"] = horn.commit()
	var dials := MeshKit.begin()
	var hours := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		var center := Vector3(side * 0.34, 1.16, -0.52)
		MeshKit.hoop(dials, center, 0.17, 0.02, 0.0, TAU, turn)
		for i in 12:
			var way := turn * Vector3(cos(TAU * i / 12.0), sin(TAU * i / 12.0), 0)
			MeshKit.tube(hours, [center + way * 0.11, center + way * 0.145], [0.01, 0.01], 4)
		for hand: Array in [[0.9, 0.07], [2.6, 0.11]]:
			MeshKit.tube(hours, [center + Vector3(side * 0.012, 0, 0), center + Vector3(side * 0.012, 0, 0) + turn * Vector3(cos(hand[0]), sin(hand[0]), 0) * float(hand[1])], [0.014, 0.003], 5)
	_parts["dials"] = dials.commit()
	_parts["hours"] = hours.commit()
	# O sino pende do pescoço, na frente do peito.
	var bell := MeshKit.begin()
	MeshKit.hoop(bell, Vector3(0, 0.02, 0.06), 0.2, 0.018, 0.0, TAU, Basis(Vector3.RIGHT, -0.85))
	MeshKit.lathe(bell, [Vector2(0.0, -0.06), Vector2(0.085, -0.09), Vector2(0.1, -0.08), Vector2(0.06, 0.0), Vector2(0.04, 0.09), Vector2(0.0, 0.1)], 12, Color.WHITE, Vector3(0, -0.2, 0.25))
	_parts["bell"] = bell.commit()
	var crest := MeshKit.begin()
	for i in 8:
		MeshKit.crystal(crest, Vector3(0, 0.0 + i * 0.075, -0.12 + i * 0.04), Vector3(0, 0.8, -1.0).normalized(), 0.3 - absf(i - 4) * 0.03, 0.022, Color.WHITE)
	MeshKit.lathe(crest, [Vector2(0, -0.03), Vector2(0.028, 0), Vector2(0, 0.03)], 8, Color.WHITE, Vector3(0, -0.29, 0.25))
	_parts["crest"] = crest.commit()


## Enfeites do cervo branco: colar de folhas, flores acesas na galhada e luas de prata nos flancos.
static func _make_flowers() -> void:
	var garland := MeshKit.begin()
	var blossoms := MeshKit.begin()
	for i in 14:
		var angle := TAU * i / 14.0
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var at := Vector3(0, 0.1, 0.06) + Basis(Vector3.RIGHT, 0.55) * (out * 0.2)
		ElfKit.blade(garland, at, (Basis(Vector3.RIGHT, 0.55) * out + Vector3.DOWN * 0.7).normalized(), out, 0.15, 0.07, ElfKit.LEAF.lightened(0.12 * (i % 3)))
		if i % 2 == 0:
			ElfKit.flower(garland, at + out * 0.03, out, 0.07, [Color("#fff4ee"), ElfKit.ROSE, ElfKit.DAWN][i / 2 % 3])
	# As mesmas pontas de galhada que CritterShapes desenha.
	var root := Vector3(0.05, 0.46 + 0.112, 0.25 - 0.014)
	for side: float in [-1.0, 1.0]:
		for tip: Vector3 in [Vector3(0.16, 0.36, 0.0), Vector3(0.1, 0.24, 0.1), Vector3(0.24, 0.32, 0.02)]:
			var end := root + tip * 2.35
			ElfKit.flower(blossoms, Vector3(end.x * side, end.y, end.z), Vector3(side * 0.3, 1, 0.2).normalized(), 0.075, Color.WHITE)
	_parts["garland"] = garland.commit()
	_parts["blossoms"] = blossoms.commit()
	var moons := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		MeshKit.plate(moons, ElfKit.crescent(0.11, 0.085), 0.025, 0.008, Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3(side * 0.31, 0.98, 0.42)))
		for i in 4:
			MeshKit.lathe(moons, [Vector2(0.0, -0.03), Vector2(0.018, 0.0), Vector2(0.0, 0.03)], 6, Color.WHITE, Vector3(side * 0.315, 0.79, -0.32 + i * 0.16))
	_parts["moons"] = moons.commit()
