class_name Hud
extends CanvasLayer
## Tela do jogo: barra de ação com os globos, retrato do herói, minimapa com as missões embaixo e o chat.
## O retrato e o chat mudam de lado pelas opções.

const EDGE := 14.0
const CHAT_HEIGHT := 262.0
const CHAT_MAX_HEIGHT := 380.0
const CHAT_MIN_HEIGHT := 150.0
## Altura da barra de ação que o chat precisa evitar quando não cabe ao lado dela.
const BAR_HEIGHT := 92.0
## Os botões redondos ficam acima da barra, perto do meio.
const BUTTONS_HEIGHT := 118.0
## Largura que os avisos do meio da tela pedem.
const TEXT_ROOM := 620.0
## Parte da vida que um golpe precisa tirar para a tela avisar.
const HURT_FROM := 0.05
const BUTTONS_REACH := {"left": 206.0, "right": 240.0}

var _player: Player
var _hurt := ColorRect.new()
var _hurt_tween: Tween
var _banner_tween: Tween
var action_bar := ActionBar.new()
var portrait := HeroPortrait.new()
var chat := ChatBox.new()

@onready var prompt: Label = %Prompt
@onready var _side: VBoxContainer = $Side
@onready var _banner: Label = %Banner
@onready var minimap: MapView = %MiniMap
@onready var tracker: QuestTracker = %Tracker
@onready var _boss_box: Control = %BossBox
@onready var _boss_name: Label = %BossName
@onready var _boss_bar: ProgressBar = %BossBar
var _boss_note: Label
@onready var _death_overlay: Control = %DeathOverlay


func setup(player: Player, map_id: String) -> void:
	_player = player
	var combat := player.combat
	add_child(action_bar)
	action_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_KEEP_SIZE)
	action_bar.position.y -= 6.0
	action_bar.setup(player)
	move_child(action_bar, prompt.get_index())
	add_child(portrait)
	portrait.setup(player)
	add_child(chat)
	chat.typing_changed.connect(func(typing: bool) -> void: player.is_typing = typing)
	PlayerSession.hotbar_changed.connect(action_bar.rebuild)

	_add_hurt_edge()
	player.health.damaged.connect(_on_player_damaged)
	player.health.changed.connect(_on_health_changed)
	combat.fury_changed.connect(_on_fury_changed)
	combat.experience_changed.connect(_on_experience_changed)
	combat.action_denied.connect(show_notice)
	combat.player_died.connect(_death_overlay.show)
	combat.player_respawned.connect(_death_overlay.hide)
	Inventory.item_added.connect(chat.add_item)
	_on_health_changed(player.health.current, player.health.maximum)
	_on_fury_changed(combat.fury, PlayerCombat.MAX_FURY)
	_on_experience_changed(combat.experience, combat.needed_experience(), combat.level)
	_boss_note = UiStyle.label(_boss_box, "", UiStyle.TEXT, 15)
	_boss_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_note.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.05))
	_boss_note.add_theme_constant_override("outline_size", 7)
	_boss_note.hide()
	tracker.setup(player, map_id)
	GraphicsQuality.options_changed.connect(arrange)
	get_viewport().size_changed.connect(arrange)
	tracker.resized.connect(arrange)
	arrange()
	HeroProgress.announced.connect(func(text: String, is_big: bool) -> void:
		if is_big:
			show_banner(text)
			Sfx.play_ui("level_up", self, -10.0)
		else:
			show_notice(text, UiStyle.GOLD))
	combat.leveled_up.connect(func(level: int) -> void:
		var points := PackedStringArray()
		if HeroProgress.free_attributes(level) > 0:
			points.append("%d de atributo (C)" % HeroProgress.free_attributes(level))
		if HeroProgress.free_mastery_points(level) > 0:
			points.append("%d de maestria (C)" % HeroProgress.free_mastery_points(level))
		if HeroProgress.free_skill_points(level) > 0:
			points.append("%d de habilidade (K)" % HeroProgress.free_skill_points(level))
		if HeroProgress.title_slots(level) > HeroProgress.title_slots(level - 1):
			points.append("um espaço de título (C)")
		show_notice("Nível %d! Pontos para usar: %s" % [level, ", ".join(points)] if not points.is_empty() else "Nível %d!" % level, UiStyle.GOLD)
		var grade: int = combat.passive.data["levels"].find(float(level))
		if grade >= 0:
			show_banner("%s\n%s" % ["Passiva da classe: " + combat.passive.data["name"] if grade == 0 else "%s subiu para o grau %s" % [combat.passive.data["name"], HeroPanel.ROMAN[grade + 1]], ClassPassive.note_at(combat.passive.data, level)]))
	QuestLog.quest_accepted.connect(func(quest: Dictionary) -> void: show_banner("Missão aceita\n%s" % quest["title"]))
	QuestLog.quest_completed.connect(func(quest: Dictionary) -> void: show_banner("Missão concluída\n%s" % quest["title"]))
	QuestLog.objective_completed.connect(func(_quest: Dictionary, description: String) -> void: show_notice("Feito: " + description, UiStyle.GOOD))


