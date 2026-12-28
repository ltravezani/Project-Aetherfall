class_name ActionBar
extends Control
## Barra de ação: globo de vida e recurso no centro, habilidades dos dois lados, atalhos dos menus e experiência.

## "character", "inventory", "skills", "journal", "map", "quest", "mount", "recall" ou "menu".
signal menu_requested(menu: String)

const WIDTH := 640.0
const HEIGHT := 132.0
const RADIUS := 58.0
const PLATE := Rect2(14, 60, 612, 68)
const GLOBE := preload("res://assets/shaders/globe.gdshader")
const MENUS := [
	["character", "Personagem (C)"], ["inventory", "Inventário (I)"], ["skills", "Habilidades (K)"], ["journal", "Missões (Q)"],
	["map", "Mapa (M)"], ["quest", "Ir até a missão (Alt+1)"], ["mount", "Montar ou descer (X)"], ["recall", "Voltar à cidade mais próxima (T)"], ["menu", "Menu (Esc)"],
]

## Botões redondos à esquerda do globo; os outros ficam à direita.
const LEFT_MENUS := 4

## Teclas 1 a 7 e Espaço, da esquerda para a direita.
var slots: Array[HotbarSlot] = []
var health_text: Label
var resource_text: Label

var _player: Player
var _globe: ShaderMaterial
var _buttons: Dictionary[String, RoundButton] = {}
var _experience := 0.0
## O líquido segue o valor real com um pequeno atraso.
var _shown := Vector2.ONE


