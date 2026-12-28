class_name RootGrab
extends Node3D
## Raízes que prendem o herói no lugar. Cada golpe ou skill afrouxa um nó, o dash também conta, e um salto solta de vez.

const TIME := 5.0

var knots := 3

var _player: Player
var _left := TIME
var _roots: MeshInstance3D


static func seize(player: Player, count := 3) -> RootGrab:
	if player.held_by != null:
		return null
	var grab := RootGrab.new()
	grab._player = player
	grab.knots = count
	player.dismount()
	player.held_by = grab
	player.get_parent().add_child(grab)
	grab.global_position = player.global_position
	return grab


func _ready() -> void:
	var shelf := MeshKit.shelf("root_grab")
	if shelf.is_empty():
		var tool := MeshKit.begin()
		for i in 7:
			var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 7.0)
			var next := way.rotated(Vector3.UP, 0.9)
			ElfKit.braid(tool, ElfKit.curve([way * 1.15 + Vector3.DOWN * 0.2, way * 0.8 + Vector3.UP * 0.45, next * 0.5 + Vector3.UP * (0.85 + 0.1 * (i % 3)), next.rotated(Vector3.UP, 0.8) * 0.36 + Vector3.UP * 1.15], 4), 0.085, 2, 5.0, 0.2)
			MeshKit.crystal(tool, way * 0.78 + Vector3.UP * 0.5, (way + Vector3.UP * 0.6).normalized(), 0.22, 0.03, Color(0.7, 0.6, 1.0))
		shelf["roots"] = tool.commit()
	_roots = MeshInstance3D.new()
	_roots.mesh = shelf["roots"]
	_roots.material_override = ElfKit.bark(true)
	_roots.scale = Vector3(1, 0.05, 1)
	add_child(_roots)
	create_tween().tween_property(_roots, "scale:y", 1.0, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	Sfx.play("break", self, -4.0)
	Vfx.floating_text(self, global_position + Vector3.UP * 2.4, "Preso! Golpeie para se soltar", Color("#d8b0ff"), 1.1)
	_player.combat.swung.connect(struggle)


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 or _player.health.is_dead():
		release()


func struggle() -> void:
	knots -= 1
	Sfx.play("break", self, -10.0, 0.2)
	SkillFx.burst(self, global_position + Vector3.UP * 0.7, "leaf", Color("#6a5080"), 8)
	var tween := create_tween()
	tween.tween_property(_roots, "scale", Vector3(1.12, 0.94, 1.12), 0.05)
	tween.tween_property(_roots, "scale", Vector3.ONE * (0.7 + 0.1 * knots), 0.12)
	if knots <= 0:
		release()


func release() -> void:
	if _player.held_by != self:
		return
	_player.held_by = null
	SkillFx.burst(self, global_position + Vector3.UP * 0.6, "shard", Color("#5a4668"), 14, 1.2)
	queue_free()