## Bordas vermelhas, atrás de toda a interface.
func _add_hurt_edge() -> void:
	var material := ShaderMaterial.new()
	material.shader = MapLook.VIGNETTE
	material.set_shader_parameter("edge_color", Color(0.62, 0.03, 0.02, 1.0))
	_hurt.material = material
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hurt.hide()
	add_child(_hurt)
	move_child(_hurt, 0)
	_hurt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _on_player_damaged(amount: int, _critical: bool, _source: Node3D) -> void:
	var share := amount / _player.health.maximum
	if share < HURT_FROM:
		return
	if _hurt_tween != null:
		_hurt_tween.kill()
	_hurt.show()
	_set_hurt(clampf(share * 1.9, 0.22, 0.5))
	_hurt_tween = _hurt.create_tween()
	_hurt_tween.tween_method(_set_hurt, clampf(share * 1.9, 0.22, 0.5), 0.0, 0.45).set_ease(Tween.EASE_OUT)
	_hurt_tween.tween_callback(_hurt.hide)


func _set_hurt(strength: float) -> void:
	(_hurt.material as ShaderMaterial).set_shader_parameter("edge_color", Color(0.62, 0.03, 0.02, strength))


## Põe cada parte no lugar para o tamanho da janela e os lados escolhidos.
func arrange() -> void:
	var view := get_viewport().get_visible_rect().size
	var portrait_left: bool = GraphicsQuality.options["portrait_side"] == "left"
	var chat_left: bool = GraphicsQuality.options["chat_side"] == "left"
	portrait.on_left = portrait_left
	portrait.position = Vector2(EDGE if portrait_left else view.x - EDGE - HeroPortrait.WIDTH, 10.0)
	_side.offset_top = 12.0 if portrait_left else 14.0 + HeroPortrait.FACE + 16.0
	var free := (view.x - ActionBar.WIDTH) / 2.0 - EDGE - 30.0
	var is_narrow: bool = view.x / 2.0 - EDGE - ChatBox.WIDTH < BUTTONS_REACH[GraphicsQuality.options["chat_side"]]
	var bottom := view.y - (EDGE if free >= ChatBox.WIDTH else BUTTONS_HEIGHT if is_narrow else BAR_HEIGHT)
	var side_top := _side.offset_top + minimap.custom_minimum_size.y + 4.0
	# No mesmo lado, o chat e as missões dividem a altura.
	tracker.limit_height(bottom - side_top - 48.0 - (0.0 if chat_left else CHAT_MIN_HEIGHT + 8.0))
	var height := clampf(view.y * 0.36, CHAT_HEIGHT, CHAT_MAX_HEIGHT)
	if not chat_left:
		height = clampf(bottom - side_top - tracker.size.y - 10.0, CHAT_MIN_HEIGHT, height)
	if not GraphicsQuality.options["chat_open"]:
		height = 0.0
	chat.size = Vector2(ChatBox.WIDTH, height)
	chat.position = Vector2(EDGE if chat_left else view.x - EDGE - ChatBox.WIDTH, bottom - chat.size.y)
	# No topo, logo abaixo do contador de quadros quando ele está ligado.
	_boss_box.position.y = 28.0 if GraphicsQuality.options["show_fps"] else 6.0
	# Em janelas estreitas, os textos do meio saem de baixo do chat e das missões.
	var taken := ChatBox.WIDTH + EDGE * 2.0 if view.x < TEXT_ROOM + ChatBox.WIDTH * 2.0 else EDGE
	_fit_text(prompt, taken if chat_left else EDGE, EDGE if chat_left else taken)
	_fit_text(_banner, EDGE, taken)


