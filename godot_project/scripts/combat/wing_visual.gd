class_name WingVisual
extends Node3D
## Asas nas costas do herói, montadas por código: um modelo por item, com o brilho do refino.
## Cada asa é uma lista de penas; o lado direito é o espelho do esquerdo.

const SHADER := preload("res://assets/shaders/wings.gdshader")
const BONE := "spine_03"
## Tamanho nas costas do herói. O desenho das penas é maior, para a foto do ícone.
const WORN_SIZE := 0.62

## Camadas de penas: [quantas, ângulo inicial, ângulo final, comprimento inicial, comprimento final, largura, cor da raiz, cor da ponta, brilho, recuo].
## Ângulos em graus a partir da horizontal; positivos apontam para cima.
const STYLES := {
	"wing_brass_glider": {"metallic": 0.55, "gear": Color("#c98a35"), "layers": [
		[6, 62.0, -48.0, 1.15, 0.72, 0.17, Color("#6b431c"), Color("#e2a548"), 0.0, 0.0],
		[5, 52.0, -40.0, 0.62, 0.42, 0.15, Color("#3f3a3c"), Color("#8b7f78"), 0.0, 0.035]]},
	"wing_valkyrie_ember": {"metallic": 0.0, "layers": [
		[9, 74.0, -58.0, 1.6, 0.85, 0.2, Color("#7a1c12"), Color("#ff7a24"), 0.7, 0.0],
		[7, 64.0, -46.0, 0.95, 0.55, 0.18, Color("#c23a16"), Color("#ffc65c"), 1.1, 0.035]]},
	"wing_astral_seraph": {"metallic": 0.0, "layers": [
		[7, 76.0, 12.0, 1.6, 1.15, 0.22, Color("#d9d2f2"), Color("#ffffff"), 0.35, 0.0],
		[6, -4.0, -66.0, 1.05, 0.75, 0.2, Color("#9a84e0"), Color("#d6c8ff"), 0.6, 0.0],
		[6, 62.0, -30.0, 0.7, 0.5, 0.17, Color("#ffe48a"), Color("#fff6d8"), 0.5, 0.035]]},
	"wing_emerald_gale": {"metallic": 0.0, "layers": [
		[4, 66.0, 22.0, 1.6, 1.25, 0.36, Color("#1f7a4c"), Color("#7df0ae"), 0.45, 0.0],
		[3, -8.0, -52.0, 1.05, 0.8, 0.32, Color("#17603b"), Color("#55d98a"), 0.45, 0.03]]},
	"wing_clockwork_dawn": {"metallic": 0.6, "gear": Color("#7fe3ff"), "layers": [
		[8, 72.0, -52.0, 1.5, 0.9, 0.17, Color("#7a5420"), Color("#f3d58a"), 0.1, 0.0],
		[7, 62.0, -42.0, 0.85, 0.5, 0.12, Color("#2b7f95"), Color("#7fe3ff"), 0.9, 0.035]]},
}

var item_id := ""

var _player: Player
var _material := ShaderMaterial.new()
var _sides: Array[Node3D] = []
var _gears: Array[Node3D] = []
var _open := 0.0
var _time := 0.0


## Prende as asas às costas do personagem. Chame com o modelo já pronto.
func setup(player: Player) -> void:
	_player = player
	# O herói só tem os atalhos prontos depois do combate, que chama esta função.
	setup_on(player.get_node("Model"))


## Também serve aos bonecos dos menus, que não têm jogador.
func setup_on(model: Node3D) -> void:
	name = "Wings"
	_material.shader = SHADER
	var character: CharacterModel = model.get_node("Character")
	var skeleton := character.skeleton
	character.attach_to_bone(self, BONE)
	# Os eixos do osso são os do esqueleto; aqui as asas voltam para os eixos do herói, que olha para -Z.
	var bone := skeleton.global_transform * skeleton.get_bone_global_rest(skeleton.find_bone(BONE))
	var back := model.global_transform * Transform3D(Basis.from_scale(Vector3.ONE * WORN_SIZE), Vector3(0.0, 1.36, 0.17))
	transform = bone.affine_inverse() * back


## Sem personagem, para a foto do ícone: já abertas.
func setup_alone() -> void:
	_material.shader = SHADER
	_open = 1.0


func show_item(item: Dictionary) -> void:
	visible = not item.is_empty()
	set_process(visible)
	if item.is_empty():
		return
	if item_id != item["item_id"]:
		item_id = item["item_id"]
		_build(STYLES[item_id])
	var look := WeaponVisual.tier(int(item["level"]))
	_material.set_shader_parameter("upgrade_glow_color", look["color"])
	_material.set_shader_parameter("upgrade_glow_intensity", look["glow"])
	_material.set_shader_parameter("upgrade_prismatic", look["prismatic"])


