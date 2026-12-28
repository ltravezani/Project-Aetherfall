class_name RangeTarget
extends Breakable
## Alvo do Campo de Tiro: responde aos mesmos golpes que quebram barris, mas só balança. Aceso, conta ponto.

signal struck

const DIM := Color("#8a7a5c")

var is_lit := false

var _disc: MeshInstance3D
var _halo: MeshInstance3D


func _ready() -> void:
	add_to_group("breakables")
	collision_layer = 16
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.1, 2.0, 0.5)
	shape.shape = box
	shape.position.y = 1.0
	add_child(shape)
	var frame := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		MeshKit.tube(frame, [Vector3(side * 0.62, 0, 0.1), Vector3(side * 0.18, 1.9, -0.05)], [0.06, 0.045], 6)
	MeshKit.tube(frame, [Vector3(0, 0, -0.7), Vector3(0, 1.7, -0.08)], [0.06, 0.045], 6)
	MeshKit.instance(self, frame, ElfKit.bark())
	var straw := MeshKit.begin()
	var facing := Basis(Vector3.RIGHT, PI / 2.0)
	for ring: Array in [[0.62, 0.0, Color("#e6d6a8")], [0.42, 0.05, Color("#b0506a")], [0.2, 0.09, Color("#f6ecd0")]]:
		var disc := MeshKit.begin()
		MeshKit.lathe(disc, [Vector2(ring[0], -0.05), Vector2(ring[0], 0.05), Vector2(0.0, 0.055)], 18, ring[2])
		straw.append_from(disc.commit(), 0, Transform3D(facing, Vector3(0, 1.3, 0.08 + ring[1])))
	_disc = MeshKit.instance(self, straw, ElfKit.leaf())
	_halo = Steampunk.add_halo(self, Vector3(0, 1.3, 0.3), ElfKit.DAWN, 3.0)
	_halo.hide()


func set_lit(value: bool) -> void:
	is_lit = value
	_halo.visible = value
	_disc.material_override = ElfKit.glow(Color("#ffdf9a"), 1.6) if value else ElfKit.leaf()


func shatter() -> void:
	if is_lit:
		Sfx.play("harp_note", self, -4.0, 0.2)
		SkillFx.burst(self, global_position + Vector3.UP * 1.3, "star", ElfKit.DAWN, 12, 1.3)
	else:
		Sfx.play("break", self, -20.0, 0.2)
	var tween := create_tween()
	tween.tween_property(_disc, "rotation:x", -0.25, 0.06)
	tween.tween_property(_disc, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_BACK)
	struck.emit()