func _fit_text(label: Label, left: float, right: float) -> void:
	label.anchor_left = 0.0
	label.anchor_right = 1.0
	label.offset_left = left
	label.offset_right = -right
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## Espaço livre à esquerda e à direita para a janela de conversa não cobrir o chat.
func dialogue_margins() -> Vector2:
	var taken := ChatBox.WIDTH + EDGE * 2.0
	return Vector2(taken, EDGE) if GraphicsQuality.options["chat_side"] == "left" else Vector2(EDGE, taken)


## Vida do chefe no alto da tela, com uma marca em cada mudança de fase.
func track_boss(boss: Monster) -> void:
	note_boss("")
	_boss_name.text = boss.data["name"]
	_boss_bar.max_value = boss.health.maximum
	_boss_bar.value = boss.health.current
	for old in _boss_bar.get_children():
		old.queue_free()
	for phase: Dictionary in boss.data["phases"]:
		var ratio: float = phase["hp_threshold"] / 100.0
		if ratio < 1.0:
			var mark := ColorRect.new()
			mark.color = Color("#ffd9a0")
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_boss_bar.add_child(mark)
			mark.anchor_left = ratio
			mark.anchor_right = ratio
			mark.anchor_bottom = 1.0
			mark.offset_left = -1.0
			mark.offset_right = 1.0
	if not boss.health.changed.is_connected(_on_boss_health_changed):
		boss.health.changed.connect(_on_boss_health_changed)
	_boss_box.show()


func hide_boss() -> void:
	note_boss("")
	_boss_box.hide()


## A mesma barra mostra o andamento de um evento do mapa, de 0 a 1.
func track_event(text: String, ratio: float) -> void:
	_boss_name.text = text
	_boss_bar.max_value = 1.0
	_boss_bar.value = ratio
	_boss_box.show()


## Linha pequena sob a barra do alto da tela.
func note_boss(text: String) -> void:
	_boss_note.text = text
	_boss_note.visible = text != ""


func _on_boss_health_changed(current: float, _maximum: float) -> void:
	_boss_bar.value = current


## Aviso grande no alto da tela.
func show_banner(text: String) -> void:
	chat.add_notice(text, UiStyle.GOLD)
	_banner.text = text
	_banner.modulate.a = 1.0
	if _banner_tween != null:
		_banner_tween.kill()
	_banner_tween = _banner.create_tween()
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.6).set_delay(2.6)


## Esconde a barra enquanto uma conversa ocupa o mesmo espaço da tela.
func set_combat_visible(value: bool) -> void:
	action_bar.visible = value


## Aviso curto: fica no chat.
func show_notice(text: String, color := UiStyle.BAD) -> void:
	chat.add_notice(text, color)


func _on_health_changed(current: float, _maximum: float) -> void:
	action_bar.health_text.text = "%d\nVida" % ceili(current)


func _on_fury_changed(current: float, _maximum: float) -> void:
	action_bar.resource_text.text = "%d\n%s" % [floori(current), _player.combat.resource_name().get_slice(" ", 0)]


func _on_experience_changed(current: int, needed: int, level: int) -> void:
	action_bar.set_experience(float(current) / maxf(needed, 1.0))
	portrait.set_level(level)
