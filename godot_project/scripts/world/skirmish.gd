class_name Skirmish
extends MapEvent
## Combate de um farol da resistência. O herói escolhe a dificuldade no painel, vence o desafio do lugar e, nas
## dificuldades altas, o capitão que vem no fim. "waves": ondas. "hold": ficar no círculo até o farol carregar.
## "hunt": derrubar todos antes que o tempo acabe. Os números vêm de "skirmish" em combat_and_monsters.json.

const CAPTAIN_HEALTH := 1.6
const CAPTAIN_SIZE := 1.25
const HOLD_BASE := 14.0
const HOLD_PER_WAVE := 8.0
const HUNT_BASE := 40.0
const HUNT_PER_ENEMY := 9.0
const BEAM := Color("#ffcf7a")

var panel: SkirmishPanel
var grade := {}
var grade_index := 0
var allies: Array[ResistanceShooter] = []
var captain: Monster
## Segundos que restam na caçada.
var time_left := 0.0

var _fallen := 0
var _called := 0
var _beam: MeshInstance3D
var _lens := Node3D.new()


static func light(map: GameMap, site: Dictionary, choice: SkirmishPanel) -> Skirmish:
	var node := Skirmish.new()
	node.data = site
	node.name = site["id"]
	node.panel = choice
	node._map = map
	node.position = map.ground_point(site["pos"])
	return node


func _ready() -> void:
	data["verb"] = "acender o farol"
	super()
	panel.chosen.connect(func(index: int) -> void:
		if panel.site == self:
			panel.site = null
			begin(index))


func _title() -> String:
	return data["name"]


func _label_height() -> float:
	return 6.4


## O nível do herói somado ao da dificuldade.
func level() -> int:
	return maxi(_map.player.combat.level, int(GameDatabase.skirmish["min_level"])) + int(grade.get("level", 0))


func start() -> void:
	if state != State.READY:
		return
	panel.site = self
	panel.open(data)


func begin(index: int) -> void:
	if state != State.READY or Skirmishes.problem(index, _map.player.combat.level) != "":
		return
	grade_index = index
	grade = Skirmishes.grades()[index]
	_set_state(State.RUNNING)
	progress = 0.0
	_wave = 0
	_fallen = 0
	_called = 0
	_until_next = 2.0
	time_left = HUNT_BASE + HUNT_PER_ENEMY * _total()
	for i in int(grade["allies"]):
		allies.append(ResistanceShooter.post(_map, _open_point(3.0, 5.0), i + index))
	if data["kind"] == "hold":
		_show_zone()
	_map.hud.show_banner("%s\n%s" % [data["name"], grade["name"]])
	GameAudio.play_music("skirmish")
	Sfx.play("bell", self, 0.0, 0.0)
	_beam.show()
	_track()
	started.emit()


func _total() -> int:
	var total := 0
	for amount: float in grade["waves"]:
		total += int(amount)
	return total


func _physics_process(delta: float) -> void:
	if state != State.RUNNING:
		return
	_lens.rotate_y(delta * 1.4)
	var away := _flat(_map.player.global_position - global_position)
	if away > REACH:
		_map.hud.show_notice("Você se afastou, e o farol apagou")
		cancel()
		return
	if captain != null:
		if captain.is_alive():
			_map.hud.track_event(captain.display_name(), captain.health.current / captain.health.maximum)
		return
	match data["kind"]:
		"waves":
			_run_waves(delta)
		"hold":
			_run_hold(delta, away)
		"hunt":
			_run_hunt(delta)


# --- Os três desafios ------------------------------------------------------------------------


func _run_waves(delta: float) -> void:
	_until_next -= delta
	if not monsters.is_empty() or _until_next > 0.0:
		return
	var waves: Array = grade["waves"]
	if _wave == waves.size():
		_finish_challenge()
		return
	_wave += 1
	for i in int(waves[_wave - 1]):
		_call_enemy()
	_map.hud.show_notice("Onda %d de %d" % [_wave, waves.size()], UiStyle.GOLD)
	_track()


