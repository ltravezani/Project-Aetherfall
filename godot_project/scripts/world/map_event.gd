class_name MapEvent
extends Node3D
## Evento de um lugar do mapa: o herói aciona um mecanismo com E, vence o desafio e abre o baú.
## "waves": três ondas de monstros. "giant": um monstro gigante, que chama ajudantes. "hold": ficar perto da
## caldeira até ela esquentar. O que cada um usa vem de "events" em maps.json; os monstros seguem o nível do herói.

signal started
signal finished(won: bool)

enum State { READY, RUNNING, RESTING }

## Segundos até o evento aceitar outro desafio.
const REST := 300.0
## Quem se afasta mais do que isto desiste.
const REACH := 46.0
const ARENA := 13.0
const WAVES: Array[int] = [4, 5, 6]
const WAVE_PAUSE := 2.5
const HOLD_RADIUS := 7.5
const HOLD_TIME := 40.0
const HOLD_INTERVAL := 8.0
const MOST_ATTACKERS := 5
const GIANT_SIZE := 1.35
const GIANT_HEALTH := 2.2
const TONES := {State.READY: Color("#ffc65c"), State.RUNNING: Color("#ff5a36"), State.RESTING: Color("#4a4550")}

var data := {}
var state := State.READY
var monsters: Array[Monster] = []
var giant: Monster
## Parte do desafio já feita, de 0 a 1.
var progress := 0.0
var trigger: CryptObject
var chest: CryptObject

var _map: GameMap
var _wave := 0
var _until_next := 0.0
var _calls := 0
var _label := Label3D.new()
var _lamp := StandardMaterial3D.new()
var _until_label := 0.0
var _zone: MeshInstance3D
var _gears := Steampunk.new()


static func create(map: GameMap, event: Dictionary) -> MapEvent:
	var node := MapEvent.new()
	node.data = event
	node.name = event["id"]
	node._map = map
	node.position = map.ground_point(event["pos"])
	return node


func _ready() -> void:
	_lamp.emission_enabled = true
	_lamp.emission_energy_multiplier = 1.6
	trigger = CryptObject.create(data["id"] + "_trigger", data["verb"], Vector3.ZERO, Vector3(1.5, 2.2, 1.5))
	add_child(trigger)
	trigger.used.connect(start)
	add_child(_gears)
	_build_machine()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = UiStyle.font_size(44)
	_label.outline_size = 14
	_label.pixel_size = 0.0075
	_label.position.y = _label_height()
	_label.visibility_range_end = 34.0
	add_child(_label)
	_map.player.combat.player_died.connect(cancel)
	_set_state(State.RESTING if rest_left() > 0.0 else State.READY)


func _build_machine() -> void:
	match data["machine"]:
		"siren":
			_build_siren()
		"organ":
			_build_organ()
		"boiler":
			_build_boiler()
		"moon":
			_build_moon()
		"drum":
			_build_drum()


func _label_height() -> float:
	return 4.1


## Nome sobre o mecanismo.
func _title() -> String:
	return "Evento: %s" % data["name"]


func rest_left() -> float:
	return maxf(0.0, (PlayerSession.event_rest.get(data["id"], 0) - Time.get_ticks_msec()) / 1000.0)


## O nível do herói, sem passar dos limites do mapa.
func level() -> int:
	var lowest := int(GameDatabase.get_monster_by_id(data["monster_id"])["level"])
	return clampi(_map.player.combat.level, lowest, int(_map.map["level_range"][1]))


func _set_state(next: State) -> void:
	state = next
	_lamp.albedo_color = TONES[state].darkened(0.3)
	_lamp.emission = TONES[state]
	_lamp.emission_energy_multiplier = 0.1 if state == State.RESTING else 1.1
	trigger.set_usable(state == State.READY)
	_update_label()


func _update_label() -> void:
	_label.modulate = UiStyle.GOLD if state != State.RESTING else UiStyle.DIM
	_label.text = _title()
	if state == State.RESTING:
		_label.text += "\nVolta em %d min" % ceili(rest_left() / 60.0)


func _process(delta: float) -> void:
	_until_label -= delta
	if _until_label <= 0.0:
		_until_label = 1.0
		if state == State.RESTING:
			_update_label()
			if rest_left() <= 0.0:
				_set_state(State.READY)


func _physics_process(delta: float) -> void:
	if state != State.RUNNING:
		return
	var away := _flat(_map.player.global_position - global_position)
	if away > REACH:
		_map.hud.show_notice("Você se afastou, e o desafio terminou")
		cancel()
		return
	match data["kind"]:
		"waves":
			_run_waves(delta)
		"giant":
			_run_giant()
		"hold":
			_run_hold(delta, away)


