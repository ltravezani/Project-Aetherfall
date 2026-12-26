class_name ArmorVisual
extends RefCounted
## Peças de latão, aço e couro montadas por código sobre o traje do herói, conforme a armadura equipada.
## Cada peça é desenhada na pose de descanso, nos eixos do herói (que olha para -Z), e presa ao osso que a move.

## Cores e formas de cada conjunto. "metal", "trim", "cloth": cores. "gem": cor da joia acesa.
## As outras chaves são os lugares do herói, com as formas que a peça tem. "traveler" são as peças sem conjunto.
const STYLES: Dictionary[String, Dictionary] = {
	"set_valen_guard": {"metal": Color("#7d8794"), "trim": Color("#c98a35"), "cloth": Color("#7a2a22"), "gem": Color("#ff9a45"), "size": 1.0,
		"helmet": ["helm", "crest"], "armor": ["plate", "pauldrons", "gorget"], "gloves": ["bracers", "gauntlets"],
		"pants": ["belt", "tabard", "cuisses"], "boots": ["greaves", "sabatons"]},
	"set_living_sap": {"metal": Color("#3f6a5c"), "trim": Color("#d8b45a"), "cloth": Color("#1f4a3c"), "gem": Color("#5affd8"), "size": 1.12,
		"helmet": ["helm", "horns"], "armor": ["plate", "pauldrons", "spikes", "gorget"], "gloves": ["bracers", "gauntlets"],
		"pants": ["belt", "tabard", "cuisses"], "boots": ["greaves", "sabatons"]},
	"set_astral_weave": {"metal": Color("#b98a3a"), "trim": Color("#e8c777"), "cloth": Color("#33285e"), "gem": Color("#a58bff"), "size": 0.8,
		"helmet": ["tiara"], "armor": ["collar", "pauldrons", "orbs"], "gloves": ["bracers", "hand_jewels"],
		"pants": ["belt", "tabard", "leg_bands"], "boots": ["cuffs", "sabatons"]},
	"set_drowned_moon": {"metal": Color("#8fa3c8"), "trim": Color("#dfe8ff"), "cloth": Color("#2a4468"), "gem": Color("#7fd4ff"), "size": 0.86,
		"helmet": ["tiara", "crescent"], "armor": ["collar", "pauldrons", "orbs", "spikes"], "gloves": ["bracers", "hand_jewels"],
		"pants": ["belt", "tabard", "leg_bands"], "boots": ["cuffs", "sabatons"]},
	"set_emerald_hunt": {"metal": Color("#6a4630"), "trim": Color("#c98a35"), "cloth": Color("#2c5a3a"), "gem": Color("#7df0ae"), "size": 0.84,
		"helmet": ["brow", "leaves"], "armor": ["straps", "pauldrons"], "gloves": ["bracers"],
		"pants": ["belt", "pouches", "cuisses"], "boots": ["greaves"]},
	"set_grove_guardians": {"metal": Color("#4d5a3c"), "trim": Color("#d8b45a"), "cloth": Color("#3c2f22"), "gem": Color("#5affd8"), "size": 0.95,
		"helmet": ["brow", "antlers"], "armor": ["straps", "plate", "pauldrons", "spikes"], "gloves": ["bracers", "gauntlets"],
		"pants": ["belt", "pouches", "cuisses"], "boots": ["greaves", "sabatons"]},
	"set_chronos_artificer": {"metal": Color("#a8702c"), "trim": Color("#e2a548"), "cloth": Color("#4a2f22"), "gem": Color("#7fe3ff"), "size": 0.86,
		"helmet": ["goggles"], "armor": ["straps", "gears", "pauldrons"], "gloves": ["bracers", "hand_jewels"],
		"pants": ["belt", "pouches", "leg_bands"], "boots": ["cuffs"]},
	"set_boilermaker": {"metal": Color("#9a4a2c"), "trim": Color("#d99a45"), "cloth": Color("#33282a"), "gem": Color("#ff7a2a"), "size": 1.0,
		"helmet": ["cap", "goggles"], "armor": ["plate", "gears", "pauldrons", "boiler"], "gloves": ["bracers", "gauntlets"],
		"pants": ["belt", "pouches", "cuisses"], "boots": ["greaves", "sabatons"]},
	# Itens únicos: cada um tem a própria forma.
	"unq_whirlwind_gauntlets": {"metal": Color("#7b3a34"), "trim": Color("#e0a24a"), "cloth": Color("#3a2220"), "gem": Color("#ffcf5a"), "size": 1.0, "gloves": ["bracers", "gauntlets", "blades"]},
	"unq_lodestone_greaves": {"metal": Color("#3b3550"), "trim": Color("#c43a34"), "cloth": Color("#2a2438"), "gem": Color("#c79aff"), "size": 1.0, "boots": ["greaves", "sabatons", "magnets"]},
	"unq_vengeance_plate": {"metal": Color("#4a2a30"), "trim": Color("#c9763a"), "cloth": Color("#5a1c1c"), "gem": Color("#ff5a34"), "size": 1.2, "armor": ["plate", "pauldrons", "gorget", "thorns"]},
	"unq_echoing_crown": {"metal": Color("#c9a24a"), "trim": Color("#f2dc9a"), "cloth": Color("#33285e"), "gem": Color("#c9b0ff"), "size": 0.8, "helmet": ["tiara", "stars"]},
	"unq_homeward_boots": {"metal": Color("#5a4a9a"), "trim": Color("#ecd08a"), "cloth": Color("#2c2452"), "gem": Color("#ffe08a"), "size": 0.8, "boots": ["cuffs", "sabatons", "wings"]},
	"unq_boomerang_bracers": {"metal": Color("#4f6a3a"), "trim": Color("#e2c060"), "cloth": Color("#3b2c1e"), "gem": Color("#a8ff8a"), "size": 0.9, "gloves": ["bracers", "hand_jewels", "arrowheads"]},
	"unq_hungry_roots": {"metal": Color("#5b4630"), "trim": Color("#7fae4a"), "cloth": Color("#33261a"), "gem": Color("#b6ff5a"), "size": 0.9, "pants": ["belt", "cuisses", "vines"]},
	"unq_twin_goggles": {"metal": Color("#a8702c"), "trim": Color("#f0b85a"), "cloth": Color("#3a2420"), "gem": Color("#5affe0"), "size": 0.9, "helmet": ["goggles", "twin_lenses"]},
	"unq_rewinding_boots": {"metal": Color("#8a5a34"), "trim": Color("#f0b85a"), "cloth": Color("#3b2a22"), "gem": Color("#7fe3ff"), "size": 0.9, "boots": ["cuffs", "sabatons", "springs"]},
	"traveler": {"metal": Color("#6b4a34"), "trim": Color("#a9824c"), "cloth": Color("#57402f"), "gem": Color("#d8b98a"), "size": 0.8,
		"helmet": ["brow"], "gloves": ["wraps"], "pants": ["belt"], "boots": ["cuffs"]},
}
## Peças que aparecem no corpo e são montadas aqui.
const PLACES: PackedStringArray = ["helmet", "armor", "gloves", "pants", "boots"]