func _run_hold(delta: float, away: float) -> void:
	var is_inside := away < HOLD_RADIUS
	progress = clampf(progress + delta / (HOLD_BASE + HOLD_PER_WAVE * (grade["waves"] as Array).size()) * (1.0 if is_inside else -0.35), 0.0, 1.0)
	(_zone.material_override as StandardMaterial3D).emission_energy_multiplier = 1.8 if is_inside else 0.5
	_map.hud.track_event("Farol carregando" if is_inside else "Volte para o círculo de luz", progress)
	if progress >= 1.0:
		_finish_challenge()
		return
	_until_next -= delta
	if _until_next <= 0.0:
		_until_next = HOLD_INTERVAL * 0.75
		for i in 3:
			if monsters.size() < int(grade["waves"][0]) + 2:
				_call_enemy()


func _run_hunt(delta: float) -> void:
	time_left -= delta
	_until_next -= delta
	if time_left <= 0.0:
		_map.hud.show_notice("O tempo acabou, e os invasores fugiram")
		cancel()
		return
	if _until_next <= 0.0 and _called < _total() and monsters.size() < int(grade["waves"][0]) + 2:
		_until_next = 0.5
		_called += 1
		_call_enemy()
	_map.hud.track_event("Invasores: %d de %d, %d s" % [_fallen, _total(), ceili(time_left)], float(_fallen) / _total())
	if _fallen >= _total():
		_finish_challenge()


## Desafio cumprido: vem o capitão ou o prêmio.
func _finish_challenge() -> void:
	if not grade["captain"]:
		_win()
		return
	captain = _create(data["captain"], "armored")
	captain.data["name"] = data["captain_name"]
	captain.data["hp"] *= CAPTAIN_HEALTH
	captain.grow(CAPTAIN_SIZE)
	_place(captain)
	_map.hud.show_banner("%s\nO capitão do ataque" % data["captain_name"])
	Sfx.play("roar", captain, -2.0)


func _call_enemy() -> void:
	var ids: Array = data["monsters"]
	_call(ids.pick_random(), ElitePower.POWERS.keys().pick_random() if randf() < grade["elite"] else "")


func _create(id: String, power: String) -> Monster:
	var monster := super(id, power)
	monster.strengthen(1.0 + grade["health"], 1.0 + grade["attack"], 1.0 + grade["speed"])
	return monster


func _on_monster_died(monster: Monster) -> void:
	_map._on_monster_died(monster)
	if state != State.RUNNING:
		return
	monsters.erase(monster)
	_fallen += 1
	if monster == captain:
		_win()
	elif data["kind"] == "waves" and monsters.is_empty():
		progress = float(_wave) / (grade["waves"] as Array).size()
		_until_next = WAVE_PAUSE
		_track()


func _track() -> void:
	if data["kind"] == "waves":
		_map.hud.track_event("Onda %d de %d" % [maxi(_wave, 1), (grade["waves"] as Array).size()], progress)


# --- Fim -------------------------------------------------------------------------------------


func _win() -> void:
	# Quem sobrou da luta foge com o capitão.
	for monster: Variant in monsters:
		if is_instance_valid(monster) and monster.is_alive():
			monster.queue_free()
	var prize_level := level()
	var prize := grade
	_end()
	PlayerSession.event_rest[data["id"]] = Time.get_ticks_msec() + int(GameDatabase.skirmish["rest"] * 1000.0)
	_set_state(State.RESTING)
	var is_first := Skirmishes.record(grade_index)
	_map.hud.show_banner("%s\nO farol continua aceso" % data["name"])
	if is_first and grade_index + 1 < Skirmishes.grades().size():
		var next: Dictionary = Skirmishes.grades()[grade_index + 1]
		if Skirmishes.problem(grade_index + 1, _map.player.combat.level) == "":
			_map.hud.show_notice("Nova dificuldade nos faróis: %s" % next["name"], UiStyle.GOLD)
	Sfx.play_ui("level_up", self, -8.0)
	var at := _open_point(3.5, 4.5)
	chest = _map.add_chest("%s_chest" % data["id"], at, 0.0, func() -> Array[Dictionary]: return LootTable.skirmish_reward(prize_level, prize, is_first), false, true)
	SkillFx.burst(self, at + Vector3.UP * 0.6, "star", Color("#ffd257"), 18, 1.4)
	SkillFx.dust_ring(self, at, 1.4)
	finished.emit(true)


