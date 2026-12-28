class_name Escort
extends Node3D
## Escolta: alguém que segue o herói por um caminho com emboscadas. Este nó é a própria pessoa. Ela anda pelas
## pegadas do herói, se encolhe durante a luta e, sem vida, só se ajoelha por um instante: a escolta nunca falha.
## O caminho, as falas e as emboscadas vêm de "escorts" em maps.json.

signal finished

enum State { OFF, WAITING, FOLLOWING, AMBUSHED, DONE }

const NPC_BODY := "res://scenes/characters/npc_base.tscn"
const LOOK := "npc_ilvane_home"
## A que distância do herói ela começa a andar, e a que distância para.
const JOIN_REACH := 6.0
const FOLLOW_GAP := 2.5
## Quão perto de um ponto do caminho o herói precisa passar.
const STEP_REACH := 11.0
## Mais longe do que isto, ela aparece ao lado do herói; mais longe ainda, ele foi embora e ela espera.
const LOST := 24.0
const LEFT_BEHIND := 70.0
const TRAIL_STEP := 0.7
const WALK_ANIMATION := 0.975
const JOG_ANIMATION := 5.36
## Golpes que ela aguenta antes de se ajoelhar.
const HITS := 9.0
const KNEEL_TIME := 3.0
const AMBUSH_DELAY := 1.4
const AMBUSH_REACH := 60.0
## Perto dela, o orvalho cura o herói aos poucos: parte da vida por segundo.
const COMFORT := 0.01
const COMFORT_REACH := 7.0
## Gotas do Orvalho a mais para quem não a deixou cair nenhuma vez.
const PERFECT_PRIZE := 3
const STEP_COUNTER := "%s_step"

var data := {}
var state := State.OFF
var life := 1.0
## Ponto do caminho já alcançado, e quantas emboscadas já passaram.
var step := 0
var beaten := 0
var monsters: Array[Monster] = []

var _map: GameMap
var _character: CharacterModel
var _bubble: SpeechBubble
var _label := Label3D.new()
var _trail: Array[Vector3] = []
var _yaw := 0.0
var _kneel_left := 0.0
var _has_fallen := false
var _until_check := 0.0
var _until_call := 0.0
var _until_ambush := 0.0
var _until_leave := INF


static func create(map: GameMap, escort: Dictionary) -> Escort:
	var node := Escort.new()
	node.data = escort
	node.name = escort["id"]
	node._map = map
	return node


func _ready() -> void:
	# O corpo vem da cena dos NPCs, sem o que serve para conversar.
	var npc: Node = load(NPC_BODY).instantiate()
	_character = npc.get_node("Character")
	npc.remove_child(_character)
	npc.free()
	_character.owner = null
	NpcLooks.apply(LOOK, _character)
	add_child(_character)
	NpcLooks.finish(LOOK, _character)
	_bubble = SpeechBubble.add_to(self)
	_label.text = data["who"]
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = UiStyle.font_size(44)
	_label.outline_size = 14
	_label.pixel_size = 0.005
	_label.modulate = ElfKit.DEW
	_label.position.y = 2.0
	add_child(_label)
	Steampunk.add_halo(self, Vector3(0, 1.2, 0), ElfKit.DEW, 1.5)
	hide()
	_map.player.combat.player_died.connect(_on_player_died)
	_check()


## Verdadeiro enquanto ela anda por aí no lugar do NPC parado.
func replaces(npc_id: String) -> bool:
	return data["npc"] == npc_id and state != State.OFF


## A missão está ativa, esta é a etapa dela e o que vinha antes já foi feito.
func is_due() -> bool:
	var quest := GameDatabase.get_quest_by_id(data["quest"])
	if not QuestLog.progress.has(quest["id"]):
		return false
	for i in quest["objectives"].size():
		if quest["objectives"][i]["target_id"] == data["id"]:
			return not QuestLog.is_objective_done(quest, i)
		if not QuestLog.is_objective_done(quest, i):
			return false
	return false


## Para onde o herói deve ir: até ela, ou até o próximo trecho perigoso. Nulo durante a luta.
func next_point() -> Variant:
	match state:
		State.OFF:
			return _start_point() if not data["route"].is_empty() else null
		State.WAITING:
			return Vector2(global_position.x, global_position.z)
		State.FOLLOWING:
			var ambush := _next_ambush()
			return _route_point(int(ambush["at"]) if not ambush.is_empty() else (data["route"] as Array).size() - 1)
	return null