## Lugar -> {"key", "nodes"} do que está montado.
var _worn: Dictionary[String, Dictionary] = {}
var _model: Node3D
var _character: CharacterModel
var _nodes: Array[Node3D] = []
var _level := 0
var _tools: Dictionary[String, SurfaceTool] = {}
var _style := {}


## "model" é o nó "Model" do herói ou do boneco dos menus.
func setup_on(model: Node3D) -> void:
	_model = model
	_character = model.get_node("Character")


func is_shown(place := "armor") -> bool:
	return _worn.has(place)


func nodes() -> Array[Node3D]:
	var all: Array[Node3D] = []
	for place in _worn:
		all.append_array(_worn[place]["nodes"])
	return all


## Monta o que está em uso; só refaz as peças que mudaram.
func show_items(equipped: Dictionary) -> void:
	for place in PLACES:
		_show(place, equipped.get(place, {}))


func _show(place: String, item: Dictionary) -> void:
	var key := "" if item.is_empty() else "%s %d" % [item["item_id"], item.get("level", 0)]
	if key == _worn.get(place, {"key": ""})["key"]:
		return
	if _worn.has(place):
		for node: Node3D in _worn[place]["nodes"]:
			node.get_parent().queue_free()
		_worn.erase(place)
	if item.is_empty():
		return
	_style = STYLES[style_of(item["item_id"])]
	_level = int(item.get("level", 0))
	_nodes = []
	for part: String in _style.get(place, []):
		call("_add_" + part)
	_worn[place] = {"key": key, "nodes": _nodes}


static func style_of(item_id: String) -> String:
	return item_id if STYLES.has(item_id) else GameDatabase.get_item_by_id(item_id).get("set_id", "traveler")


# --- Ferramentas -----------------------------------------------------------------------------


## Posição de um osso em descanso, nos eixos do herói.
func _at(bone: String) -> Vector3:
	return _frame().origin + _frame().basis * _character.skeleton.get_bone_global_rest(_character.skeleton.find_bone(bone)).origin


func _frame() -> Transform3D:
	return _model.global_transform.affine_inverse() * _character.skeleton.global_transform


func _on(look: String) -> SurfaceTool:
	if not _tools.has(look):
		_tools[look] = MeshKit.begin()
	return _tools[look]


func _material(look: String) -> Material:
	var glow := WeaponVisual.tier(_level)
	if look == "gem":
		return MeshKit.matte(_style["gem"], 1.6)
	if look == "cloth":
		return MeshKit.matte(_style["cloth"])
	var material := Steampunk.metal_material(_style[look]).duplicate() as StandardMaterial3D
	# O refino acende o metal, como na arma.
	if glow["glow"] > 0.0:
		material.emission_enabled = true
		material.emission = glow["color"]
		material.emission_energy_multiplier = glow["glow"] * 0.07
	return material


## Junta o que foi desenhado e prende ao osso.
func _hang(bone: String) -> void:
	var mesh := ArrayMesh.new()
	for look in _tools:
		_tools[look].set_material(_material(look))
		_tools[look].commit(mesh)
	_tools = {}
	var node := MeshInstance3D.new()
	node.name = "Armor"
	node.mesh = mesh
	_character.attach_to_bone(node, bone)
	var skeleton := _character.skeleton
	var rest := skeleton.global_transform * skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	node.transform = rest.affine_inverse() * _model.global_transform
	_nodes.append(node)


## Casca em volta de um eixo de "from" a "to"; cada ponto do perfil é [posição de 0 a 1, raio].
## "arc" deixa só uma fatia da volta: 0 é o lado, PI / 2 é a frente (ou o alto, nas cascas deitadas).
func _shell(look: String, from: Vector3, to: Vector3, profile: Array[Vector2], flat := 1.0, sides := 14, arc := Vector2(0.0, TAU)) -> void:
	var along := to - from
	var side := along.cross(Vector3.FORWARD).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	var front := side.cross(along).normalized()
	var tool := _on(look)
	for i in profile.size() - 1:
		for k in sides:
			var a := lerpf(arc.x, arc.y, float(k) / sides)
			var b := lerpf(arc.x, arc.y, float(k + 1) / sides)
			var points: Array[Vector3] = []
			for corner: Vector2 in [Vector2(i, a), Vector2(i, b), Vector2(i + 1, b), Vector2(i + 1, a)]:
				var ring := profile[int(corner.x)]
				points.append(from + along * ring.x + (side * cos(corner.y) + front * sin(corner.y) * flat) * ring.y)
			MeshKit.quad(tool, points[0], points[1], points[2], points[3], Color.WHITE)
			MeshKit.quad(tool, points[3], points[2], points[1], points[0], Color.WHITE)


func _gem(at: Vector3, size: float) -> void:
	MeshKit.lathe(_on("gem"), [Vector2(0.0, -size), Vector2(size * 0.8, 0.0), Vector2(0.0, size)], 8, Color.WHITE, at)


func _gear(look: String, at: Vector3, radius: float, turn := Vector3.ZERO) -> void:
	_on(look).append_from(Steampunk.gear_mesh(radius, 10, radius * 0.3), 0, Transform3D(Basis.from_euler(turn), at))


# --- Peças -----------------------------------------------------------------------------------


func _torso(height: float, reach: float, z := 0.0) -> Vector3:
	var low := _at("spine_02")
	var high := _at("neck_01")
	return low.lerp(high, height) + Vector3(0, 0, z) * reach


func _add_plate() -> void:
	var wide := absf(_at("upperarm_l").x) + 0.005
	var low := _at("spine_01") + Vector3(0, 0.02, 0)
	var high := _at("neck_01") + Vector3(0, -0.04, 0)
	_shell("metal", low, high, [Vector2(0.0, wide * 0.9), Vector2(0.3, wide * 0.94), Vector2(0.62, wide * 1.06), Vector2(0.84, wide * 0.98), Vector2(1.0, wide * 0.62)], 0.8)
	_shell("trim", low, high, [Vector2(-0.03, wide * 0.93), Vector2(0.0, wide * 0.97), Vector2(0.05, wide * 0.93)], 0.8)
	# Quilha no peito e a joia do meio.
	var chest := low.lerp(high, 0.62) + Vector3(0, 0, -wide * 0.86)
	MeshKit.tube(_on("trim"), [low.lerp(high, 0.06) + Vector3(0, 0, -wide * 0.76), chest, low.lerp(high, 0.9) + Vector3(0, 0, -wide * 0.7)], [0.012, 0.022, 0.012], 6)
	_shell("trim", chest + Vector3(0, 0, 0.01), chest + Vector3(0, 0, -0.03), [Vector2(0.0, 0.055), Vector2(1.0, 0.045), Vector2(1.0, 0.0)])
	_gem(chest + Vector3(0, 0, -0.03), 0.034)
	_hang("spine_03")


