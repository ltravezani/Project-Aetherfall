class_name AegisVisual
extends Node3D
## Égide de Fúria: placas de latão que se fecham em volta do herói, com a bolha por dentro.

const PLATES := 7
const REACH := 1.18
const FAR := 2.5

var _bubble: MeshInstance3D
var _look := ShaderMaterial.new()
var _ring := Node3D.new()
var _plates: Array[Node3D] = []
var _hit_age := 9.0
var _left := 0.0
var _closing: Tween


func _ready() -> void:
	name = "Aegis"
	position.y = 0.95
	_look.shader = preload("res://assets/shaders/shield_bubble.gdshader")
	var sphere := SphereMesh.new()
	sphere.radius = 1.15
	sphere.height = 2.3
	sphere.radial_segments = 24
	sphere.rings = 12
	sphere.material = _look
	_bubble = MeshInstance3D.new()
	_bubble.mesh = sphere
	_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bubble)
	add_child(_ring)
	var plate := _plate_mesh()
	for i in PLATES:
		var arm := Node3D.new()
		arm.rotation.y = TAU * i / PLATES
		_ring.add_child(arm)
		var node := MeshInstance3D.new()
		node.mesh = plate
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arm.add_child(node)
		_plates.append(node)
	hide()
	set_process(false)


## Placa curva com moldura e uma joia azul.
static func _plate_mesh() -> ArrayMesh:
	var metal := MeshKit.begin()
	var gem := MeshKit.begin()
	for flip: float in [0.0, 0.035]:
		for i in 4:
			var a := lerpf(-0.24, 0.24, i / 4.0)
			var b := lerpf(-0.24, 0.24, (i + 1) / 4.0)
			var points: Array[Vector3] = []
			for corner: Vector2 in [Vector2(a, 0.42), Vector2(b, 0.42), Vector2(b, -0.36), Vector2(a, -0.36)]:
				# Escudo: largo em cima e em ponta embaixo.
				var narrow := 1.0 if corner.y > 0.0 else 0.62
				var depth := -cos(corner.x * 1.6) * 0.2 + 0.2 + flip
				points.append(Vector3(corner.x * narrow, corner.y - (absf(corner.x) * 0.35 if corner.y > 0.0 else -absf(corner.x) * 0.9), depth))
			MeshKit.quad(metal, points[0], points[1], points[2], points[3], Color.WHITE)
			MeshKit.quad(metal, points[3], points[2], points[1], points[0], Color.WHITE)
	MeshKit.tube(metal, [Vector3(-0.24, 0.33, 0.03), Vector3(0, 0.44, 0.0), Vector3(0.24, 0.33, 0.03)], [0.022, 0.028, 0.022], 6)
	MeshKit.tube(metal, [Vector3(0, 0.4, -0.005), Vector3(0, -0.42, -0.005)], [0.018, 0.012], 6)
	MeshKit.lathe(gem, [Vector2(0.0, -0.07), Vector2(0.055, 0.0), Vector2(0.0, 0.07)], 8, Color.WHITE, Vector3(0, 0.08, -0.02))
	metal.set_material(Steampunk.metal_material(Steampunk.BRASS))
	var mesh := metal.commit()
	gem.set_material(MeshKit.matte(Color("#6fc4ff"), 1.8))
	return gem.commit(mesh)


## As placas chegam girando de longe. "rank" a partir de 3 acrescenta as faíscas do encaixe.
func close(seconds: float, rank: int) -> void:
	_left = seconds
	_hit_age = 9.0
	show()
	set_process(true)
	if _closing != null:
		_closing.kill()
	_closing = create_tween().set_parallel()
	for i in PLATES:
		var plate := _plates[i]
		plate.position = Vector3(0, 0.9, -FAR)
		plate.rotation = Vector3(-0.9, 0, 0)
		plate.scale = Vector3.ONE * 0.4
		plate.show()
		var wait := i * 0.025
		_closing.tween_property(plate, "position", Vector3(0, 0, -REACH), 0.28).set_delay(wait).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		_closing.tween_property(plate, "rotation", Vector3.ZERO, 0.28).set_delay(wait)
		_closing.tween_property(plate, "scale", Vector3.ONE, 0.2).set_delay(wait)
	_closing.chain().tween_callback(func() -> void:
		SkillFx.flash(self, global_position, Color("#8fd0ff"), 2.6, "anel", 0.3)
		if rank >= 3:
			SkillFx.burst(self, global_position, "spark", SkillFx.PALETTE["brass"][1], 14, 0.7, Vector3.UP, 90.0, REACH))


## Onda na bolha a partir de onde veio o golpe.
func ripple(from: Vector3) -> void:
	if not visible:
		return
	var way := (from - global_position) * Vector3(1, 0, 1)
	_look.set_shader_parameter("hit_from", (global_basis.inverse() * way.normalized()) if way.length() > 0.1 else Vector3.BACK)
	_hit_age = 0.0
	if way.length() > 0.1:
		SkillFx.burst(self, global_position + way.normalized() * REACH, "spark", Color("#bfe4ff"), 5, 0.6, way.normalized(), 50.0)


## Fim do escudo: as placas caem ou, com o marco, voam para longe.
func open(fly: bool) -> void:
	if not visible:
		return
	if _closing != null:
		_closing.kill()
	_left = 0.0
	set_process(false)
	_look.set_shader_parameter("strength", 0.0)
	_closing = create_tween().set_parallel()
	for plate in _plates:
		if fly:
			_closing.tween_property(plate, "position", Vector3(0, 0.3, -PlayerCombat.SPIN_RADIUS - 0.6), 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
			_closing.tween_property(plate, "rotation", Vector3(-5.0, 0, 0), 0.32)
		else:
			_closing.tween_property(plate, "position", Vector3(0, -0.95, -REACH - 0.3), 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			_closing.tween_property(plate, "rotation", Vector3(1.3, 0, 0), 0.3)
		_closing.tween_property(plate, "scale", Vector3.ONE * 0.05, 0.14).set_delay(0.24)
	_closing.chain().tween_callback(hide)


func _process(delta: float) -> void:
	_left -= delta
	_hit_age += delta
	_ring.rotate_y(delta * 0.9)
	# No último segundo o escudo pisca, para avisar que vai acabar.
	var ending := _left < 1.0
	_look.set_shader_parameter("strength", (0.35 + 0.65 * absf(sin(_left * 14.0))) if ending else 1.0)
	_look.set_shader_parameter("hit_age", _hit_age)
	_ring.position.y = sin(_left * 40.0) * 0.012 if ending else 0.0