# --- Começo e fim ----------------------------------------------------------------------------


func start() -> void:
	if state != State.READY:
		return
	_set_state(State.RUNNING)
	progress = 0.0
	_wave = 0
	_calls = 0
	_until_next = 1.0
	_map.hud.show_banner("%s\n%s" % [data["name"], data["goal"]])
	Sfx.play("roar" if data["kind"] == "giant" else "anvil", self, -4.0)
	SkillFx.burst(self, global_position + Vector3.UP * 2.0, "steam", Color(0.95, 0.9, 0.85, 0.6), 16, 1.6)
	if data["kind"] == "giant":
		_call_giant()
	elif data["kind"] == "hold":
		_until_next = 2.0
		_show_zone()
	_track()
	started.emit()


## O herói caiu, fugiu ou trocou de mapa: os monstros somem e o evento volta a esperar.
func cancel() -> void:
	if state != State.RUNNING:
		return
	for monster: Variant in monsters:
		if is_instance_valid(monster):
			monster.queue_free()
	_end()
	_set_state(State.READY)
	finished.emit(false)


func _win() -> void:
	_end()
	PlayerSession.event_rest[data["id"]] = Time.get_ticks_msec() + int(REST * 1000.0)
	_set_state(State.RESTING)
	_map.hud.show_banner("%s\nDesafio vencido" % data["name"])
	Sfx.play_ui("level_up", self, -8.0)
	var is_first: bool = HeroProgress.counters.get(data["id"], 0) == 0
	HeroProgress.count(data["id"])
	HeroProgress.count("event")
	_drop_chest(is_first)
	finished.emit(true)


func _end() -> void:
	monsters.clear()
	giant = null
	if _zone != null:
		_zone.queue_free()
		_zone = null
	_map.hud.hide_boss()
	if data["kind"] == "giant":
		GameAudio.play_music(_map.music)


## O baú cai ao lado do mecanismo. O da primeira vitória vale mais.
func _drop_chest(is_first: bool) -> void:
	var at := _open_point(3.5, 3.5)
	var prize_level := level()
	chest = _map.add_chest("%s_chest" % data["id"], at, 0.0, func() -> Array[Dictionary]: return LootTable.event_reward(prize_level, is_first, data["kind"] == "giant"), false, true)
	SkillFx.burst(self, at + Vector3.UP * 0.6, "star", Color("#ffd257"), 18, 1.4)
	SkillFx.dust_ring(self, at, 1.4)


func _track() -> void:
	var text: String = data["name"]
	if data["kind"] == "waves":
		text = "Onda %d de %d" % [maxi(_wave, 1), WAVES.size()]
	elif data["kind"] == "giant":
		text = giant.display_name()
	_map.hud.track_event(text, progress)


# --- Os três desafios ------------------------------------------------------------------------


func _run_waves(delta: float) -> void:
	_until_next -= delta
	if monsters.is_empty() and _until_next <= 0.0:
		if _wave == WAVES.size():
			_win()
			return
		_wave += 1
		for i in WAVES[_wave - 1]:
			var is_leader := _wave == WAVES.size() and i == 0
			_call(data["monster_id"], ElitePower.POWERS.keys().pick_random() if is_leader else "")
		_map.hud.show_notice("Onda %d de %d" % [_wave, WAVES.size()], UiStyle.GOLD)
		_track()


func _run_giant() -> void:
	if giant == null or not giant.is_alive():
		return
	progress = giant.health.current / giant.health.maximum
	_map.hud.track_event(giant.display_name(), progress)
	# Com dois terços e um terço da vida, ele chama ajuda.
	if _calls < 2 and progress < (0.66 if _calls == 0 else 0.33):
		_calls += 1
		_map.hud.show_notice("%s chama ajuda" % data["giant_name"])
		Sfx.play("roar", giant, -4.0)
		for i in 2:
			_call(data["helper_id"])


func _run_hold(delta: float, away: float) -> void:
	var is_inside := away < HOLD_RADIUS
	progress = clampf(progress + delta / HOLD_TIME * (1.0 if is_inside else -0.35), 0.0, 1.0)
	(_zone.material_override as StandardMaterial3D).emission_energy_multiplier = 1.8 if is_inside else 0.5
	_map.hud.track_event(data["name"] if is_inside else data.get("stay", "Volte para perto da caldeira"), progress)
	if progress >= 1.0:
		_win()
		return
	_until_next -= delta
	if _until_next <= 0.0:
		_until_next = HOLD_INTERVAL
		for i in 2:
			if monsters.size() < MOST_ATTACKERS:
				_call(data["monster_id"])