func _add_gorget() -> void:
	var neck := _at("neck_01")
	_shell("trim", neck + Vector3(0, -0.055, 0), neck + Vector3(0, 0.035, 0), [Vector2(0.0, 0.13), Vector2(0.5, 0.1), Vector2(1.0, 0.108)], 0.95)
	_hang("spine_03")


## Gola alta e aberta na frente, das vestes.
func _add_collar() -> void:
	var neck := _at("neck_01") + Vector3(0, -0.05, 0.01)
	for i in 9:
		var a := lerpf(-0.75, PI + 0.75, i / 9.0)
		var b := lerpf(-0.75, PI + 0.75, (i + 1) / 9.0)
		var tall := 0.13 + sin((i + 0.5) / 9.0 * PI) * 0.07
		var points: Array[Vector3] = []
		for corner: Array in [[a, 0.11, 0.0], [b, 0.11, 0.0], [b, 0.2, tall], [a, 0.2, tall]]:
			points.append(neck + Vector3(cos(corner[0]) * corner[1], corner[2], sin(corner[0]) * corner[1]))
		MeshKit.quad(_on("cloth"), points[0], points[1], points[2], points[3], Color.WHITE)
		MeshKit.quad(_on("cloth"), points[3], points[2], points[1], points[0], Color.WHITE)
		MeshKit.tube(_on("trim"), [points[3], points[2]], [0.009, 0.009], 5)
	var chest := _torso(0.55, 1.0, -0.15)
	MeshKit.tube(_on("trim"), [neck + Vector3(0.1, 0, -0.07), chest, neck + Vector3(-0.1, 0, -0.07)], [0.01, 0.012, 0.01], 5)
	_gem(chest + Vector3(0, -0.02, -0.02), 0.032)
	_hang("spine_03")


func _add_pauldrons() -> void:
	var size: float = _style["size"]
	for bone: String in ["upperarm_l", "upperarm_r"]:
		var joint := _at(bone)
		var side := signf(joint.x)
		for i in 3:
			var from := joint + Vector3(side * (-0.035 + i * 0.045), 0.045 - i * 0.022, 0)
			var way := Vector3(side * 0.42, 0.9, 0).normalized()
			var reach := (0.125 - i * 0.012) * size
			_shell("metal" if i != 1 else "trim", from - way * 0.035, from + way * reach * 0.78, [Vector2(0.0, reach), Vector2(0.45, reach * 0.86), Vector2(0.8, reach * 0.5), Vector2(1.0, 0.0)], 1.0, 12)
		_gem(joint + Vector3(side * 0.05, 0.075 * size, -0.105 * size), 0.018)
		_hang(bone)


func _add_spikes() -> void:
	var size: float = _style["size"]
	for bone: String in ["upperarm_l", "upperarm_r"]:
		var joint := _at(bone)
		var side := signf(joint.x)
		for i in 3:
			var root := joint + Vector3(side * 0.02, 0.09 * size, (i - 1) * 0.07)
			MeshKit.tube(_on("trim"), [root, root + Vector3(side * 0.05, 0.08, (i - 1) * 0.02), root + Vector3(side * 0.06, 0.16 - absf(i - 1) * 0.04, (i - 1) * 0.05)], [0.022, 0.015, 0.001], 6)
		_hang("clavicle" + bone.right(2))


func _add_bracers() -> void:
	for bones: Array in [["lowerarm_l", "hand_l"], ["lowerarm_r", "hand_r"]]:
		var from := _at(bones[0]).lerp(_at(bones[1]), 0.18)
		var to := _at(bones[0]).lerp(_at(bones[1]), 0.88)
		_shell("metal", from, to, [Vector2(0.0, 0.074), Vector2(0.4, 0.07), Vector2(1.0, 0.058)], 1.0, 10)
		for place: float in [0.0, 0.5, 1.0]:
			_shell("trim", from.lerp(to, place - 0.05), from.lerp(to, place + 0.05), [Vector2(0.0, 0.056), Vector2(0.5, 0.081 - place * 0.015), Vector2(1.0, 0.054)], 1.0, 10)
		_hang(bones[0])


func _add_greaves() -> void:
	for bones: Array in [["calf_l", "foot_l"], ["calf_r", "foot_r"]]:
		var knee := _at(bones[0])
		var foot := _at(bones[1])
		_shell("metal", knee.lerp(foot, 0.14), knee.lerp(foot, 0.82), [Vector2(0.0, 0.082), Vector2(0.3, 0.084), Vector2(1.0, 0.062)], 1.1, 10)
		_shell("trim", knee.lerp(foot, 0.1), knee.lerp(foot, 0.17), [Vector2(0.0, 0.08), Vector2(0.5, 0.092), Vector2(1.0, 0.08)], 1.1, 10)
		_shell("trim", knee + Vector3(0, 0.0, -0.05), knee + Vector3(0, 0.02, -0.125), [Vector2(0.0, 0.066), Vector2(0.6, 0.05), Vector2(1.0, 0.0)], 1.0, 10)
		_hang(bones[0])


func _add_belt() -> void:
	var hip := _at("pelvis") + Vector3(0, 0.07, 0)
	_shell("cloth", hip + Vector3(0, -0.035, 0), hip + Vector3(0, 0.035, 0), [Vector2(0.0, 0.17), Vector2(0.5, 0.176), Vector2(1.0, 0.168)], 0.82)
	_gear("trim", hip + Vector3(0, 0, -0.15), 0.058)
	_gem(hip + Vector3(0, 0, -0.166), 0.02)
	_hang("pelvis")


## Pano da frente e o de trás, presos ao cinto.
func _add_tabard() -> void:
	var hip := _at("pelvis") + Vector3(0, 0.05, 0)
	for side: float in [-1.0, 1.0]:
		var top := hip + Vector3(0, 0, side * 0.15)
		var points := [top + Vector3(-0.07, 0, 0), top + Vector3(0.07, 0, 0), top + Vector3(0.085, -0.38, side * 0.06), top + Vector3(-0.085, -0.38, side * 0.06)]
		var tip := top + Vector3(0, -0.46, side * 0.07)
		MeshKit.quad(_on("cloth"), points[0], points[1], points[2], points[3], Color.WHITE)
		MeshKit.quad(_on("cloth"), points[3], points[2], points[1], points[0], Color.WHITE)
		MeshKit.triangle(_on("cloth"), points[3], points[2], tip, Color.WHITE)
		MeshKit.triangle(_on("cloth"), points[2], points[3], tip, Color.WHITE)
		for edge: Array in [[points[0], points[3]], [points[1], points[2]], [points[3], tip], [points[2], tip]]:
			MeshKit.tube(_on("trim"), [edge[0], edge[1]], [0.008, 0.008], 4)
	_hang("pelvis")


