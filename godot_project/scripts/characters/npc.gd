class_name Npc
extends StaticBody3D
## NPC com animação de repouso, ícone e área de interação. Os dados vêm de maps.json.

signal talk_requested(npc: Npc)

const QUEST_ICON := "!"
const READY_ICON := "?"
const TALK_ICON := "•••"
const QUEST_COLOR := Color("#FACC15")

var npc_id := ""
var display_name := ""

var _home_yaw := 0.0
var _idle: StringName = "Idle"

@onready var character: CharacterModel = $Character
@onready var _icon: Label3D = $Icon
@onready var _name_label: Label3D = $NameLabel


## Chame antes de adicionar o NPC à cena.
func setup(data: Dictionary) -> void:
	npc_id = data["id"]
	display_name = data["name"]
	_idle = NpcLooks.idle_animation(npc_id)
	NpcLooks.apply(npc_id, $Character)


func _ready() -> void:
	_name_label.text = display_name
	QuestLog.changed.connect(_update_icon)
	_update_icon()
	_home_yaw = rotation.y
	character.play(_idle)
	# Fases diferentes para os NPCs não se mexerem em sincronia.
	character.animation_player.seek(randf() * character.animation_player.current_animation_length)


func _process(_delta: float) -> void:
	_icon.position.y = 2.35 + sin(Time.get_ticks_msec() * 0.003) * 0.06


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


## "!" para missão nova, "?" para missão pronta para entregar; dourado também quando a missão pede uma conversa.
func _update_icon() -> void:
	var quest := QuestLog.quest_for_npc(npc_id)
	var quest_state := QuestLog.State.LOCKED if quest.is_empty() else QuestLog.state(quest)
	match quest_state:
		QuestLog.State.READY:
			_icon.text = READY_ICON
		QuestLog.State.AVAILABLE:
			_icon.text = QUEST_ICON
		_:
			_icon.text = TALK_ICON
	var highlighted := _icon.text != TALK_ICON or QuestLog.wants_talk(npc_id)
	_icon.modulate = QUEST_COLOR if highlighted else Color.WHITE