func _call_giant() -> void:
	giant = _create(data["monster_id"], "armored")
	giant.data["name"] = data["giant_name"]
	giant.data["hp"] *= GIANT_HEALTH
	giant.data["xp"] = int(giant.data["xp"] * 1.5)
	giant.grow(GIANT_SIZE)
	_place(giant)
	progress = 1.0
	GameAudio.play_music("ignis")


func _call(id: String, power := "") -> void:
	_place(_create(id, power))


func _create(id: String, power: String) -> Monster:
	var monster := MonsterSpawner.create(id, global_position, REACH, level(), power)
	monster.hunt(REACH * 1.5)
	return monster


func _place(monster: Monster) -> void:
	monster.position = _open_point(ARENA * 0.7, ARENA * 1.25) + Vector3.UP * 0.1
	monster.died.connect(_on_monster_died)
	_map.add_child(monster)
	monsters.append(monster)
	Vfx.shockwave(self, monster.position, 1.8, Color(TONES[State.RUNNING], 0.9), 0.5)


func _on_monster_died(monster: Monster) -> void:
	_map._on_monster_died(monster)
	if state != State.RUNNING:
		return
	monsters.erase(monster)
	if monster == giant:
		_win()
	elif data["kind"] == "waves" and monsters.is_empty():
		progress = float(_wave) / WAVES.size()
		_until_next = WAVE_PAUSE
		_track()


## Lugar livre em volta do mecanismo, em que o herói também chega.
func _open_point(nearest: float, farthest: float) -> Vector3:
	var start := randf() * TAU
	for i in 40:
		var way := Vector2.from_angle(start + i * 2.4) * randf_range(nearest, farthest)
		var at := Vector2(global_position.x + way.x, global_position.z + way.y)
		if _map.detail.is_open(at):
			return _map.ground_point([at.x, 0.0, at.y])
	return global_position + Vector3(0, 0, nearest)


static func _flat(offset: Vector3) -> float:
	return Vector2(offset.x, offset.z).length()


# --- Mecanismos ------------------------------------------------------------------------------


func _part(tool: SurfaceTool, color: Color) -> MeshInstance3D:
	return MeshKit.instance(trigger, tool, Steampunk.metal_material(color))


func _lamp_at(at: Vector3, size := 0.16) -> void:
	var glass := MeshKit.begin()
	MeshKit.lathe(glass, [Vector2(0, -size), Vector2(size, -size * 0.4), Vector2(size, size * 0.4), Vector2(0, size)], 10, Color.WHITE, at)
	MeshKit.instance(trigger, glass, _lamp)


func _gear(radius: float, teeth: int, at: Vector3, color: Color, speed: float) -> void:
	_gears.add_gear(radius, teeth, 0.12, color, speed).position = at


## Sirene a vapor: poste com duas cornetas, engrenagem e lâmpada.
func _build_siren() -> void:
	var iron := MeshKit.begin()
	MeshKit.lathe(iron, [Vector2(0.62, 0.0), Vector2(0.62, 0.14), Vector2(0.34, 0.24), Vector2(0.2, 0.5), Vector2(0.13, 0.7), Vector2(0.11, 2.6), Vector2(0.0, 2.62)], 12)
	MeshKit.box(iron, Transform3D(Basis.IDENTITY, Vector3(0, 1.25, 0.12)), Vector3(0.56, 0.7, 0.36))
	_part(iron, Steampunk.IRON)
	var brass := MeshKit.begin()
	MeshKit.lathe(brass, [Vector2(0.18, 2.5), Vector2(0.24, 2.6), Vector2(0.18, 2.7), Vector2(0.0, 2.75)], 12)
	MeshKit.hoop(brass, Vector3(0, 1.25, 0.32), 0.2, 0.03)
	MeshKit.tube(brass, [Vector3(0.3, 1.2, 0.12), Vector3(0.52, 1.2, 0.12), Vector3(0.52, 1.52, 0.12)], [0.03, 0.03, 0.045], 7)
	_part(brass, Steampunk.BRASS)
	for side: float in [-1.0, 1.0]:
		var horn := MeshKit.begin()
		MeshKit.lathe(horn, [Vector2(0.06, 0.0), Vector2(0.08, 0.3), Vector2(0.14, 0.62), Vector2(0.27, 0.85), Vector2(0.42, 0.95), Vector2(0.36, 0.92), Vector2(0.1, 0.6), Vector2(0.0, 0.5)], 16)
		var node := _part(horn, Steampunk.COPPER)
		node.position = Vector3(side * 0.05, 2.45, 0.0)
		node.rotation = Vector3(0.15, 0.0, -side * 1.35)
	_gear(0.3, 10, Vector3(0, 1.25, 0.36), Steampunk.COPPER, 0.8)
	_lamp_at(Vector3(0, 2.92, 0), 0.17)