## Correias cruzadas no peito, com fivela.
func _add_straps() -> void:
	var wide := absf(_at("upperarm_l").x)
	for side: float in [-1.0, 1.0]:
		var points := PackedVector3Array()
		var radii := PackedFloat32Array()
		for i in 17:
			var angle := TAU * i / 16.0
			points.append(_torso(0.42 + sin(angle) * side * 0.42, 1.0) + Vector3(sin(angle) * wide * 0.8, 0, -cos(angle) * wide * 0.85))
			radii.append(0.018)
		MeshKit.tube(_on("cloth"), points, radii, 6)
	_gear("trim", _torso(0.42, 1.0, -wide * 0.95), 0.045)
	_gem(_torso(0.42, 1.0, -wide * 1.03), 0.018)
	_hang("spine_03")


func _add_pouches() -> void:
	var hip := _at("pelvis") + Vector3(0, 0.03, 0)
	for place: Vector3 in [Vector3(0.15, 0, -0.07), Vector3(-0.15, 0, -0.07), Vector3(0.13, 0, 0.1)]:
		var turn := Basis(Vector3.UP, atan2(-place.x, -place.z))
		MeshKit.box(_on("cloth"), Transform3D(turn, hip + place), Vector3(0.085, 0.1, 0.055), Color.WHITE)
		MeshKit.box(_on("trim"), Transform3D(turn, hip + place + turn * Vector3(0, 0.012, -0.03)), Vector3(0.03, 0.03, 0.012), Color.WHITE)
	_hang("pelvis")


## Mecanismo exposto no peito: três engrenagens e um tubo de vidro aceso.
func _add_gears() -> void:
	var front := -absf(_at("upperarm_l").x) - 0.02
	_gear("trim", _torso(0.62, 1.0, front) + Vector3(0.075, 0, 0.02), 0.055, Vector3(0, -0.35, 0))
	_gear("metal", _torso(0.44, 1.0, front) + Vector3(0.09, 0, 0.035), 0.036, Vector3(0, -0.4, 0))
	_gear("trim", _torso(0.66, 1.0, front) + Vector3(-0.085, 0, 0.03), 0.04, Vector3(0, 0.4, 0))
	MeshKit.tube(_on("gem"), [_torso(0.28, 1.0, front) + Vector3(-0.09, 0, 0.035), _torso(0.52, 1.0, front) + Vector3(-0.09, 0, 0.03)], [0.015, 0.015], 7)
	_hang("spine_03")


func _add_goggles() -> void:
	var head := _at("Head") + Vector3(0, 0.155, -0.01)
	_shell("cloth", head + Vector3(0, -0.012, 0), head + Vector3(0, 0.018, 0), [Vector2(0.0, 0.106), Vector2(1.0, 0.104)], 1.18)
	for side: float in [-1.0, 1.0]:
		var lens := head + Vector3(side * 0.042, 0.004, -0.115)
		_shell("trim", lens, lens + Vector3(side * 0.006, 0.004, -0.032), [Vector2(0.0, 0.036), Vector2(1.0, 0.034), Vector2(1.0, 0.024)], 1.0, 12)
		_shell("gem", lens + Vector3(0, 0, -0.022), lens + Vector3(side * 0.006, 0.004, -0.03), [Vector2(0.0, 0.026), Vector2(1.0, 0.0)], 1.0, 12)
	_hang("Head")


## Pequena caldeira nas costas, com dois canos.
func _add_boiler() -> void:
	var back := _torso(0.5, 1.0, 0.2)
	_shell("metal", back + Vector3(0, -0.14, 0), back + Vector3(0, 0.15, 0), [Vector2(0.0, 0.0), Vector2(0.05, 0.07), Vector2(0.8, 0.075), Vector2(1.0, 0.0)])
	for place: float in [-0.09, 0.08]:
		_shell("trim", back + Vector3(0, place - 0.012, 0), back + Vector3(0, place + 0.012, 0), [Vector2(0.0, 0.074), Vector2(0.5, 0.083), Vector2(1.0, 0.074)])
	for side: float in [-1.0, 1.0]:
		MeshKit.tube(_on("trim"), [back + Vector3(side * 0.06, 0.02, 0), back + Vector3(side * 0.12, 0.05, 0), back + Vector3(side * 0.12, 0.24, 0.02), back + Vector3(side * 0.13, 0.28, 0.04)], [0.017, 0.017, 0.017, 0.024], 7)
	_gem(back + Vector3(0, 0, 0.075), 0.03)
	_hang("spine_03")


## Joias que acompanham os ombros das vestes.
func _add_orbs() -> void:
	for bone: String in ["upperarm_l", "upperarm_r"]:
		var joint := _at(bone)
		var top := joint + Vector3(signf(joint.x) * 0.05, 0.19, 0)
		_gem(top, 0.034)
		_shell("trim", top + Vector3(0, -0.006, 0), top + Vector3(0, 0.006, 0), [Vector2(0.0, 0.052), Vector2(0.5, 0.058), Vector2(1.0, 0.052)], 1.0, 14)
		_hang("clavicle" + bone.right(2))


# --- Elmos -----------------------------------------------------------------------------------


## Centro da cabeça, na altura da testa.
func _brow() -> Vector3:
	return _at("Head") + Vector3(0, 0.125, 0.012)


func _add_helm() -> void:
	var brow := _brow() + Vector3(0, 0.03, 0)
	var top := brow + Vector3(0, 0.145, 0.004)
	_shell("metal", brow + Vector3(0, -0.02, 0), top, [Vector2(0.0, 0.158), Vector2(0.3, 0.157), Vector2(0.62, 0.134), Vector2(0.86, 0.082), Vector2(1.0, 0.0)], 1.1, 18)
	_shell("trim", brow + Vector3(0, -0.03, 0), brow + Vector3(0, 0.022, 0), [Vector2(0.0, 0.158), Vector2(0.2, 0.169), Vector2(0.8, 0.169), Vector2(1.0, 0.158)], 1.1, 18)
	# Nuca e faces: tudo menos a abertura do rosto.
	_shell("metal", brow + Vector3(0, -0.02, 0), brow + Vector3(0, -0.2, 0.014), [Vector2(0.0, 0.158), Vector2(0.6, 0.152), Vector2(1.0, 0.166)], 1.1, 16, Vector2(-PI - 0.72, 0.72))
	for side: float in [-1.0, 1.0]:
		var edge := Vector3(cos(0.72) * side, 0, -sin(0.72) * 1.1)
		MeshKit.tube(_on("trim"), [brow + Vector3(0, -0.02, 0) + edge * 0.16, brow + Vector3(0, -0.13, 0.008) + edge * 0.155, brow + Vector3(0, -0.2, 0.014) + edge * 0.168], [0.011, 0.01, 0.008], 6)
	# Protetor do nariz.
	var front := brow + Vector3(0, -0.01, -0.182)
	MeshKit.tube(_on("trim"), [front + Vector3(0, 0.05, 0.012), front + Vector3(0, 0, -0.004), front + Vector3(0, -0.075, -0.002)], [0.012, 0.016, 0.009], 6)
	_gem(front + Vector3(0, 0.024, -0.012), 0.02)
	_hang("Head")