func _route_point(index: int) -> Vector2:
	return Vector2(data["route"][index][0], data["route"][index][1])


func _next_ambush() -> Dictionary:
	return data["ambushes"][beaten] if beaten < (data["ambushes"] as Array).size() else {}


## Quem sai do mapa ou cai recomeça da última emboscada vencida.
func _start_point() -> Vector2:
	var done: int = HeroProgress.counters.get(STEP_COUNTER % data["id"], 0)
	if done > 0:
		return _route_point(int(data["ambushes"][done - 1]["at"]))
	for npc: Dictionary in _map.map["npcs"]:
		if npc["id"] == data["npc"]:
			return Vector2(npc["pos"][0], npc["pos"][2])
	return _route_point(0)


func _check() -> void:
	if state == State.OFF and is_due() and _map.player.input_enabled:
		_wait_at_checkpoint()
		_map._update_npcs()
	elif state in [State.WAITING, State.FOLLOWING, State.AMBUSHED] and not is_due():
		_vanish()


func _wait_at_checkpoint() -> void:
	beaten = HeroProgress.counters.get(STEP_COUNTER % data["id"], 0)
	step = int(data["ambushes"][beaten - 1]["at"]) if beaten > 0 else 0
	var at := _start_point()
	position = _map.ground_point([at.x, 0.0, at.y])
	life = 1.0
	_wait()


func _wait() -> void:
	state = State.WAITING
	_trail.clear()
	_until_call = 0.0
	_character.play("Idle")
	_allow_ride(true)
	show()


func _allow_ride(value: bool) -> void:
	_map.player.can_ride = value and _map.is_town()
	_map.player.ride_block = "%s vai a pé. Caminhe com ela" % data["who"] if not value else "Aqui dentro não dá para montar"
	if not value:
		_map.player.dismount()


func _physics_process(delta: float) -> void:
	_until_check -= delta
	if _until_check <= 0.0:
		_until_check = 0.3
		_check()
	if state == State.OFF:
		return
	rotation.y = lerp_angle(rotation.y, _yaw, 1.0 - exp(-9.0 * delta))
	var hero := _map.player.global_position
	var gap := _flat(hero - global_position)
	match state:
		State.WAITING:
			_run_waiting(delta, hero, gap)
		State.FOLLOWING:
			_run_following(delta, hero, gap)
		State.AMBUSHED:
			_run_ambush(delta, hero)
		State.DONE:
			_until_leave -= delta
			if _until_leave <= 0.0 and (not data.get("stays", false) or data["quest"] in QuestLog.completed):
				_vanish()
	if state in [State.FOLLOWING, State.AMBUSHED] and gap < COMFORT_REACH and not _map.player.health.is_dead():
		_map.player.health.heal(_map.player.health.maximum * COMFORT * delta)


static func _flat(offset: Vector3) -> float:
	return Vector2(offset.x, offset.z).length()


# --- Caminhada -------------------------------------------------------------------------------


func _run_waiting(delta: float, hero: Vector3, gap: float) -> void:
	_until_call -= delta
	if gap < 20.0:
		_look_at(hero)
		if _until_call <= 0.0:
			_until_call = 9.0
			_bubble.say("Aqui! Vamos juntos.")
	if gap < JOIN_REACH and _map.player.input_enabled and not _map.player.health.is_dead():
		state = State.FOLLOWING
		_allow_ride(false)
		_map.hud.show_banner("Escolta\n%s" % data["goal"])
		if step == 0:
			_say_line(0)


func _run_following(delta: float, hero: Vector3, gap: float) -> void:
	if gap > LEFT_BEHIND:
		_map.hud.show_notice("%s ficou esperando por você" % data["who"])
		_wait()
		return
	if _map.player.is_on_floor() and (_trail.is_empty() or _trail[-1].distance_to(hero) > TRAIL_STEP):
		_trail.append(hero)
	if gap > LOST:
		_appear_beside(hero)
	_follow(delta, gap)
	_advance(hero)


