class_name GalleryGuards
extends Node3D
## Galeria dos Guardas: estátuas em trilhos que só andam quando o herói anda. Parado, ele tem todo o tempo do mundo para
## escolher por onde passar.

const HURT := 0.1
const TOUCH := 1.7
const REST := 1.3
const LIGHT := Color("#9ad8ff")
## Quanto uma estátua anda para cada metro do herói.
const PACE := 0.85

var player: Player
## Meia largura e meio comprimento da galeria, em volta deste nó.
var half := Vector2(28, 18)
var is_awake := true
var hits := 0

## Cada guarda: {node, x, from, to, at, way}.
var guards: Array[Dictionary] = []

var _last := Vector3.ZERO
var _until_hit := 0.0


## "rails": [x, começo em z, fim em z, onde começa de 0 a 1], relativos ao nó.
static func create(center: Vector3, hero: Player, rails: Array) -> GalleryGuards:
	var gallery := GalleryGuards.new()
	gallery.position = center
	gallery.player = hero
	for rail: Array in rails:
		gallery.guards.append({"x": float(rail[0]), "from": float(rail[1]), "to": float(rail[2]), "at": lerpf(rail[1], rail[2], rail[3]), "way": 1.0 if gallery.guards.size() % 2 == 0 else -1.0})
	return gallery


func _ready() -> void:
	var groove := MeshKit.begin()
	for guard in guards:
		for side: float in [-0.5, 0.5]:
			MeshKit.box(groove, Transform3D(Basis.IDENTITY, Vector3(guard["x"] + side, 0.03, (guard["from"] + guard["to"]) / 2.0)), Vector3(0.12, 0.05, guard["to"] - guard["from"] + 1.6))
		var node := _statue()
		node.position = Vector3(guard["x"], 0, guard["at"])
		add_child(node)
		guard["node"] = node
	MeshKit.instance(self, groove, ElfKit.silver()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_last = player.global_position


static func _statue() -> Node3D:
	var shelf := MeshKit.shelf("gallery_guard")
	if shelf.is_empty():
		var stone := MeshKit.begin()
		var silver := MeshKit.begin()
		var light := MeshKit.begin()
		MeshKit.lathe(stone, [Vector2(0.9, 0.05), Vector2(0.9, 0.3), Vector2(0.62, 0.42), Vector2(0.56, 0.5), Vector2(0.44, 1.5), Vector2(0.36, 1.95), Vector2(0.5, 2.3), Vector2(0.5, 2.62), Vector2(0.18, 2.82), Vector2(0.16, 2.95), Vector2(0.24, 3.1), Vector2(0.25, 3.32), Vector2(0.0, 3.55)], 10)
		# Pregas do manto e ombreiras em folha.
		for i in 9:
			var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 9.0)
			MeshKit.crystal(stone, way * 0.42 + Vector3.UP * 2.0, (Vector3.DOWN + way * 0.12).normalized(), 1.55, 0.14, Color.WHITE.darkened(0.08 * (i % 3)))
		for side: float in [-1.0, 1.0]:
			for k in 3:
				ElfKit.blade(silver, Vector3(side * 0.4, 2.66 - k * 0.14, 0), Vector3(side, 0.18 - k * 0.3, 0).normalized(), Vector3.UP, 0.62, 0.46)
			MeshKit.tube(stone, [Vector3(side * 0.52, 2.5, 0), Vector3(side * 0.72, 1.95, 0.25), Vector3(side * 0.2, 1.7, 0.62)], [0.17, 0.14, 0.12], 7)
			MeshKit.crystal(light, Vector3(side * 0.09, 3.22, 0.2), Vector3.BACK, 0.09, 0.05, Color.WHITE)
		MeshKit.plate(silver, ElfKit.crescent(0.42, 0.36), 0.08, 0.02, Transform3D(Basis.IDENTITY, Vector3(0, 3.6, 0)))
		# A lança deitada: é o que varre o corredor.
		MeshKit.tube(silver, [Vector3(-1.9, 1.7, 0.62), Vector3(1.9, 1.7, 0.62)], [0.06, 0.06], 6)
		for side: float in [-1.0, 1.0]:
			MeshKit.crystal(light, Vector3(side * 1.8, 1.7, 0.62), Vector3(side, 0, 0), 0.75, 0.15, Color.WHITE)
		shelf["stone"] = stone.commit()
		shelf["silver"] = silver.commit()
		shelf["light"] = light.commit()
	var root := Node3D.new()
	for piece: Array in [["stone", ElfKit.stone(true)], ["silver", ElfKit.silver()], ["light", ElfKit.glow(LIGHT, 1.8)]]:
		var mesh := MeshInstance3D.new()
		mesh.mesh = shelf[piece[0]]
		mesh.material_override = piece[1]
		mesh.visibility_range_end = 55.0
		root.add_child(mesh)
	return root


func is_inside(point: Vector3) -> bool:
	return absf(point.x - global_position.x) < half.x and absf(point.z - global_position.z) < half.y


## Param de vez quando o selo quebra.
func sleep() -> void:
	is_awake = false
	for guard in guards:
		SkillFx.burst(self, (guard["node"] as Node3D).global_position + Vector3.UP * 1.6, "star", LIGHT, 8, 1.2)


func _physics_process(delta: float) -> void:
	var here := player.global_position
	var walked := Vector2(here.x - _last.x, here.z - _last.z).length()
	_last = here
	_until_hit -= delta
	if not is_awake or not is_inside(here):
		return
	# Um salto ou teleporte conta como um passo só.
	walked = minf(walked, 0.6)
	for guard in guards:
		if walked > 0.004:
			guard["at"] += guard["way"] * walked * PACE
			if guard["at"] > guard["to"] or guard["at"] < guard["from"]:
				guard["at"] = clampf(guard["at"], guard["from"], guard["to"])
				guard["way"] = -guard["way"]
			(guard["node"] as Node3D).position.z = guard["at"]
			(guard["node"] as Node3D).rotation.y = lerp_angle((guard["node"] as Node3D).rotation.y, 0.0 if guard["way"] > 0.0 else PI, 0.2)
		var gap := (guard["node"] as Node3D).global_position - here
		if _until_hit <= 0.0 and absf(gap.x) < 2.4 and absf(gap.z) < TOUCH and player.can_be_hit():
			_strike(guard)


func _strike(guard: Dictionary) -> void:
	_until_hit = REST
	hits += 1
	guard["way"] = -guard["way"]
	var node: Node3D = guard["node"]
	Sfx.play("anvil", node, -4.0)
	SkillFx.burst(self, player.global_position + Vector3.UP * 1.2, "spark", LIGHT, 14, 1.2)
	Vfx.floating_text(self, player.global_position + Vector3.UP * 2.4, "Pare para eles pararem", LIGHT, 1.0)
	player.camera_rig.shake(0.25)
	player.health.take_damage(player.health.maximum * HURT * (100.0 + player.health.defense) / 100.0)