## Crista de pano que vai da testa à nuca.
func _add_crest() -> void:
	var brow := _brow() + Vector3(0, 0.03, 0)
	var low: Array[Vector3] = []
	var high: Array[Vector3] = []
	for i in 9:
		var angle := lerpf(0.42, PI - 0.25, i / 8.0)
		var way := Vector3(0, sin(angle) * 0.92, -cos(angle) * 1.1)
		low.append(brow + way * 0.148)
		high.append(brow + way * (0.19 + sin(i / 8.0 * PI) * 0.045))
	for side: float in [-1.0, 1.0]:
		var gap := Vector3(side * 0.014, 0, 0)
		for i in 8:
			MeshKit.quad(_on("cloth"), low[i] + gap, low[i + 1] + gap, high[i + 1] + gap * 0.6, high[i] + gap * 0.6, Color.WHITE)
			MeshKit.quad(_on("cloth"), high[i] + gap * 0.6, high[i + 1] + gap * 0.6, low[i + 1] + gap, low[i] + gap, Color.WHITE)
	MeshKit.tube(_on("trim"), PackedVector3Array(low), PackedFloat32Array([0.016, 0.018, 0.018, 0.018, 0.018, 0.018, 0.018, 0.016, 0.012]), 6)
	_hang("Head")


func _add_horns() -> void:
	var brow := _brow() + Vector3(0, 0.06, 0)
	for side: float in [-1.0, 1.0]:
		var root := brow + Vector3(side * 0.145, 0.01, -0.03)
		MeshKit.tube(_on("trim"), [root, root + Vector3(side * 0.06, 0.02, -0.01), root + Vector3(side * 0.1, 0.09, -0.03), root + Vector3(side * 0.085, 0.18, -0.06)], [0.03, 0.026, 0.017, 0.001], 8)
		_shell("trim", root + Vector3(-side * 0.012, 0, 0), root + Vector3(side * 0.02, 0.004, 0), [Vector2(0.0, 0.04), Vector2(1.0, 0.032)], 1.0, 10)
	_hang("Head")


## Aro fino com a joia na testa e uma ponta de cada lado.
func _add_tiara() -> void:
	var brow := _brow() + Vector3(0, 0.022, 0.0)
	_shell("metal", brow + Vector3(0, -0.012, -0.006), brow + Vector3(0, 0.012, 0.006), [Vector2(0.0, 0.097), Vector2(0.5, 0.104), Vector2(1.0, 0.097)], 1.24, 20)
	var front := brow + Vector3(0, 0.004, -0.131)
	for side: float in [-1.0, 1.0]:
		MeshKit.tube(_on("trim"), [front + Vector3(side * 0.012, 0, 0), front + Vector3(side * 0.034, 0.034, 0.012), front + Vector3(side * 0.03, 0.066, 0.016)], [0.008, 0.007, 0.001], 6)
		MeshKit.tube(_on("trim"), [front + Vector3(side * 0.04, 0, 0.012), front + Vector3(side * 0.064, 0.024, 0.028), front + Vector3(side * 0.062, 0.045, 0.032)], [0.007, 0.006, 0.001], 6)
		_gem(brow + Vector3(side * 0.104, -0.02, 0.0), 0.014)
	_shell("trim", front + Vector3(0, 0.004, 0.008), front + Vector3(0, 0.004, -0.012), [Vector2(0.0, 0.026), Vector2(1.0, 0.021), Vector2(1.0, 0.0)], 1.0, 10)
	_gem(front + Vector3(0, 0.004, -0.012), 0.022)
	_hang("Head")


## Lua crescente acima da tiara.
func _add_crescent() -> void:
	var center := _brow() + Vector3(0, 0.125, -0.115)
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 13:
		var angle := lerpf(-PI - 0.75, 0.75, i / 12.0)
		points.append(center + Vector3(cos(angle), sin(angle), 0) * 0.062)
		radii.append(0.001 + sin(i / 12.0 * PI) * 0.014)
	MeshKit.tube(_on("trim"), points, radii, 7)
	_gem(center, 0.02)
	_hang("Head")


## Faixa de couro na testa com fivela; serve por cima do capuz ou do cabelo.
func _add_brow() -> void:
	var brow := _brow() + Vector3(0, 0.03, 0.006)
	var wide := 0.113 if _has_hood() else 0.099
	_shell("cloth", brow + Vector3(0, -0.02, -0.005), brow + Vector3(0, 0.02, 0.005), [Vector2(0.0, wide), Vector2(0.5, wide + 0.006), Vector2(1.0, wide - 0.003)], 1.2, 18)
	var front := brow + Vector3(0, 0, -(wide + 0.006) * 1.2)
	_gear("trim", front, 0.03)
	_gem(front + Vector3(0, 0, -0.01), 0.013)
	_hang("Head")


func _has_hood() -> bool:
	return not _character.skeleton.find_children("*Hood*", "MeshInstance3D", true, false).is_empty()


## Folhas de metal que saem da faixa para trás.
func _add_leaves() -> void:
	var brow := _brow() + Vector3(0, 0.035, 0)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var root := brow + Vector3(side * 0.114, i * 0.008, -0.05 + i * 0.045)
			var way := Vector3(side * (0.35 + i * 0.12), 0.75 - i * 0.16, 0.55 + i * 0.12).normalized()
			var across := way.cross(Vector3(side, 0, 0)).normalized() * 0.026
			var length := 0.13 - i * 0.012
			var tip := root + way * length
			var belly := root + way * length * 0.45 + Vector3(side * 0.012, 0, 0)
			for half: Vector3 in [across, -across]:
				MeshKit.triangle(_on("trim"), root, belly + half, tip, Color.WHITE)
				MeshKit.triangle(_on("trim"), tip, belly + half, root, Color.WHITE)
			MeshKit.tube(_on("gem"), [root, belly + Vector3(side * 0.004, 0, 0), tip], [0.004, 0.004, 0.001], 5)
	_hang("Head")