## Anda pelas pegadas do herói, no passo dele; se ficou para trás, corre.
func _follow(delta: float, gap: float) -> void:
	if gap < FOLLOW_GAP or _trail.is_empty():
		_trail = _trail.slice(-3)
		_animate(0.0)
		return
	var pace := Vector2(_map.player.velocity.x, _map.player.velocity.z).length()
	var speed := clampf(maxf(pace * 1.05, 3.4) * (1.35 if gap > 5.0 else 1.0), 3.0, 12.0)
	var left := speed * delta
	var from := global_position
	while left > 0.0 and not _trail.is_empty():
		var way := _trail[0] - global_position
		if way.length() <= left:
			global_position = _trail.pop_front()
			left -= way.length()
		else:
			global_position += way.normalized() * left
			left = 0.0
	var moved := global_position - from
	if _flat(moved) > 0.001:
		_yaw = atan2(moved.x, moved.z)
	_animate(speed)


func _animate(speed: float) -> void:
	if speed < 0.2:
		_character.play("Idle")
	elif speed < 2.4:
		_character.play("Walk", speed / WALK_ANIMATION)
	else:
		_character.play("Jog_Fwd", speed / JOG_ANIMATION)


func _appear_beside(hero: Vector3) -> void:
	SkillFx.burst(self, global_position + Vector3.UP, "leaf", ElfKit.DEW, 12)
	_trail.clear()
	global_position = _map.ground_point([hero.x + 1.4, 0.0, hero.z + 1.4]) if _map.terrain != null else hero + Vector3(1.4, 0, 1.4)
	reset_physics_interpolation()
	SkillFx.burst(self, global_position + Vector3.UP, "leaf", ElfKit.DEW, 12)


## O caminho avança com o herói. Uma emboscada nunca é pulada: quem corta caminho a encontra mais adiante.
func _advance(hero: Vector3) -> void:
	var here := Vector2(hero.x, hero.z)
	var last := (data["route"] as Array).size() - 1
	var reached := step
	for i in range(step + 1, last + 1):
		if here.distance_to(_route_point(i)) < STEP_REACH:
			reached = i
	if reached == step and step < last:
		return
	var ambush := _next_ambush()
	if not ambush.is_empty() and reached >= int(ambush["at"]):
		step = int(ambush["at"])
		_start_ambush(ambush)
		return
	for i in range(reached, step, -1):
		if _say_line(i):
			break
	step = reached
	if step == last and Vector2(global_position.x, global_position.z).distance_to(_route_point(last)) < STEP_REACH:
		_finish()


func _say_line(index: int) -> bool:
	var line: String = data["lines"].get(str(index), "")
	if line != "":
		_say(line)
	return line != ""


func _say(line: String) -> void:
	_bubble.say(line, 5.5)
	_map.hud.chat.add_dialogue(data["who"], line)


func _look_at(point: Vector3) -> void:
	_yaw = atan2(point.x - global_position.x, point.z - global_position.z)


# --- Emboscadas ------------------------------------------------------------------------------


func _start_ambush(ambush: Dictionary) -> void:
	state = State.AMBUSHED
	life = 1.0
	_kneel_left = 0.0
	_until_ambush = AMBUSH_DELAY
	_say(ambush["before"])
	_map.auto_travel.stop()
	_character.play("Crouch_Idle")
	Sfx.play("rumble", self, -10.0)
	_map.hud.show_banner("Emboscada!\nProteja %s" % data["who"])


func _run_ambush(delta: float, hero: Vector3) -> void:
	if _until_ambush > 0.0:
		_until_ambush -= delta
		if _until_ambush <= 0.0:
			_call_monsters()
		return
	if _kneel_left > 0.0:
		_kneel_left -= delta
		if _kneel_left <= 0.0:
			life = 0.5
			_character.play("Crouch_Idle")
	# Encolhida, ela ainda se arrasta para perto do herói.
	var way := (hero - global_position) * Vector3(1, 0, 1)
	if _kneel_left <= 0.0 and way.length() > 7.0:
		var next := global_position + way.normalized() * 3.2 * delta
		if _map.detail.is_open(Vector2(next.x, next.z)):
			global_position = _map.ground_point([next.x, 0.0, next.z])
		_yaw = atan2(way.x, way.z)
		_character.play("Crouch_Fwd")
	elif _kneel_left <= 0.0:
		_character.play("Crouch_Idle")
	monsters = monsters.filter(func(monster: Variant) -> bool: return is_instance_valid(monster) and monster.is_alive())
	_map.hud.track_event("Proteja %s" % data["who"] if _kneel_left <= 0.0 else "%s se ajoelhou" % data["who"], life)
	_map.hud.note_boss("Inimigos: %d" % monsters.size())
	if monsters.is_empty():
		_win_ambush()