func _init() -> void:
	custom_minimum_size = Vector2(WIDTH, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(player: Player) -> void:
	_player = player
	var middle := Vector2(WIDTH / 2.0, 66.0)
	var glass := ColorRect.new()
	glass.position = middle - Vector2.ONE * RADIUS
	glass.size = Vector2.ONE * RADIUS * 2.0
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_globe = ShaderMaterial.new()
	_globe.shader = GLOBE
	_globe.set_shader_parameter("resource_color", player.combat.style["color"].darkened(0.15))
	glass.material = _globe
	add_child(glass)
	var ring := Control.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.draw.connect(_draw_ring.bind(ring, middle))
	add_child(ring)
	health_text = _globe_label(middle + Vector2(-RADIUS, -16))
	resource_text = _globe_label(middle + Vector2(0, -16))
	for i in MENUS.size():
		var side := -1.0 if i < LEFT_MENUS else 1.0
		var button := RoundButton.create(MENUS[i][0], MENUS[i][1])
		button.position = middle + Vector2(side * (RADIUS + 26.0 + (LEFT_MENUS - 1 - i if i < LEFT_MENUS else i - LEFT_MENUS) * 34.0), -25.0) - Vector2.ONE * RoundButton.SIDE / 2.0
		button.pressed.connect(func() -> void: menu_requested.emit(MENUS[i][0]))
		add_child(button)
		_buttons[MENUS[i][0]] = button
	var badge := PassiveBadge.create(player.combat)
	badge.position = Vector2(60.0, 33.0) - badge.size / 2.0
	add_child(badge)
	HeroProgress.changed.connect(refresh_points)
	player.combat.leveled_up.connect(func(_level: int) -> void: refresh_points())
	refresh_points()
	rebuild()


## Marca os botões que têm pontos esperando.
func refresh_points() -> void:
	var level := _player.combat.level
	_buttons["character"].badge = HeroProgress.free_attributes(level) + HeroProgress.free_mastery_points(level)
	_buttons["skills"].badge = HeroProgress.free_skill_points(level)


## Refaz os espaços depois que o jogador os reorganiza.
func rebuild() -> void:
	for old in slots:
		remove_child(old)
		old.queue_free()
	slots.clear()
	var ids: Array[String] = PlayerSession.hotbar.duplicate()
	ids.append("dash")
	for i in ids.size():
		var key := "Espaço" if i == ids.size() - 1 else str(i + 1)
		var slot := HotbarSlot.for_action(ids[i], key)
		slot.mouse_filter = Control.MOUSE_FILTER_PASS
		var step := HotbarSlot.SIZE + 6.0
		slot.position = Vector2(WIDTH / 2.0 - RADIUS - 17.0 - (4 - i) * step + 6.0 if i < 4 else WIDTH / 2.0 + RADIUS + 17.0 + (i - 4) * step, 64.0)
		add_child(slot)
		slots.append(slot)


func set_experience(ratio: float) -> void:
	_experience = ratio
	queue_redraw()


func _process(delta: float) -> void:
	if _player == null or not is_visible_in_tree():
		return
	var combat := _player.combat
	for slot in slots:
		match slot.action:
			"":
				pass
			"dash":
				slot.update_state(_player.dash_cooldown_left, _player.dash_cooldown, true)
			"potion":
				slot.update_state(combat.potion_wait, PlayerCombat.POTION_WAIT, Inventory.potions > 0)
				slot.count_text = str(Inventory.potions)
			_:
				var index := combat.skill_index(slot.action)
				if index >= 0:
					# A volta do Passo Etéreo não espera a recarga.
					var is_ready := combat.can_return(index)
					slot.update_state(0.0 if is_ready else combat.cooldowns[index], combat.skills[index]["cooldown"], is_ready or combat.fury >= combat.skill_cost(index))
					slot.count_text = str(combat.free_shots) if combat.free_shots > 0 and combat.skills[index]["kind"] == "cone_ranged" else str(ceili(combat.return_left())) if is_ready else ""
	var real := Vector2(_player.health.current / maxf(_player.health.maximum, 1.0), combat.fury / PlayerCombat.MAX_FURY)
	_shown = _shown.lerp(real, 1.0 - exp(-9.0 * delta))
	_globe.set_shader_parameter("health", clampf(_shown.x, 0.0, 1.0))
	_globe.set_shader_parameter("resource", clampf(_shown.y, 0.0, 1.0))


func _draw() -> void:
	for side: float in [-1.0, 1.0]:
		var at := Vector2(PLATE.get_center().x + side * (PLATE.size.x / 2.0 + 1.0), PLATE.get_center().y)
		SteamFrame.gear(self, at, 25.0, 11, SteamFrame.BRASS_DARK)
		SteamFrame.gear(self, at, 22.0, 11, SteamFrame.BRASS)
		draw_circle(at, 11.0, SteamFrame.IRON, true, -1.0, true)
	draw_rect(PLATE, Color("#161030"))
	draw_rect(Rect2(PLATE.position, Vector2(PLATE.size.x, 14)), Color(0.6, 0.25, 0.5, 0.25))
	draw_rect(PLATE.grow(-2.0), SteamFrame.IRON, false, 4.0)
	SteamFrame.bevel(self, PLATE, 2.0)
	# Experiência ao longo da base.
	var track := Rect2(PLATE.position.x + 10.0, PLATE.end.y - 8.0, PLATE.size.x - 20.0, 5.0)
	draw_rect(track, Color(0.03, 0.02, 0.06))
	draw_rect(Rect2(track.position, Vector2(track.size.x * clampf(_experience, 0.0, 1.0), track.size.y)), Color("#ff7f41"))
	for i in range(1, 10):
		draw_line(track.position + Vector2(track.size.x * i / 10.0, 0), track.position + Vector2(track.size.x * i / 10.0, 5), Color("#161030"), 1.5)
	for x: float in [PLATE.position.x + 7.0, PLATE.end.x - 7.0]:
		SteamFrame.rivet(self, Vector2(x, PLATE.position.y + 7.0), 2.5)


func _draw_ring(ring: Control, middle: Vector2) -> void:
	ring.draw_arc(middle, RADIUS + 3.0, 0.0, TAU, 64, SteamFrame.BRASS_DARK, 11.0, true)
	ring.draw_arc(middle, RADIUS + 3.0, 0.0, TAU, 64, SteamFrame.BRASS, 7.0, true)
	ring.draw_arc(middle, RADIUS + 5.0, PI * 1.05, PI * 1.95, 40, SteamFrame.BRASS_LIGHT, 1.5, true)
	ring.draw_line(middle + Vector2(0, -RADIUS), middle + Vector2(0, RADIUS), SteamFrame.BRASS_DARK, 7.0)
	ring.draw_line(middle + Vector2(0, -RADIUS), middle + Vector2(0, RADIUS), SteamFrame.BRASS, 4.0)
	ring.draw_line(middle + Vector2(-1, -RADIUS), middle + Vector2(-1, RADIUS), SteamFrame.BRASS_LIGHT, 1.0)
	for i in 8:
		SteamFrame.rivet(ring, middle + Vector2.from_angle(TAU * (i + 0.5) / 8.0) * (RADIUS + 3.0), 2.4)


func _globe_label(at: Vector2) -> Label:
	var label := Label.new()
	label.position = at
	label.size = Vector2(RADIUS, 34)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_constant_override("line_spacing", -8)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", UiStyle.font_size(13))
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.03))
	label.add_theme_constant_override("outline_size", 7)
	add_child(label)
	return label