func _add_antlers() -> void:
	var brow := _brow() + Vector3(0, 0.05, 0.0)
	for side: float in [-1.0, 1.0]:
		var root := brow + Vector3(side * 0.095, 0, -0.03)
		var bend := root + Vector3(side * 0.07, 0.09, 0.03)
		var top := root + Vector3(side * 0.1, 0.22, 0.02)
		MeshKit.tube(_on("metal"), [root, bend, top], [0.017, 0.014, 0.002], 7)
		MeshKit.tube(_on("metal"), [bend, bend + Vector3(side * 0.03, 0.06, -0.06)], [0.012, 0.001], 6)
		MeshKit.tube(_on("metal"), [bend.lerp(top, 0.45), bend.lerp(top, 0.45) + Vector3(side * 0.055, 0.05, 0.03)], [0.01, 0.001], 6)
		_shell("trim", root + Vector3(-side * 0.008, -0.012, 0), root + Vector3(side * 0.008, 0.012, 0.002), [Vector2(0.0, 0.024), Vector2(1.0, 0.021)], 1.0, 9)
		_gem(bend + Vector3(side * 0.004, -0.004, -0.014), 0.012)
	_hang("Head")


## Meio elmo rebitado, com um cano de escape.
func _add_cap() -> void:
	var brow := _brow() + Vector3(0, 0.045, 0.004)
	_shell("metal", brow, brow + Vector3(0, 0.125, 0.0), [Vector2(0.0, 0.127), Vector2(0.4, 0.122), Vector2(0.78, 0.082), Vector2(1.0, 0.0)], 1.14, 16)
	_shell("trim", brow + Vector3(0, -0.008, 0), brow + Vector3(0, 0.022, 0), [Vector2(0.0, 0.127), Vector2(0.5, 0.138), Vector2(1.0, 0.127)], 1.14, 16)
	for i in 10:
		var angle := TAU * i / 10.0
		_gem_like("trim", brow + Vector3(cos(angle) * 0.139, 0.007, sin(angle) * 0.158), 0.009)
	var pipe := brow + Vector3(-0.1, 0.05, 0.06)
	MeshKit.tube(_on("trim"), [pipe, pipe + Vector3(-0.04, 0.02, 0.01), pipe + Vector3(-0.045, 0.11, 0.015), pipe + Vector3(-0.045, 0.13, 0.015)], [0.016, 0.016, 0.016, 0.023], 8)
	_hang("Head")


func _gem_like(look: String, at: Vector3, size: float) -> void:
	MeshKit.lathe(_on(look), [Vector2(0.0, -size), Vector2(size, 0.0), Vector2(0.0, size)], 6, Color.WHITE, at)


# --- Mãos, coxas e pés -----------------------------------------------------------------------


## Placas no dorso da mão e nos nós dos dedos.
func _add_gauntlets() -> void:
	for end: String in ["_l", "_r"]:
		var wrist := _at("hand" + end)
		var knuckles := _at("middle_01" + end)
		var along := (knuckles - wrist).normalized()
		# Na pose de descanso a palma olha para baixo.
		_shell("metal", wrist - along * 0.012, knuckles + along * 0.004, [Vector2(0.0, 0.043), Vector2(0.5, 0.05), Vector2(1.0, 0.046)], 1.0, 8, _upper_arc(along))
		_shell("trim", knuckles - along * 0.006, knuckles + along * 0.02, [Vector2(0.0, 0.046), Vector2(0.5, 0.051), Vector2(1.0, 0.04)], 1.0, 8, _upper_arc(along))
		_gem(wrist.lerp(knuckles, 0.45) + Vector3(0, 0.05, 0), 0.013)
		_hang("hand" + end)


## A fatia de cima de uma casca deitada ao longo do braço.
func _upper_arc(along: Vector3) -> Vector2:
	var side := along.cross(Vector3.FORWARD).normalized()
	return Vector2(-PI * 0.42, PI * 0.42) if side.y > 0.0 else Vector2(PI * 0.58, PI * 1.42)


func _add_hand_jewels() -> void:
	for end: String in ["_l", "_r"]:
		var wrist := _at("hand" + end)
		var knuckles := _at("middle_01" + end)
		var middle := wrist.lerp(knuckles, 0.5) + Vector3(0, 0.03, 0)
		for z: float in [-0.024, 0.024]:
			MeshKit.tube(_on("trim"), [wrist + Vector3(0, 0.03, z * 0.7), middle, knuckles + Vector3(0, 0.02, z)], [0.005, 0.006, 0.004], 5)
		_shell("trim", middle + Vector3(0, -0.006, 0), middle + Vector3(0, 0.006, 0), [Vector2(0.0, 0.02), Vector2(0.5, 0.023), Vector2(1.0, 0.018)], 1.0, 10)
		_gem(middle + Vector3(0, 0.009, 0), 0.015)
		_hang("hand" + end)


## Faixas de couro no antebraço, das luvas de viajante.
func _add_wraps() -> void:
	for bones: Array in [["lowerarm_l", "hand_l"], ["lowerarm_r", "hand_r"]]:
		var from := _at(bones[0]).lerp(_at(bones[1]), 0.3)
		var to := _at(bones[0]).lerp(_at(bones[1]), 0.92)
		_shell("cloth", from, to, [Vector2(0.0, 0.068), Vector2(1.0, 0.052)], 1.0, 10)
		for place: float in [0.15, 0.5, 0.85]:
			_shell("metal", from.lerp(to, place - 0.06), from.lerp(to, place + 0.06), [Vector2(0.0, 0.062), Vector2(0.5, 0.074 - place * 0.014), Vector2(1.0, 0.06)], 1.0, 10)
		_hang(bones[0])


## O osso da coxa passa por trás do meio da perna.
const THIGH_SHIFT := Vector3(0, 0, -0.012)
const KNEE_SHIFT := Vector3(0, 0, -0.034)


func _add_cuisses() -> void:
	for bones: Array in [["thigh_l", "calf_l"], ["thigh_r", "calf_r"]]:
		var hip := _at(bones[0]) + THIGH_SHIFT
		var knee := _at(bones[1]) + KNEE_SHIFT
		# Só a frente e o lado de fora, para as pernas não se cortarem ao andar.
		var arc := Vector2(-0.55, 2.3) if hip.x > 0.0 else Vector2(PI - 2.3, PI + 0.55)
		_shell("metal", hip.lerp(knee, 0.1), hip.lerp(knee, 0.5), [Vector2(0.0, 0.122), Vector2(0.5, 0.123), Vector2(1.0, 0.116)], 1.02, 10, arc)
		_shell("metal", hip.lerp(knee, 0.42), hip.lerp(knee, 0.84), [Vector2(0.0, 0.116), Vector2(0.5, 0.115), Vector2(1.0, 0.104)], 1.02, 10, arc)
		for place: float in [0.1, 0.48, 0.83]:
			var reach := 0.13 - place * 0.024
			_shell("trim", hip.lerp(knee, place - 0.015), hip.lerp(knee, place + 0.022), [Vector2(0.0, reach - 0.006), Vector2(0.5, reach + 0.003), Vector2(1.0, reach - 0.006)], 1.02, 10, arc)
		_hang(bones[0])


