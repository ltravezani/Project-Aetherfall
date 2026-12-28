class_name MoonMirrors
extends Node3D
## Torre das Luas: um fio de luar entra pela janela e cada espelho o manda para onde está virado. Girar os três até a
## luz cair no selo do meio.

signal solved

const HEIGHT := 1.75
const STEPS := 8
const WINDOW := Vector2(-12, -17.6)
const PLACES: Array[Vector2] = [Vector2(-12, -6), Vector2(12, -6), Vector2(12, 12)]
## Oitavos de volta: 0 olha para o sul, 2 para o leste, 4 para o norte.
const START: Array[int] = [0, 5, 3]
const ANSWER: Array[int] = [2, 0, 5]
const REACH := 20.0
const LIGHT := Color("#cfe0ff")

var is_solved := false
var facing: Array[int] = []
var mirrors: Array[CryptObject] = []

var _faces: Array[Node3D] = []
var _beams: Array[MeshInstance3D] = []


func _ready() -> void:
	facing.assign(ANSWER if is_solved else START)
	for i in PLACES.size():
		_add_mirror(i)
	for i in PLACES.size() + 1:
		var beam := MeshInstance3D.new()
		beam.mesh = _beam_mesh()
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)
		_beams.append(beam)
	trace()


static func _beam_mesh() -> Mesh:
	var shelf := MeshKit.shelf("moon_beam")
	if shelf.is_empty():
		var tool := MeshKit.begin()
		MeshKit.box(tool, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.5)), Vector3(0.1, 0.1, 1.0), Color(1, 1, 1, 0.95))
		MeshKit.box(tool, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.5)), Vector3(0.34, 0.34, 1.0), Color(0.6, 0.75, 1.0, 0.25))
		var look := StandardMaterial3D.new()
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		look.vertex_color_use_as_albedo = true
		look.albedo_color = LIGHT
		tool.set_material(look)
		shelf["mesh"] = tool.commit()
	return shelf["mesh"]


func _add_mirror(index: int) -> void:
	var at := Vector3(PLACES[index].x, 0, PLACES[index].y)
	var mirror := CryptObject.create("moon_mirror_%d" % (index + 1), "girar o espelho", at, Vector3(1.5, 2.0, 1.5))
	add_child(mirror)
	mirrors.append(mirror)
	var stone := MeshKit.begin()
	MeshKit.lathe(stone, [Vector2(0.95, 0.0), Vector2(0.95, 0.16), Vector2(0.6, 0.3), Vector2(0.34, 0.6), Vector2(0.3, 0.8), Vector2(0.46, 0.92), Vector2(0.0, 0.96)], 12)
	MeshKit.instance(mirror, stone, ElfKit.stone())
	var face := Node3D.new()
	face.position.y = HEIGHT
	face.rotation.y = facing[index] * TAU / STEPS
	mirror.add_child(face)
	_faces.append(face)
	var silver := MeshKit.begin()
	MeshKit.plate(silver, ElfKit.crescent(1.02, 0.86), 0.16, 0.04)
	MeshKit.hoop(silver, Vector3.ZERO, 0.76, 0.06)
	for side: float in [-1.0, 1.0]:
		ElfKit.blade(silver, Vector3(side * 0.5, -0.85, 0), Vector3(side * 0.7, 0.6, 0).normalized(), Vector3.BACK, 0.7, 0.24)
	# Uma seta curta mostra para onde o luar vai sair.
	MeshKit.crystal(silver, Vector3(0, -0.84, 0.2), Vector3.BACK, 0.75, 0.09, Color.WHITE)
	MeshKit.instance(face, silver, ElfKit.silver())
	var glass := MeshKit.begin()
	var disc := PackedVector2Array()
	for k in 20:
		disc.append(Vector2.from_angle(TAU * k / 20.0) * 0.74)
	MeshKit.plate(glass, disc, 0.06, 0.02)
	MeshKit.instance(face, glass, MeshKit.matte(Color("#8fb0e6"), 0.55))
	mirror.used.connect(turn.bind(index))
	mirror.set_usable(not is_solved)


## Um oitavo de volta por toque.
func turn(index: int) -> void:
	if is_solved:
		return
	facing[index] = (facing[index] + 1) % STEPS
	Sfx.play("harp_note", mirrors[index], -6.0, 0.05)
	var face := _faces[index]
	var tween := face.create_tween()
	tween.tween_property(face, "rotation:y", face.rotation.y + TAU / STEPS, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	trace()


static func way_of(step: int) -> Vector2:
	return Vector2(sin(step * TAU / STEPS), cos(step * TAU / STEPS))


## Segue a luz de espelho em espelho. Chegar ao meio da sala resolve.
func trace() -> void:
	var from := WINDOW
	var way := Vector2(0, 1)
	var lit: Array[int] = []
	var used := 0
	while used < _beams.size():
		var hit := -2
		var nearest := REACH * 2.0
		for i in PLACES.size() + 1:
			var target := PLACES[i] if i < PLACES.size() else Vector2.ZERO
			var along := (target - from).dot(way)
			if along > 0.5 and along < nearest and absf((target - from).cross(way)) < 0.9 and not i in lit:
				nearest = along
				hit = i
		var to := from + way * nearest
		if hit == -2:
			# Até a parede redonda da torre.
			var middle := -from.dot(way)
			to = from + way * maxf(0.5, middle + sqrt(maxf(0.0, REACH * REACH - from.cross(way) ** 2)))
		_stretch(_beams[used], from, to)
		used += 1
		if hit == PLACES.size():
			_solve()
			break
		if hit == -2:
			break
		lit.append(hit)
		from = PLACES[hit]
		way = way_of(facing[hit])
	for i in range(used, _beams.size()):
		_beams[i].hide()


func _stretch(beam: MeshInstance3D, from: Vector2, to: Vector2) -> void:
	beam.show()
	beam.position = Vector3(from.x, HEIGHT, from.y)
	beam.rotation.y = atan2(to.x - from.x, to.y - from.y)
	beam.scale = Vector3(1, 1, from.distance_to(to))


func _solve() -> void:
	if is_solved:
		return
	is_solved = true
	for mirror in mirrors:
		mirror.set_usable(false)
	solved.emit()
