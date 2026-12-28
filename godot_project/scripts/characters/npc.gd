class_name Npc
extends StaticBody3D
## NPC com animação de repouso, ícone e área de interação. Os dados vêm de maps.json.

signal talk_requested(npc: Npc)

const TALK_ICON := "•••"
## Metade da distância entre os dois sinais, em pontos da letra.
const SIGN_GAP := 46.0
## Altura do sinal: mesmo no ponto mais baixo do pulo, fica acima do nome.
const SIGN_HEIGHT := 2.92
const TALK_HEIGHT := 2.5
const SIGN_FONT := 210
const TALK_FONT := 110
## O "!" da fonte é fino: alargado, aparece de longe.
const SIGN_WIDTH := 1.7

var npc_id := ""
var display_name := ""

var _home_yaw := 0.0
var _idle: StringName = "Idle"

@onready var character: CharacterModel = $Character
@onready var _icon: Label3D = $Icon
@onready var _name_label: Label3D = $NameLabel
## Segundo sinal, de quem tem missão da história e também contrato ou missão secundária.
@onready var _second_icon: Label3D = $Icon.duplicate()
## Clarão da cor da missão, atrás do sinal.
var _shine: MeshInstance3D
var _has_sign := false


## Chame antes de adicionar o NPC à cena.
func setup(data: Dictionary) -> void:
	npc_id = data["id"]
	display_name = data["name"]
	_idle = NpcLooks.idle_animation(npc_id)
	NpcLooks.apply(npc_id, $Character)


func _ready() -> void:
	_name_label.text = display_name
	add_child(_second_icon)
	QuestLog.changed.connect(_update_icon)
	HeroProgress.changed.connect(_update_icon)
	_update_icon()
	_home_yaw = rotation.y
	NpcLooks.finish(npc_id, character)
	character.play(_idle)
	# Fases diferentes para os NPCs não se mexerem em sincronia.
	character.animation_player.seek(randf() * character.animation_player.current_animation_length)


func _process(_delta: float) -> void:
	var time := Time.get_ticks_msec() * 0.001
	if not _has_sign:
		_icon.position.y = TALK_HEIGHT + sin(time * 3.0) * 0.04
		return
	# Pulinho: encosta embaixo e sobe de novo, crescendo um pouco no alto.
	var hop := absf(sin(time * 3.2))
	_icon.position.y = SIGN_HEIGHT + hop * 0.24
	_icon.scale = Vector3(SIGN_WIDTH, 1.0, 1.0) * (1.0 + hop * 0.12)
	_second_icon.position.y = _icon.position.y
	_second_icon.scale = _icon.scale
	if _shine != null:
		_shine.position.y = _icon.position.y


func interact(player: Node3D) -> void:
	face_towards(player.global_position)
	character.play("Idle_Talking")
	talk_requested.emit(self)


func prompt_text() -> String:
	return "falar com %s" % display_name


func end_talk() -> void:
	character.play(_idle)
	_turn_to(_home_yaw)


func face_towards(point: Vector3) -> void:
	var direction := point - global_position
	_turn_to(atan2(direction.x, direction.z))


func _turn_to(yaw: float) -> void:
	var target := rotation.y + angle_difference(rotation.y, yaw)
	create_tween().tween_property(self, "rotation:y", target, 0.25)


## Vermelho para a história, amarelo para o resto; sem nada a tratar, reticências brancas.
func _update_icon() -> void:
	var signs := QuestLog.signs_for_npc(npc_id)
	_icon.text = TALK_ICON if signs.is_empty() else signs[0][0]
	_icon.modulate = Color.WHITE if signs.is_empty() else signs[0][1]
	_icon.offset.x = -SIGN_GAP if signs.size() > 1 else 0.0
	_second_icon.visible = signs.size() > 1
	_second_icon.offset.x = SIGN_GAP
	_has_sign = not signs.is_empty()
	_icon.font_size = SIGN_FONT if _has_sign else TALK_FONT
	_icon.scale = Vector3.ONE
	_second_icon.font_size = SIGN_FONT
	if _shine != null:
		_shine.queue_free()
		_shine = null
	if _has_sign:
		_shine = Steampunk.add_halo(self, _icon.position, _icon.modulate, 2.0)
	if signs.size() > 1:
		_second_icon.text = signs[1][0]
		_second_icon.modulate = signs[1][1]