## Tiras nas coxas, das vestes e dos sobretudos.
func _add_leg_bands() -> void:
	for bones: Array in [["thigh_l", "calf_l"], ["thigh_r", "calf_r"]]:
		var hip := _at(bones[0]) + THIGH_SHIFT
		var knee := _at(bones[1]) + KNEE_SHIFT
		for place: float in [0.42, 0.62]:
			var center := hip.lerp(knee, place)
			_shell("cloth", center + Vector3(0, 0.018, 0), center + Vector3(0, -0.018, 0), [Vector2(0.0, 0.121 - place * 0.03), Vector2(0.5, 0.127 - place * 0.03), Vector2(1.0, 0.119 - place * 0.03)], 1.04, 14)
			_gem_like("trim", center + Vector3(signf(hip.x) * 0.092, 0, -0.068), 0.016)
		_gem(hip.lerp(knee, 0.52) + Vector3(signf(hip.x) * 0.062, 0, -0.1), 0.017)
		_hang(bones[0])


## Placas articuladas sobre o pé.
func _add_sabatons() -> void:
	for end: String in ["_l", "_r"]:
		var ankle := _at("foot" + end)
		var ball := _at("ball" + end)
		var from := ankle + Vector3(0, 0.012, -0.012)
		var to := Vector3(ball.x, ball.y + 0.018, ball.z)
		for i in 2:
			_shell("metal", from.lerp(to, i * 0.44), from.lerp(to, i * 0.44 + 0.56), [Vector2(0.0, 0.062 - i * 0.002), Vector2(0.5, 0.066 - i * 0.004), Vector2(1.0, 0.058 - i * 0.004)], 1.0, 9, Vector2(-0.1, PI + 0.1))
		_hang("foot" + end)
		_shell("trim", to + Vector3(0, 0, 0.012), to + Vector3(0, -0.012, -0.092), [Vector2(0.0, 0.056), Vector2(0.5, 0.055), Vector2(0.85, 0.036), Vector2(1.0, 0.0)], 0.85, 9, Vector2(-0.1, PI + 0.1))
		_hang("ball" + end)


## Boca dobrada da bota, com uma fivela.
func _add_cuffs() -> void:
	for bones: Array in [["calf_l", "foot_l"], ["calf_r", "foot_r"]]:
		var knee := _at(bones[0])
		var foot := _at(bones[1])
		_shell("cloth", knee.lerp(foot, 0.1), knee.lerp(foot, 0.3), [Vector2(0.0, 0.086), Vector2(0.6, 0.083), Vector2(1.0, 0.076)], 1.12, 12)
		_shell("trim", knee.lerp(foot, 0.085), knee.lerp(foot, 0.12), [Vector2(0.0, 0.084), Vector2(0.5, 0.091), Vector2(1.0, 0.084)], 1.12, 12)
		for place: float in [0.45, 0.66]:
			_shell("metal", knee.lerp(foot, place), knee.lerp(foot, place + 0.05), [Vector2(0.0, 0.074 - place * 0.02), Vector2(0.5, 0.081 - place * 0.02), Vector2(1.0, 0.073 - place * 0.02)], 1.12, 12)
		_gem_like("trim", knee.lerp(foot, 0.475) + Vector3(signf(knee.x) * 0.04, 0, -0.07), 0.014)
		_gem(knee.lerp(foot, 0.2) + Vector3(0, 0, -0.1), 0.016)
		_hang(bones[0])


# --- Itens únicos ----------------------------------------------------------------------------


## Lâmina fina de três pontas, vista dos dois lados.
func _blade(look: String, a: Vector3, b: Vector3, c: Vector3) -> void:
	MeshKit.triangle(_on(look), a, b, c, Color.WHITE)
	MeshKit.triangle(_on(look), c, b, a, Color.WHITE)


## Pás de turbina em volta do antebraço.
func _add_blades() -> void:
	for bones: Array in [["lowerarm_l", "hand_l"], ["lowerarm_r", "hand_r"]]:
		var from := _at(bones[0]).lerp(_at(bones[1]), 0.24)
		var to := _at(bones[0]).lerp(_at(bones[1]), 0.8)
		var along := (to - from).normalized()
		var side := along.cross(Vector3.FORWARD).normalized()
		var front := side.cross(along)
		for i in 6:
			var root := side.rotated(along, TAU * i / 6.0)
			var next := side.rotated(along, TAU * i / 6.0 + 0.95)
			# Pá curva: nasce no punho, abre no meio e termina em ponta perto do cotovelo.
			_blade("trim", to + root * 0.056, to.lerp(from, 0.45) + root.slerp(next, 0.35) * 0.07, to.lerp(from, 0.55) + next * 0.125)
			_blade("metal", to.lerp(from, 0.45) + root.slerp(next, 0.35) * 0.07, to.lerp(from, 0.55) + next * 0.125, to.lerp(from, 1.25) + next.rotated(along, 0.55) * 0.165)
			_gem(to.lerp(from, 0.55) + next * 0.125, 0.012)
		_gem(from.lerp(to, 0.5) + front * 0.02 + Vector3.UP * 0.078, 0.022)
		_hang(bones[0])


## Ímã em ferradura na frente de cada canela, com as pontas acesas.
func _add_magnets() -> void:
	for bones: Array in [["calf_l", "foot_l"], ["calf_r", "foot_r"]]:
		var center := _at(bones[0]).lerp(_at(bones[1]), 0.46) + Vector3(0, 0, -0.115)
		var points := PackedVector3Array()
		var radii := PackedFloat32Array()
		for i in 11:
			var angle := lerpf(-PI, 0.0, i / 10.0)
			points.append(center + Vector3(cos(angle) * 0.062, sin(angle) * 0.075, 0))
			radii.append(0.02)
		MeshKit.tube(_on("trim"), points, radii, 8)
		for side: float in [-1.0, 1.0]:
			MeshKit.tube(_on("trim"), [center + Vector3(side * 0.062, 0, 0), center + Vector3(side * 0.062, 0.05, 0)], [0.02, 0.02], 8)
			MeshKit.tube(_on("gem"), [center + Vector3(side * 0.062, 0.05, 0), center + Vector3(side * 0.062, 0.085, 0)], [0.021, 0.021], 8)
			_gem(center + Vector3(side * 0.062, 0.085, 0), 0.02)
		_hang(bones[0])


## Espinhos em brasa nos ombros e nas costas.
func _add_thorns() -> void:
	for bone: String in ["upperarm_l", "upperarm_r"]:
		var joint := _at(bone)
		var side := signf(joint.x)
		for i in 5:
			var turn := lerpf(-0.9, 0.9, i / 4.0)
			var way := Vector3(side * 0.62, 0.8 - absf(turn) * 0.25, turn).normalized()
			var root := joint + Vector3(side * 0.02, 0.05, 0) + way * 0.09
			MeshKit.tube(_on("trim"), [root, root + way * 0.07], [0.027, 0.02], 7)
			MeshKit.tube(_on("gem"), [root + way * 0.065, root + way * (0.19 - absf(turn) * 0.04)], [0.018, 0.001], 6)
		_hang("clavicle" + bone.right(2))
	for i in 4:
		var root := _torso(0.12 + i * 0.27, 1.0, absf(_at("upperarm_l").x) * 0.8)
		MeshKit.tube(_on("trim"), [root, root + Vector3(0, 0.03, 0.06)], [0.03, 0.02], 7)
		MeshKit.tube(_on("gem"), [root + Vector3(0, 0.028, 0.056), root + Vector3(0, 0.09, 0.15)], [0.018, 0.001], 6)
	_hang("spine_03")