func _end() -> void:
	monsters.clear()
	captain = null
	for ally in allies:
		ally.leave()
	allies.clear()
	if _zone != null:
		_zone.queue_free()
		_zone = null
	_map.hud.hide_boss()
	GameAudio.play_music(_map.music)


func _set_state(next: State) -> void:
	super(next)
	if _beam != null:
		_beam.visible = next != State.READY


# --- Farol -----------------------------------------------------------------------------------


## Tripé de ferro com um tambor de lentes no alto e, embaixo, a manivela que o herói gira.
func _build_machine() -> void:
	var iron := MeshKit.begin()
	for i in 3:
		var out := Vector3(cos(TAU * i / 3.0 + PI / 2.0), 0, sin(TAU * i / 3.0 + PI / 2.0))
		MeshKit.tube(iron, [out * 1.25 + Vector3.DOWN * 0.2, out * 0.7 + Vector3.UP * 2.2, out * 0.42 + Vector3.UP * 3.9], [0.13, 0.1, 0.09], 7)
		MeshKit.lathe(iron, [Vector2(0.34, -0.1), Vector2(0.34, 0.12), Vector2(0.16, 0.22), Vector2(0.0, 0.22)], 9, Color.WHITE, out * 1.25)
	MeshKit.lathe(iron, [Vector2(0.62, 3.84), Vector2(0.72, 3.92), Vector2(0.72, 4.06), Vector2(0.0, 4.06)], 16)
	MeshKit.lathe(iron, [Vector2(0.0, 5.72), Vector2(0.1, 5.55), Vector2(0.64, 5.16), Vector2(0.7, 5.02), Vector2(0.0, 5.02)], 16)
	MeshKit.box(iron, Transform3D(Basis.IDENTITY, Vector3(0, 0.7, 0)), Vector3(0.72, 1.4, 0.6))
	_part(iron, Steampunk.IRON.lightened(0.25))
	var brass := MeshKit.begin()
	for height: float in [1.5, 2.9]:
		MeshKit.hoop(brass, Vector3(0, height, 0), 0.98 - height * 0.14, 0.045, 0.0, TAU, Basis(Vector3.RIGHT, PI / 2.0))
	for i in 6:
		var way := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0)) * 0.6
		MeshKit.tube(brass, [way + Vector3.UP * 4.0, way + Vector3.UP * 5.08], [0.035, 0.035], 6)
	MeshKit.hoop(brass, Vector3(0, 0.95, 0.31), 0.2, 0.03)
	MeshKit.tube(brass, [Vector3(0.36, 0.95, 0), Vector3(0.56, 0.95, 0), Vector3(0.56, 1.25, 0), Vector3(0.74, 1.25, 0)], [0.03, 0.03, 0.03, 0.05], 7)
	_part(brass, Steampunk.BRASS)
	_gear(0.27, 10, Vector3(0, 0.95, 0.34), Steampunk.COPPER, 0.8)
	_lens.position.y = 4.55
	trigger.add_child(_lens)
	var glass := MeshKit.begin()
	MeshKit.lathe(glass, [Vector2(0, -0.42), Vector2(0.3, -0.32), Vector2(0.42, 0.0), Vector2(0.3, 0.32), Vector2(0, 0.42)], 12)
	MeshKit.instance(_lens, glass, _lamp)
	# O facho que gira durante o combate e fica aceso depois da vitória.
	var ray := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		MeshKit.quad(ray, Vector3(0, 0.12, side * 0.4), Vector3(0, -0.12, side * 0.4), Vector3(0, -1.7, side * 13.0), Vector3(0, 1.0, side * 13.0), Color(1, 1, 1, 1))
	_beam = MeshKit.instance(_lens, ray, _beam_look())
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.hide()


static func _beam_look() -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.albedo_color = Color(BEAM, 0.16)
	return look