## Parado, as asas ficam recolhidas e respiram; correndo abrem um pouco e no dash batem.
func _process(delta: float) -> void:
	var speed := Vector2(_player.velocity.x, _player.velocity.z).length() if _player != null else 0.0
	var target := 0.55 if _player == null else 1.0 if _player.is_invulnerable or not _player.is_on_floor() else 0.5 if speed > 0.5 else 0.12
	_open = lerpf(_open, target, 1.0 - exp(-7.0 * delta))
	_time += delta * lerpf(1.6, 9.0, _open)
	var fold := lerpf(0.95, 0.12, _open) + sin(_time) * lerpf(0.05, 0.16, _open)
	for i in 2:
		_sides[i].rotation.y = -fold if i == 0 else fold
	for gear in _gears:
		gear.rotate_object_local(Vector3.BACK, delta * lerpf(0.6, 4.0, _open))


func _build(style: Dictionary) -> void:
	for child in get_children():
		child.free()
	_sides.clear()
	_gears.clear()
	_material.set_shader_parameter("metallic", style["metallic"])
	for side: float in [1.0, -1.0]:
		var pivot := Node3D.new()
		pivot.position.x = side * 0.07
		add_child(pivot)
		_sides.append(pivot)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for layer: Array in style["layers"]:
			_add_layer(tool, layer, side)
		var wing := MeshInstance3D.new()
		wing.mesh = tool.commit()
		wing.material_override = _material
		pivot.add_child(wing)
		if style.has("gear"):
			var gear := MeshInstance3D.new()
			gear.mesh = Steampunk.gear_mesh(0.17, 9, 0.06)
			gear.material_override = Steampunk.metal_material(style["gear"])
			gear.position = Vector3(side * 0.12, 0.05, 0.06)
			pivot.add_child(gear)
			_gears.append(gear)


## As penas saem do braço da asa, que sobe e se afasta do corpo.
func _add_layer(tool: SurfaceTool, layer: Array, side: float) -> void:
	var count: int = layer[0]
	for i in count:
		var part := i / float(count - 1)
		var angle := deg_to_rad(lerpf(layer[1], layer[2], part))
		var length := lerpf(layer[3], layer[4], part)
		var root := Vector3(lerpf(0.34, 0.03, part), lerpf(0.24, -0.1, part), layer[9] + i * 0.004)
		var along := Vector3(cos(angle), sin(angle), 0.0)
		_add_feather(tool, root, along, length, layer[5], layer[6], layer[7], layer[8], side)


## Pena curvada para trás, com a ponta afinada.
func _add_feather(tool: SurfaceTool, root: Vector3, along: Vector3, length: float, width: float, from: Color, to: Color, shine: float, side: float) -> void:
	const PROFILE: PackedFloat32Array = [0.45, 0.95, 1.0, 0.72, 0.0]
	var across := Vector3(-along.y, along.x, 0.0)
	var rows: Array[PackedVector3Array] = []
	var colors: PackedColorArray = []
	for i in PROFILE.size():
		var part := i / float(PROFILE.size() - 1)
		var center := root + along * length * part + Vector3(0.0, -0.1 * length * part * part, 0.2 * length * part * part)
		var half := across * width * 0.5 * PROFILE[i]
		# A nervura do meio fica mais alta e faz a pena pegar luz dos dois lados.
		rows.append(PackedVector3Array([center - half, center + Vector3(0, 0, 0.025), center + half]))
		var color := from.lerp(to, part)
		color.a = shine * part
		colors.append(color)
	for i in rows.size() - 1:
		for half in 2:
			var quad := [rows[i][half], rows[i][half + 1], rows[i + 1][half + 1], rows[i + 1][half]]
			var normal: Vector3 = (quad[1] - quad[0]).cross(quad[2] - quad[0]).normalized()
			if normal.z < 0.0:
				normal = -normal
			for corner: int in [0, 1, 2, 0, 2, 3]:
				var tone := colors[i] if corner < 2 else colors[i + 1]
				# A metade de baixo é mais escura, para as penas se separarem.
				tool.set_color(Color(tone.r, tone.g, tone.b, tone.a) if half == 1 else Color(tone.r * 0.72, tone.g * 0.72, tone.b * 0.72, tone.a))
				tool.set_normal(Vector3(normal.x * side, normal.y, normal.z))
				tool.add_vertex(Vector3(quad[corner].x * side, quad[corner].y, quad[corner].z))
