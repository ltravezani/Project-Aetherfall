class_name ForgePanel
extends MenuPanel
## Forja do Garin: escolhe um equipamento, mostra custo, chance e risco, e refina de +0 a +15.

signal upgraded(result: Dictionary)

const COLUMNS := 4
const HAMMER_TIME := 0.55
const PREVIEW_LEVELS: Array[int] = [7, 9, 11, 13, 15]

var _item := {}
## Nível mostrado só na prévia da aura; -1 mostra o nível real.
var _preview_level := -1
var _hammering: Tween

var _items_grid: GridContainer
var _gold_label: Label
var _name_label: Label
var _change_label: Label
var _costs: VBoxContainer
var _risk_label: Label
var _protect: CheckBox
var _forge_button: Button
var _result_label: Label
var _viewport: SubViewport
var _view: SubViewportContainer
var _weapon: WeaponVisual
var _halo: MeshInstance3D
var _turntable: Node3D
var _preview_row: HBoxContainer
var _flash: ColorRect


func open() -> void:
	_title.text = "Forja do Dragão Ancião"
	_frame.emblem = "forge"
	_item = Inventory.equipped.get("weapon", {})
	if _item.is_empty() and not _candidates().is_empty():
		_item = _candidates()[0]
	_preview_level = -1
	_result_label.text = ""
	_refresh()
	_show_menu()


func close() -> void:
	# Fechar no meio da martelada cancela o refino sem gastar nada.
	if _hammering != null:
		_hammering.kill()
		_hammering = null
	super()


func select(item: Dictionary) -> void:
	if _hammering != null:
		return
	_item = item
	_preview_level = -1
	_result_label.text = ""
	_refresh()


## Mostra como a arma ficaria em outro nível, sem mudar nada.
func preview(level: int) -> void:
	_preview_level = -1 if level == _preview_level else level
	_refresh_view()


## Bate o martelo e, no fim, cobra e sorteia.
func forge() -> void:
	if _hammering != null or _item.is_empty() or Forge.problem(_item) != "":
		return
	_preview_level = -1
	_result_label.text = ""
	_refresh_view()
	_forge_button.disabled = true
	Sfx.play_ui("anvil", self)
	_hammering = create_tween()
	_hammering.tween_callback(Sfx.play_ui.bind("anvil", self)).set_delay(HAMMER_TIME / 2.0)
	_hammering.tween_callback(_finish).set_delay(HAMMER_TIME / 2.0)


func _finish() -> void:
	_hammering = null
	var result := Forge.upgrade(_item, _protect.button_pressed)
	if result.is_empty():
		_refresh()
		return
	if result["success"]:
		_result_label.text = "Sucesso! Agora é +%d." % result["new_level"]
		_result_label.add_theme_color_override("font_color", UiStyle.GOOD)
		Sfx.play_ui("level_up" if result["new_level"] >= 7 else "crystal", self)
	else:
		_result_label.text = "Falhou, mas o amuleto protegeu o item." if result["protected"] \
				else "Falhou e voltou para +%d." % result["new_level"] if result["new_level"] < result["old_level"] \
				else "Falhou, mas o nível foi mantido."
		_result_label.add_theme_color_override("font_color", UiStyle.BAD)
		Sfx.play_ui("forge_fail", self)
	_flash.color = Color(1.0, 0.93, 0.7, 0.85) if result["success"] else Color(0.9, 0.2, 0.15, 0.5)
	create_tween().tween_property(_flash, "color:a", 0.0, 0.5)
	_refresh()
	upgraded.emit(result)


func _candidates() -> Array:
	return (Inventory.equipped.values() + Inventory.items).filter(func(item: Dictionary) -> bool: return Forge.max_level(item) > 0)


func _process(delta: float) -> void:
	if visible:
		_turntable.rotation.y += delta * 0.7


func _build() -> void:
	var body := UiStyle.row(_content, 22)
	var left := UiStyle.column(body)
	_gold_label = ItemIcon.labeled(left, "gold", "", UiStyle.GOLD, 16)
	_items_grid = UiStyle.grid(UiStyle.scroll(left, Vector2(COLUMNS * 66.0 + 12.0, 300.0)), COLUMNS)
	var right := UiStyle.column(body, 6)
	right.custom_minimum_size.x = 400.0
	_name_label = UiStyle.label(right, "", UiStyle.TEXT, 19)
	_view = SubViewportContainer.new()
	_view.custom_minimum_size = Vector2(400.0, 210.0)
	_view.stretch = true
	right.add_child(_view)
	_build_view()
	_preview_row = UiStyle.row(right, 6)
	UiStyle.label(_preview_row, "Prévia:", UiStyle.DIM, 14)
	for level in PREVIEW_LEVELS:
		var button := UiStyle.button(_preview_row, "+%d" % level, preview.bind(level))
		button.toggle_mode = true
		button.add_theme_font_size_override("font_size", UiStyle.font_size(14))
	_change_label = UiStyle.label(right, "", UiStyle.TEXT, 15)
	_costs = UiStyle.column(right, 1)
	_risk_label = UiStyle.label(right, "", UiStyle.TEXT, 15, true)
	_protect = CheckBox.new()
	_protect.add_theme_font_size_override("font_size", UiStyle.font_size(15))
	right.add_child(_protect)
	var bottom := UiStyle.row(right, 14)
	_forge_button = UiStyle.button(bottom, "Refinar", forge)
	_forge_button.custom_minimum_size = Vector2(130.0, 40.0)
	_result_label = UiStyle.label(bottom, "", UiStyle.GOOD, 16)


