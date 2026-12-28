class_name EffectFx
## Efeitos dos golpes dos chefes feitos no Effekseer. Os arquivos saem de scripts/preparar_effekseer.py, um por cor.
## Se o plugin não abrir neste computador, ou se já houver muitos no ar, play() devolve falso e quem chamou usa o
## efeito antigo.

const FILE := "res://assets/effects/%s_%s.efkefc"
## "reach" é o raio que o desenho cobre no tamanho 1; "lead", os segundos entre o começo e o golpe; "life", quando o
## efeito some; "tall" marca os que sobem alto; "colors", as cores prontas.
const KINDS := {
	"golpe": {"reach": 4.2, "lead": 0.0, "life": 0.9, "tall": false, "colors": ["fogo", "ouro", "gelo", "noite", "seiva"]},
	"pilar": {"reach": 4.6, "lead": 1.0, "life": 3.6, "tall": false, "colors": ["fogo", "ouro", "gelo", "noite", "seiva"]},
	"agua": {"reach": 6.5, "lead": 0.63, "life": 3.0, "tall": true, "colors": ["gelo"]},
	"coluna": {"reach": 3.2, "lead": 0.0, "life": 1.6, "tall": true, "colors": ["fogo", "noite", "seiva"]},
	"raio": {"reach": 4.0, "lead": 0.0, "life": 1.2, "tall": true, "colors": ["noite", "ouro"]},
}
const MAX := 6
const MAX_LIGHT := 3
## Um efeito alto perto da câmera tapa a tela e derruba o FPS: sai só atrás do herói, e poucos por vez.
const MAX_TALL := 2
const BEHIND_HERO := 1.5

static var _playing: Array = []


static func is_ready() -> bool:
	return ClassDB.class_exists("EffekseerEmitter3D")


static func has(kind: String, color: String) -> bool:
	return is_ready() and KINDS.has(kind) and color in KINDS[kind]["colors"]


## Segundos que o efeito leva até o golpe, para começar junto com o aviso no chão.
static func lead(kind: String) -> float:
	return KINDS[kind]["lead"]


## Toca o efeito uma vez no mapa, com o desenho do tamanho de "radius".
static func play(at: Node3D, point: Vector3, kind: String, color: String, radius: float, pace := 1.0) -> bool:
	if not has(kind, color):
		return false
	var is_tall: bool = KINDS[kind]["tall"]
	_playing = _playing.filter(func(old: Variant) -> bool: return is_instance_valid(old) and not old.is_queued_for_deletion())
	if _playing.size() >= (MAX_LIGHT if GraphicsQuality.profile == GraphicsQuality.Profile.LIGHT else MAX):
		return false
	if is_tall and (_playing.filter(func(old: Node3D) -> bool: return old.has_meta("tall")).size() >= MAX_TALL or not _is_behind_hero(at, point)):
		return false
	var effect := _effect(kind, color)
	if effect == null:
		return false
	var node: Node3D = ClassDB.instantiate("EffekseerEmitter3D")
	node.set("effect", effect)
	node.set("autofree", true)
	node.set("speed", pace)
	SkillFx._stage(at).add_child(node)
	node.global_position = point
	node.scale = Vector3.ONE * radius / float(KINDS[kind]["reach"])
	if is_tall:
		node.set_meta("tall", true)
	node.call("play")
	node.create_tween().tween_callback(node.queue_free).set_delay(float(KINDS[kind]["life"]) / pace)
	_playing.append(node)
	return true


## Abre antes da luta os efeitos que o chefe vai usar, para o primeiro golpe não engasgar.
static func prepare(kinds: Array, color: String) -> void:
	for kind: String in kinds:
		if has(kind, color):
			_effect(kind, color)


static func _is_behind_hero(at: Node3D, point: Vector3) -> bool:
	var camera := at.get_viewport().get_camera_3d()
	var hero: Node3D = at.get_tree().get_first_node_in_group("player")
	if camera == null or hero == null:
		return false
	var ahead := -camera.global_basis.z * Vector3(1, 0, 1)
	return ahead.normalized().dot(point - hero.global_position) > BEHIND_HERO


static func _effect(kind: String, color: String) -> Resource:
	var path := FILE % [kind, color]
	var shelf := MeshKit.shelf("effekseer")
	if not shelf.has(path):
		shelf[path] = load(path)
	return shelf[path]