func _call_monsters() -> void:
	var ids: Array = _next_ambush()["monsters"]
	for i in ids.size():
		var id: String = ids[i]
		var monster := MonsterSpawner.create(id, global_position, AMBUSH_REACH, maxi(PlayerSession.level, int(GameDatabase.get_monster_by_id(id)["level"])))
		monster.hunt(AMBUSH_REACH)
		# Um em cada dois dos que lutam de perto vai atrás dela.
		if i % 2 == 0 and not Monster.BEHAVIORS[id].has("projectile"):
			monster.prey = self
		monster.position = _open_point(TAU * i / ids.size()) + Vector3.UP * 0.1
		monster.died.connect(_map._on_monster_died)
		_map.add_child(monster)
		monsters.append(monster)
		Vfx.shockwave(self, monster.position, 1.8, Color(0.55, 0.3, 1.0, 0.9), 0.5)
		SkillFx.burst(self, monster.position + Vector3.UP * 0.6, "steam", Color(0.4, 0.3, 0.55, 0.7), 8)


func _open_point(angle: float) -> Vector3:
	for i in 24:
		var way := Vector2.from_angle(angle + i * 0.41) * randf_range(8.0, 11.5)
		var at := Vector2(global_position.x + way.x, global_position.z + way.y)
		if _map.detail.is_open(at):
			return _map.ground_point([at.x, 0.0, at.y])
	return global_position + Vector3(0, 0, 4)


func can_be_hit() -> bool:
	return state == State.AMBUSHED and _kneel_left <= 0.0


## Cada golpe tira a mesma parte da vida, seja qual for o nível.
func take_hit(_damage: float) -> void:
	if not can_be_hit():
		return
	life = maxf(0.0, life - 1.0 / HITS)
	_character.set_flash(0.6)
	create_tween().tween_callback(_character.set_flash.bind(0.0)).set_delay(0.09)
	Sfx.play("hurt", self, -14.0)
	if life > 0.0:
		return
	_has_fallen = true
	_kneel_left = KNEEL_TIME
	_character.play("Fixing_Kneeling")
	_bubble.say("Só um instante...", 2.6)


func _win_ambush() -> void:
	_map.hud.hide_boss()
	_say(_next_ambush()["after"])
	beaten += 1
	HeroProgress.counters[STEP_COUNTER % data["id"]] = beaten
	life = 1.0
	_kneel_left = 0.0
	_trail.clear()
	state = State.FOLLOWING
	Sfx.play_ui("shield", self, -14.0)


## O herói caiu ou foi embora: os inimigos somem e ela volta ao último ponto seguro.
func _on_player_died() -> void:
	if state in [State.FOLLOWING, State.AMBUSHED]:
		_clear_monsters()
		_map.hud.hide_boss()
		_wait_at_checkpoint()


func _clear_monsters() -> void:
	for monster: Variant in monsters:
		if is_instance_valid(monster):
			monster.queue_free()
	monsters.clear()


# --- Fim -------------------------------------------------------------------------------------


func _finish() -> void:
	state = State.DONE
	_until_leave = 7.0
	_animate(0.0)
	_look_at(_map.player.global_position)
	_say(data["finish"])
	_allow_ride(true)
	HeroProgress.counters.erase(STEP_COUNTER % data["id"])
	HeroProgress.count("escort")
	SkillFx.burst(self, global_position + Vector3.UP, "star", ElfKit.DEW, 20, 1.4)
	Sfx.play_ui("level_up", self, -10.0)
	if not _has_fallen:
		Inventory.add_drop(LootTable.coins("mat_dew_drop", PERFECT_PRIZE))
		_map.hud.show_notice("%s chegou sem se ajoelhar nenhuma vez: %d Gotas do Orvalho a mais" % [data["who"], PERFECT_PRIZE], UiStyle.GOLD)
	QuestLog.notify("escort", data["id"])
	finished.emit()


func _vanish() -> void:
	_clear_monsters()
	if state == State.AMBUSHED:
		_map.hud.hide_boss()
	_allow_ride(true)
	SkillFx.burst(self, global_position + Vector3.UP, "leaf", ElfKit.DEW, 18, 1.2)
	state = State.OFF
	_until_leave = INF
	hide()
	_map._update_npcs()
