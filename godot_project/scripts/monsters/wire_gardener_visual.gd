extends "res://scripts/monsters/treant_visual.gd"
## Jardineiro de Arame: tronco trançado de arame escuro, flores de vidro na copa e tesouras no lugar das mãos.

const SAP := Color("#5cf2d6")

static var _wire: StandardMaterial3D
static var _light: StandardMaterial3D
static var _petal: ShaderMaterial


func _build() -> void:
	super()
	if _wire == null:
		_wire = Steampunk.metal_material(Color("#5a5f74"))
		_light = MeshKit.matte(SAP, 1.5)
		_petal = MonsterVisual.ethereal(Color("#1c7f86"), Color("#d2fff6"), 0.9)
	for part in _parts:
		if part.material_override == _bark:
			part.material_override = _wire
		elif part.material_override == _glow:
			part.material_override = _light
	var shapes := MeshKit.shelf("wire_gardener")
	if shapes.is_empty():
		_make_shapes(shapes)
	_part(_body, shapes["flowers"], _petal)
	_part(_body, shapes["hoops"], Steampunk.metal_material(Steampunk.COPPER))
	for i in 2:
		_part(_arms[i], shapes["shears"], Steampunk.metal_material(Color("#c3cede")), Transform3D(Basis(Vector3(1.0 if i == 0 else -1.0, 0, 0), Vector3.UP, Vector3(0, 0, 1)), Vector3.ZERO))


static func _make_shapes(shapes: Dictionary) -> void:
	var flowers := MeshKit.begin()
	for i in 11:
		var angle := i * 2.4
		var at := Vector3(cos(angle) * (0.35 + 0.07 * i), 3.0 + 0.32 * sin(i * 1.7) + 0.2, sin(angle) * (0.35 + 0.07 * i))
		for k in 5:
			var way := Vector3(cos(TAU * k / 5.0 + i), 0.75, sin(TAU * k / 5.0 + i)).normalized()
			MeshKit.crystal(flowers, at, way, 0.3, 0.06, Color.WHITE)
	shapes["flowers"] = flowers.commit()
	var hoops := MeshKit.begin()
	for y: float in [0.95, 1.55, 2.2]:
		MeshKit.hoop(hoops, Vector3(0, y, 0), 0.66, 0.03, 0.0, TAU, Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN))
	shapes["hoops"] = hoops.commit()
	var shears := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		MeshKit.plate(shears, [Vector2(side * 0.03, 0.0), Vector2(side * 0.24, 0.15), Vector2(side * 0.3, 0.8), Vector2(side * 0.08, 1.4), Vector2(side * 0.05, 0.7)], 0.07, 0.03, Transform3D(Basis(Vector3.RIGHT, PI * 0.78), Vector3(0.75, -1.2, -0.5)))
	MeshKit.lathe(shears, [Vector2(0.0, -0.06), Vector2(0.09, 0.0), Vector2(0.0, 0.06)], 8, Color.WHITE, Vector3(0.75, -1.32, -0.4))
	shapes["shears"] = shears.commit()