## Aro de estrelas que paira sobre a cabeça.
func _add_stars() -> void:
	var center := _brow() + Vector3(0, 0.2, 0.02)
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 25:
		points.append(center + Vector3(cos(TAU * i / 24.0) * 0.15, sin(TAU * i / 12.0) * 0.012, sin(TAU * i / 24.0) * 0.16))
		radii.append(0.006)
	MeshKit.tube(_on("trim"), points, radii, 5)
	for i in 8:
		var at := center + Vector3(cos(TAU * i / 8.0) * 0.15, 0.0, sin(TAU * i / 8.0) * 0.16)
		var size := 0.032 if i % 2 == 0 else 0.02
		for way: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
			MeshKit.tube(_on("gem"), [at, at + way * size * (1.5 if way.y != 0.0 else 0.9)], [size * 0.32, 0.0005], 4)
	_hang("Head")


## Asas pequenas nos tornozelos.
func _add_wings() -> void:
	for bones: Array in [["calf_l", "foot_l"], ["calf_r", "foot_r"]]:
		var ankle := _at(bones[0]).lerp(_at(bones[1]), 0.72)
		var side := signf(ankle.x)
		var root := ankle + Vector3(side * 0.07, 0, 0.01)
		for i in 4:
			var way := Vector3(side * (0.55 - i * 0.05), 0.75 - i * 0.28, 0.75).normalized()
			var across := way.cross(Vector3(side, 0, 0)).normalized()
			var length := 0.2 - i * 0.03
			_blade("trim" if i % 2 == 0 else "gem", root + across * 0.022, root + way * length, root - across * 0.022 + way * length * 0.3)
		_gem(root, 0.022)
		_hang(bones[0])


## Lâmina em "V" ao longo do antebraço, como um bumerangue.
func _add_arrowheads() -> void:
	for bones: Array in [["lowerarm_l", "hand_l"], ["lowerarm_r", "hand_r"]]:
		var elbow := _at(bones[0]).lerp(_at(bones[1]), 0.1)
		var wrist := _at(bones[0]).lerp(_at(bones[1]), 0.9)
		var along := (wrist - elbow).normalized()
		var top := elbow.lerp(wrist, 0.45) + Vector3.UP * 0.085
		for z: float in [-1.0, 1.0]:
			var end := top - along * 0.14 + Vector3(0, 0.02, z * 0.13)
			_blade("trim", top + along * 0.13, end, top + along * 0.02)
			_blade("metal", top + along * 0.02, end, top + along * 0.13 + Vector3.DOWN * 0.02)
			MeshKit.tube(_on("gem"), [top + along * 0.13, end], [0.006, 0.002], 5)
		_gem(top + along * 0.05, 0.022)
		_hang(bones[0])


## Raízes com espinhos acesos subindo pelas coxas.
func _add_vines() -> void:
	for bones: Array in [["thigh_l", "calf_l"], ["thigh_r", "calf_r"]]:
		var hip := _at(bones[0]) + THIGH_SHIFT
		var knee := _at(bones[1]) + KNEE_SHIFT
		for start: float in [0.0, PI]:
			var points := PackedVector3Array()
			var radii := PackedFloat32Array()
			for i in 15:
				var part := i / 14.0
				var angle := start + part * TAU * 1.15
				var reach := lerpf(0.146, 0.12, part)
				points.append(hip.lerp(knee, 0.12 + part * 0.78) + Vector3(cos(angle), 0, sin(angle)) * reach)
				radii.append(lerpf(0.026, 0.01, part))
				if i % 3 == 1:
					var out := Vector3(cos(angle), 0.5, sin(angle)).normalized()
					MeshKit.tube(_on("gem"), [points[i], points[i] + out * 0.085], [0.018, 0.001], 5)
			MeshKit.tube(_on("trim" if start == 0.0 else "cloth"), points, radii, 6)
		_hang(bones[0])


## Segundo par de lentes, levantado sobre a testa.
func _add_twin_lenses() -> void:
	var head := _at("Head") + Vector3(0, 0.215, -0.004)
	for side: float in [-1.0, 1.0]:
		var lens := head + Vector3(side * 0.048, 0.0, -0.118)
		var way := Vector3(side * 0.012, 0.016, -0.034)
		_shell("metal", lens, lens + way, [Vector2(0.0, 0.044), Vector2(0.6, 0.044), Vector2(1.0, 0.038), Vector2(1.0, 0.028)], 1.0, 14)
		_shell("gem", lens + way * 0.7, lens + way * 0.95, [Vector2(0.0, 0.03), Vector2(1.0, 0.0)], 1.0, 14)
		_gear("trim", lens + Vector3(side * 0.052, 0.005, 0.02), 0.026, Vector3(0, side * 0.9, 0))
		MeshKit.tube(_on("trim"), [lens + Vector3(side * 0.02, -0.02, 0), head + Vector3(side * 0.05, -0.062, -0.12)], [0.008, 0.008], 6)
	_hang("Head")


## Molas em volta da canela e uma chave de corda do lado de fora.
func _add_springs() -> void:
	for bones: Array in [["calf_l", "foot_l"], ["calf_r", "foot_r"]]:
		var from := _at(bones[0]).lerp(_at(bones[1]), 0.34)
		var to := _at(bones[0]).lerp(_at(bones[1]), 0.86)
		var points := PackedVector3Array()
		var radii := PackedFloat32Array()
		for i in 49:
			var angle := TAU * i / 12.0
			points.append(from.lerp(to, i / 48.0) + Vector3(cos(angle), 0, sin(angle)) * 0.092)
			radii.append(0.009)
		MeshKit.tube(_on("trim"), points, radii, 5)
		var side := signf(from.x)
		var key := from.lerp(to, 0.25) + Vector3(side * 0.09, 0, 0.0)
		MeshKit.tube(_on("metal"), [key, key + Vector3(side * 0.05, 0, 0)], [0.012, 0.012], 7)
		for z: float in [-1.0, 1.0]:
			_shell("metal", key + Vector3(side * 0.05, 0, z * 0.03), key + Vector3(side * 0.064, 0, z * 0.03), [Vector2(0.0, 0.0), Vector2(0.0, 0.032), Vector2(1.0, 0.032), Vector2(1.0, 0.0)], 1.0, 10)
		_gem(key + Vector3(side * 0.062, 0, 0), 0.018)
		_hang(bones[0])