## Realejo do teatro: armário entalhado, tubos de latão e manivela.
func _build_organ() -> void:
	var wood := MeshKit.begin()
	MeshKit.box(wood, Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)), Vector3(1.7, 0.2, 1.0))
	MeshKit.box(wood, Transform3D(Basis.IDENTITY, Vector3(0, 0.75, 0)), Vector3(1.45, 1.1, 0.8))
	MeshKit.box(wood, Transform3D(Basis.IDENTITY, Vector3(0, 1.36, 0)), Vector3(1.62, 0.14, 0.94))
	MeshKit.instance(trigger, wood, Surface.wood(Color("#4a2a22")))
	var pipes := MeshKit.begin()
	for i in 7:
		var tall := 1.35 - absf(i - 3) * 0.2
		var at := Vector3((i - 3) * 0.2, 1.42, -0.12)
		MeshKit.lathe(pipes, [Vector2(0.03, 0.0), Vector2(0.075, 0.14), Vector2(0.075, tall), Vector2(0.095, tall + 0.03), Vector2(0.0, tall - 0.02)], 10, Color.WHITE, at)
	MeshKit.hoop(pipes, Vector3(0, 0.78, 0.41), 0.34, 0.035)
	MeshKit.tube(pipes, [Vector3(0.72, 0.8, 0), Vector3(0.95, 0.8, 0), Vector3(0.95, 1.06, 0), Vector3(1.12, 1.06, 0)], [0.03, 0.03, 0.03, 0.05], 7)
	for side: float in [-1.0, 1.0]:
		MeshKit.tube(pipes, [Vector3(side * 0.74, 0.2, 0.41), Vector3(side * 0.74, 1.3, 0.41)], [0.045, 0.045], 7)
	_part(pipes, Steampunk.BRASS)
	_gear(0.28, 10, Vector3(0, 0.78, 0.45), Steampunk.COPPER, 0.7)
	_gear(0.16, 7, Vector3(0.36, 0.52, 0.45), Steampunk.BRASS, -1.2)
	_lamp_at(Vector3(-0.62, 1.58, 0.25), 0.13)
	_lamp_at(Vector3(0.62, 1.58, 0.25), 0.13)


## Caldeira da caravana, com a fornalha que acende e a válvula ao lado.
func _build_boiler() -> void:
	var iron := MeshKit.begin()
	MeshKit.lathe(iron, [Vector2(0.86, 0.0), Vector2(0.86, 0.34), Vector2(0.74, 0.4), Vector2(0.0, 0.4)], 16)
	MeshKit.box(iron, Transform3D(Basis.IDENTITY, Vector3(0, 0.82, 0.68)), Vector3(0.7, 0.56, 0.2))
	MeshKit.tube(iron, [Vector3(0.3, 2.3, -0.2), Vector3(0.3, 3.3, -0.2)], [0.13, 0.13], 9)
	_part(iron, Steampunk.IRON)
	var copper := MeshKit.begin()
	MeshKit.lathe(copper, [Vector2(0.72, 0.38), Vector2(0.72, 2.1), Vector2(0.58, 2.42), Vector2(0.28, 2.6), Vector2(0.0, 2.64)], 18)
	_part(copper, Steampunk.COPPER)
	var brass := MeshKit.begin()
	for height: float in [0.6, 1.35, 2.06]:
		MeshKit.hoop(brass, Vector3(0, height, 0), 0.73, 0.045, 0.0, TAU, Basis(Vector3.RIGHT, PI / 2.0))
	MeshKit.hoop(brass, Vector3(0, 1.72, 0.74), 0.2, 0.035)
	MeshKit.hoop(brass, Vector3(0.98, 1.3, 0.1), 0.24, 0.03, 0.0, TAU, Basis(Vector3.UP, PI / 2.0))
	MeshKit.tube(brass, [Vector3(0.7, 1.3, 0.1), Vector3(0.98, 1.3, 0.1)], [0.04, 0.04], 7)
	MeshKit.lathe(brass, [Vector2(0.13, 3.24), Vector2(0.2, 3.3), Vector2(0.2, 3.42), Vector2(0.0, 3.42)], 10, Color.WHITE, Vector3(0.3, 0, -0.2))
	_part(brass, Steampunk.BRASS)
	var fire := MeshKit.begin()
	MeshKit.box(fire, Transform3D(Basis.IDENTITY, Vector3(0, 0.82, 0.79)), Vector3(0.46, 0.3, 0.05))
	MeshKit.lathe(fire, [Vector2(0, 0), Vector2(0.15, 0.0), Vector2(0.0, 0.03)], 12, Color.WHITE, Vector3(0, 1.72, 0.72))
	MeshKit.instance(trigger, fire, _lamp)