func _build_view() -> void:
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_view.add_child(_viewport)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#141a2c")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#8d9bc4")
	environment.ambient_light_energy = 0.6
	environment.glow_hdr_threshold = 0.92
	var world := WorldEnvironment.new()
	world.environment = environment
	_viewport.add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(-0.7, 0.6, 0.0)
	light.light_color = Color("#fff0d6")
	_viewport.add_child(light)
	var camera := Camera3D.new()
	camera.fov = 34.0
	camera.position = Vector3(0.0, 0.0, 1.95)
	_viewport.add_child(camera)
	_halo = WeaponVisual.create_halo()
	_halo.position.z = -0.6
	_viewport.add_child(_halo)
	# Deitada na diagonal, a lâmina ocupa melhor o quadro.
	var tilt := Node3D.new()
	tilt.rotation.z = -1.05
	_viewport.add_child(tilt)
	_turntable = Node3D.new()
	tilt.add_child(_turntable)
	_weapon = WeaponVisual.new()
	_weapon.position.y = -0.36
	_turntable.add_child(_weapon)
	_flash = ColorRect.new()
	_flash.color = Color.TRANSPARENT
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	var flash_layer := CanvasLayer.new()
	flash_layer.add_child(_flash)
	_viewport.add_child(flash_layer)


func _refresh() -> void:
	_gold_label.text = "Ouro: %d" % Inventory.gold
	UiStyle.clear(_items_grid)
	for item: Dictionary in _candidates():
		var slot := ItemSlot.create(item)
		slot.show_worn = true
		slot.selected = is_same(item, _item)
		slot.show_worn = true
		slot.pressed.connect(select.bind(item))
		_items_grid.add_child(slot)
	_refresh_view()
	UiStyle.clear(_costs)
	_protect.hide()
	_risk_label.text = ""
	_change_label.text = ""
	_forge_button.disabled = true
	if _item.is_empty():
		_name_label.text = "Nada para refinar"
		return
	_name_label.text = ItemStats.full_name(_item)
	_name_label.add_theme_color_override("font_color", ItemStats.color(_item))
	var step := Forge.next_step(_item)
	if step.is_empty():
		_change_label.text = "Este item já está no refino máximo (+%d)." % _item["level"]
		return
	var now := ItemStats.totals(_item)
	var next := ItemStats.totals(_item, int(_item["level"]) + 1)
	var changes: Array[String] = []
	for stat: String in now:
		if next[stat] != now[stat]:
			changes.append("%s %s para %s" % [ItemStats.STATS[stat][0], ItemStats.format(stat, now[stat]), ItemStats.format(stat, next[stat])])
	_change_label.text = "De +%d para +%d:  %s" % [_item["level"], _item["level"] + 1, ",  ".join(changes)]
	_add_cost("gold", "Ouro", Inventory.gold, int(step["gold_cost"]))
	for id in Forge.materials_for(step):
		_add_cost(id, GameDatabase.get_material_by_id(id)["name"], Inventory.material_count(id), 1)
	var risk := Forge.levels_at_risk(step)
	_risk_label.text = "Chance de sucesso: %d%%." % roundi(step["success_rate"] * 100.0)
	if risk > 0:
		_risk_label.text += " Se falhar, perde %d nível." % risk if risk == 1 else " Se falhar, perde %d níveis." % risk
		var amulets := Inventory.material_count(Forge.PROTECTION)
		_protect.show()
		_protect.text = "Usar Amuleto de Proteção (tem %d)" % amulets
		_protect.disabled = amulets == 0
		if amulets == 0:
			_protect.button_pressed = false
	elif step["success_rate"] < 1.0:
		_risk_label.text += " Se falhar, o nível não muda."
	_forge_button.disabled = Forge.problem(_item) != ""


func _refresh_view() -> void:
	var is_weapon := not _item.is_empty() and Inventory.slot_of(_item) == "weapon"
	_view.visible = is_weapon
	_preview_row.visible = is_weapon
	for i in PREVIEW_LEVELS.size():
		(_preview_row.get_child(i + 1) as Button).set_pressed_no_signal(PREVIEW_LEVELS[i] == _preview_level)
	if is_weapon:
		_weapon.show_item(_item, _preview_level)
		WeaponVisual.update_halo(_halo, _weapon.level)


func _add_cost(icon: String, what: String, owned: int, needed: int) -> void:
	ItemIcon.labeled(_costs, icon, "%s: %d (você tem %d)" % [what, needed, owned], UiStyle.GOOD if owned >= needed else UiStyle.BAD)