## Taça lunar: três raízes prateadas seguram uma bacia com a chama, sob um crescente.
func _build_moon() -> void:
	var stone := MeshKit.begin()
	MeshKit.lathe(stone, [Vector2(1.0, 0.0), Vector2(1.0, 0.16), Vector2(0.78, 0.22), Vector2(0.78, 0.36), Vector2(0.0, 0.36)], 9)
	MeshKit.instance(trigger, stone, ElfKit.stone())
	var roots := MeshKit.begin()
	for i in 3:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 3.0)
		MeshKit.tube(roots, [way * 0.95 + Vector3.UP * 0.1, way * 0.5 + Vector3.UP * 0.7, way * 0.26 + Vector3.UP * 1.1, way * 0.62 + Vector3.UP * 1.6], [0.12, 0.09, 0.08, 0.04], 7)
	MeshKit.instance(trigger, roots, ElfKit.bark())
	var bowl := MeshKit.begin()
	MeshKit.lathe(bowl, [Vector2(0.0, 1.08), Vector2(0.3, 1.14), Vector2(0.62, 1.42), Vector2(0.68, 1.5), Vector2(0.6, 1.48), Vector2(0.0, 1.3)], 16)
	var moon := MeshKit.begin()
	MeshKit.plate(moon, ElfKit.crescent(0.62, 0.42), 0.1, 0.03, Transform3D(Basis.IDENTITY, Vector3(0, 2.9, 0)))
	for tool: SurfaceTool in [bowl, moon]:
		MeshKit.instance(trigger, tool, ElfKit.silver())
	_lamp_at(Vector3(0, 1.72, 0), 0.3)


## Tambor de raiz: um tronco oco com a pele esticada e duas baquetas.
func _build_drum() -> void:
	var trunk := MeshKit.begin()
	MeshKit.lathe(trunk, [Vector2(0.98, 0.0), Vector2(0.74, 0.22), Vector2(0.66, 0.7), Vector2(0.78, 1.12), Vector2(0.7, 1.14)], 13)
	for i in 6:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 6.0 + 0.3)
		MeshKit.tube(trunk, [way * 0.7 + Vector3.UP * 0.5, way * 1.1 + Vector3.UP * 0.18, way * 1.7 + Vector3.DOWN * 0.1], [0.12, 0.13, 0.05], 6)
	MeshKit.instance(trigger, trunk, ElfKit.bark(true))
	var skin := MeshKit.begin()
	MeshKit.lathe(skin, [Vector2(0.76, 1.1), Vector2(0.7, 1.16), Vector2(0.0, 1.18)], 16)
	MeshKit.instance(trigger, skin, MeshKit.matte(Color("#d8c7a0")))
	var ring := MeshKit.begin()
	MeshKit.hoop(ring, Vector3(0, 1.1, 0), 0.78, 0.045, 0.0, TAU, Basis(Vector3.RIGHT, PI / 2.0), 6)
	MeshKit.tube(ring, [Vector3(-0.4, 1.24, 0.2), Vector3(0.3, 1.3, -0.3)], [0.025, 0.03], 5)
	MeshKit.instance(trigger, ring, ElfKit.silver())
	_lamp_at(Vector3(0, 2.1, 0), 0.16)


## Círculo no chão que mostra de onde a caldeira precisa do herói.
func _show_zone() -> void:
	var tool := MeshKit.begin()
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 65:
		var way := Vector2.from_angle(TAU * i / 64.0) * HOLD_RADIUS
		points.append(_map.ground_point([global_position.x + way.x, 0.0, global_position.z + way.y]) - global_position + Vector3.UP * 0.08)
		radii.append(0.07)
	MeshKit.tube(tool, points, radii, 5)
	var look := MeshKit.matte(Color("#ff9a45"), 1.8)
	_zone = MeshKit.instance(self, tool, look)
	_zone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
