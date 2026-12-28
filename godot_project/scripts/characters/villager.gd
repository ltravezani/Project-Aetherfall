class_name Villager
extends Node3D
## Morador das vilas: segue a rotina de village_life.json, comenta a vida e responde a quem o cumprimenta.
## Não barra o caminho do herói.

const WALK_SPEED := 1.35
const RUN_SPEED := 3.6
## Velocidades em que as animações foram feitas.
const WALK_ANIMATION_SPEED := 0.975
const JOG_ANIMATION_SPEED := 4.2
const TURN_SPEED := 7.0
const FOLLOW_DISTANCE := 1.7
const LOOKS := {
	"f1": ["female_peasant", ["female_head", "hair_buns"], Color("#c98d72"), Color("#7a3f22")],
	"f2": ["female_peasant", ["female_head", "hair_buzzed"], Color("#8d95a8"), Color("#2b2422")],
	"f3": ["female_peasant", ["female_head", "hair_long"], Color("#9ab07c"), Color("#b98a4a")],
	"f4": ["female_peasant", ["female_head", "hair_buns"], Color("#b57a94"), Color("#cfc6ba")],
	"f5": ["female_peasant", ["female_head", "hair_long"], Color("#7fa89a"), Color("#4a2a1c")],
	"m1": ["male_peasant", ["male_head", "hair_simpleparted"], Color("#7d86b0"), Color("#d9d2c4")],
	"m2": ["male_peasant", ["male_head", "hair_buzzed", "hair_beard"], Color("#a98a62"), Color("#33241a")],
	"m3": ["male_peasant", ["male_head", "hair_beard"], Color("#8f7f93"), Color("#e6e1d8")],
	"m4": ["male_peasant", ["male_head", "hair_simpleparted"], Color("#93a16a"), Color("#6b3d20")],
	"m5": ["male_peasant", ["male_head", "hair_buzzed"], Color("#79a58a"), Color("#a5642e")],
	"k1": ["female_peasant", ["female_head", "hair_buns"], Color("#e0a04a"), Color("#a8481f")],
	"k2": ["male_peasant", ["male_head", "hair_simpleparted"], Color("#6fa0cf"), Color("#4a2f1c")],
	"g1": ["female_ranger", ["female_head", "hair_buns"], Color("#a0b0d8"), Color("#3a2416")],
	"g2": ["male_ranger", ["male_head", "hair_simpleparted"], Color("#a0b0d8"), Color("#7a5230")],
	"g3": ["male_ranger", ["male_head_hood", "hair_beard"], Color("#8ea6d8"), Color("#8a8a92")],
	"g4": ["female_ranger", ["female_head_hood"], Color("#8ea6d8"), Color("#d8c08a")],
	"r1": ["female_ranger", ["female_head", "hair_long"], Color("#7fc49a"), Color("#c9a15a")],
	"r2": ["male_ranger", ["male_head_hood"], Color("#8fb87a"), Color("#4a2f1c")],
	# Elfos de Ysmerel: também a pele, os enfeites de ElfGear e a cor da capa.
	"e1": ["female_peasant", ["female_head", "hair_long"], Color("#f4c0cc"), Color("#c88a50"), Color("#fff0e4"), ["ears", "heart", "flowers"]],
	"e2": ["male_peasant", ["male_head", "hair_simpleparted"], Color("#9cc88a"), Color("#5a3a24"), Color("#f0ccac"), ["ears", "heart", "leaves"]],
	"e3": ["female_peasant", ["female_head", "hair_buns"], Color("#8cd8c8"), Color("#2e2430"), Color("#d0a080"), ["ears", "heart", "petals"]],
	"e4": ["male_peasant", ["male_head", "hair_beard"], Color("#e8c48c"), Color("#b87038"), Color("#fff0e4"), ["ears", "heart"]],
	"e5": ["female_peasant", ["female_head", "hair_long"], Color("#c0b4f0"), Color("#d8dce4"), Color("#fbeee8"), ["ears", "heart", "circlet", "cape"], Color("#e4dcff")],
	"e6": ["male_ranger", ["male_head", "hair_simpleparted"], Color("#a4d0e4"), Color("#e0bc78"), Color("#fff0e4"), ["ears", "heart"]],
	"e7": ["female_peasant", ["female_head", "hair_buns"], Color("#d8d0b0"), Color("#e8e8ec"), Color("#ecd0b8"), ["ears", "heart", "cape"], Color("#9ac0a0")],
	"e8": ["male_ranger", ["male_head", "hair_buzzed"], Color("#e8a888"), Color("#3a2a24"), Color("#b88464"), ["ears", "heart", "leaves"]],
	"eg1": ["female_ranger", ["female_head", "hair_buns"], Color("#a8dcc8"), Color("#d8b070"), Color("#fff0e4"), ["ears", "heart", "circlet", "leaves", "cape"], Color("#3a8a70")],
	"eg2": ["male_ranger", ["male_head", "hair_simpleparted"], Color("#a8dcc8"), Color("#8a5030"), Color("#f0ccac"), ["ears", "heart", "circlet", "leaves", "cape"], Color("#3a8a70")],
	"eg3": ["female_ranger", ["female_head_hood"], Color("#a8dcc8"), Color("#4a3428"), Color("#d8ac8c"), ["heart", "leaves", "cape"], Color("#3a8a70")],
	"ek1": ["male_peasant", ["male_head", "hair_simpleparted"], Color("#8cd8e8"), Color("#e0b060"), Color("#fff0e4"), ["ears", "heart"]],
	"ek2": ["female_peasant", ["female_head", "hair_buns"], Color("#f8c868"), Color("#a04c2c"), Color("#f4d8c0"), ["ears", "heart", "flowers"]],
	"ek3": ["female_peasant", ["female_head", "hair_long"], Color("#c8b0f0"), Color("#5a4660"), Color("#dccfe4"), ["ears", "heart"]],
	# Semluz que voltaram para casa: a pele ainda lembra a noite, mas o peito já tem luz.
	"d1": ["male_ranger", ["male_head", "hair_beard"], Color("#7a6a98"), Color("#5a3040"), Color("#c0b0cc"), ["ears_dusk", "heart", "cape"], Color("#4c4068")],
	"d2": ["female_peasant", ["female_head", "hair_long"], Color("#8c78a8"), Color("#4c2c44"), Color("#c8b8d0"), ["ears_dusk", "heart", "petals"]],
}
const CHILD_SCALE := 0.66
const CHILD_HEAD := 1.28
## Ato -> animações tocadas enquanto dura; vazio é parado.
const ACTS := {
	"idle": ["Idle"], "talk": ["Idle_Talking"], "work": ["Interact", "Idle"], "pick": ["PickUp_Table", "Idle", "Idle_Talking"], "kneel": ["Fixing_Kneeling"],
	"hammer": ["Sword_Attack"], "train": ["Sword_Attack", "Sword_Idle"], "shoot": ["Pistol_Shoot", "Idle"], "sit": ["Sitting_Idle"], "warm": ["Idle"], "run": ["Idle"], "dance": ["Dance"],
}

var person := {}
var is_child := false
## Quem este morador segue, como uma criança atrás da outra.
var leader: Villager
var is_near := true

var _life: VillageLife
var _path: PackedVector2Array = []
var _step := 0
var _stop := 0
var _wait := 0.0
var _acts: Array = []
var _act := 0
var _act_left := 0.0
var _speed := WALK_SPEED
var _yaw := 0.0
var _greeting := 0.0
var _line := 0
var _bubble: SpeechBubble
var _seat := false

@onready var character: CharacterModel = $Character


## Chame antes de adicionar à cena.
func setup(life: VillageLife, data: Dictionary) -> void:
	_life = life
	person = data
	name = data["name"]
	is_child = (data["look"] as String).trim_prefix("e").begins_with("k")
	var look: Array = LOOKS[data["look"]]
	var model: CharacterModel = $Character
	model.outfit = load(NpcLooks.DIR + look[0] + ".gltf")
	var parts: Array[PackedScene] = []
	for part: String in look[1]:
		parts.append(load(NpcLooks.DIR + part + ".gltf"))
	model.parts = parts
	model.outfit_tint = look[2]
	model.hair_color = look[3]
	if look.size() > 4:
		# Tecido claro e uma cor só, longe do pano grosso de Valen.
		model.outfit_frost = 0.85
		model.parts_tint = look[4]
	_line = randi() % (data["lines"] as Array).size()


func _ready() -> void:
	add_to_group("villagers")
	if is_child:
		character.scale = Vector3.ONE * CHILD_SCALE
		var head := character.skeleton.find_bone("Head")
		character.skeleton.set_bone_pose_scale(head, Vector3.ONE * CHILD_HEAD)
		character.skeleton.skeleton_updated.connect(func() -> void: character.skeleton.set_bone_pose_scale(head, Vector3.ONE * CHILD_HEAD))
	_bubble = SpeechBubble.add_to(self, 1.55 if is_child else 2.15)
	VillagerTools.equip(self, person["tool"])
	var look: Array = LOOKS[person["look"]]
	if look.size() > 5:
		ElfGear.dress(character, look[5], look[6] if look.size() > 6 else Color.WHITE)
	if leader == null:
		var first: Dictionary = person["stops"][0]
		position = _life.on_ground(Vector2(first["at"][0], first["at"][1]))
		_begin_act()
	else:
		position = leader.position + Vector3(0.8, 0, 0.8)


func _physics_process(delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, _yaw, 1.0 - exp(-TURN_SPEED * delta))
	if _greeting > 0.0:
		_greeting -= delta
		if _greeting <= 0.0 and not _acts.is_empty():
			_act_left = 0.0
		return
	if leader != null:
		_follow(delta)
	elif not _path.is_empty():
		_walk(delta)
	elif _wait > 0.0:
		_wait -= delta
		_act_left -= delta
		if _act_left <= 0.0:
			_next_animation()
	elif _seat:
		_stand_up()
	else:
		_go_to_next()


# --- Rotina ----------------------------------------------------------------------------------


func _go_to_next() -> void:
	var from := _stop
	var to := (_stop + 1) % (person["stops"] as Array).size()
	var found: PackedVector2Array = _life.route(self, from, to)
	if found.is_empty():
		# O caminho ainda está sendo procurado.
		_wait = 0.5
		_act_left = 1.0
		return
	_stop = to
	_path = found
	_step = 1
	_speed = RUN_SPEED if person["stops"][to]["act"] == "run" else WALK_SPEED * (0.8 if person["tool"] == "cart" else 1.0)
	_play_walk(_speed)


func _play_walk(speed: float) -> void:
	if speed > 2.2:
		character.play("Jog_Fwd", speed / JOG_ANIMATION_SPEED / (CHILD_SCALE if is_child else 1.0))
	else:
		character.play("Push" if person["tool"] == "cart" else "Walk", speed / WALK_ANIMATION_SPEED / (CHILD_SCALE if is_child else 1.0))


func _walk(delta: float) -> void:
	var here := Vector2(position.x, position.z)
	var way := _path[_step] - here
	if way.length() < 0.12:
		_step += 1
		if _step >= _path.size():
			_path = []
			_begin_act()
		return
	_yaw = atan2(way.x, way.y)
	position = _life.on_ground(here.move_toward(_path[_step], _speed * delta))


func _begin_act() -> void:
	var stop: Dictionary = person["stops"][_stop]
	_wait = stop["seconds"] * randf_range(0.8, 1.25)
	if _wait <= 0.0:
		_go_to_next()
		return
	_acts = ACTS[stop["act"]]
	_act = -1
	if stop["act"] == "sit":
		_seat = _life.sit_down(self)
		if not _seat:
			_acts = ACTS["idle"]
	else:
		var focus := _life.focus_of(self, stop["act"])
		if focus != Vector3.INF:
			look_to(focus)
	_next_animation()


func _next_animation() -> void:
	if _acts.is_empty():
		return
	_act = (_act + 1) % _acts.size()
	var animation: String = _acts[_act]
	var slow := 0.75 if animation == "Sword_Attack" and person["tool"] == "hammer" else 1.0
	character.animation_player.stop()
	character.play(animation, slow)
	_act_left = character.animation_player.get_animation(animation).length / slow
	if animation in ["Idle", "Sword_Idle", "Idle_Talking", "Sitting_Idle", "Fixing_Kneeling", "Dance"]:
		_act_left = randf_range(1.6, 3.2) if _acts.size() > 1 else 60.0
	if is_near and _life.is_close(self, 16.0):
		if person["tool"] == "hammer" and animation == "Sword_Attack":
			_life.later(0.45 / slow, func() -> void: Sfx.play("anvil", self, -22.0, 0.15))


func sit_at(seat: Vector3, yaw: float) -> void:
	position = seat
	_yaw = yaw


func _stand_up() -> void:
	_seat = false
	var stop: Array = person["stops"][_stop]["at"]
	position = _life.on_ground(Vector2(stop[0], stop[1]))
	_go_to_next()


## Corre atrás de quem lidera e para quando ele para.
func _follow(delta: float) -> void:
	var goal := leader.global_position
	var way := Vector2(goal.x - position.x, goal.z - position.z)
	var here := Vector2(position.x, position.z)
	if way.length() > FOLLOW_DISTANCE:
		var speed := minf(RUN_SPEED * 1.04, way.length() * 1.6)
		position = _life.on_ground(here + way.normalized() * speed * delta)
		_yaw = atan2(way.x, way.y)
		_play_walk(maxf(speed, 1.0))
	elif character.animation_player.current_animation != "Idle":
		character.play("Idle")


# --- Conversa --------------------------------------------------------------------------------


func prompt_text() -> String:
	return "cumprimentar %s, %s" % [person["name"], person["job"]]


func interact(player: Node3D) -> void:
	look_to(player.global_position)
	if not _seat:
		character.play("Idle_Talking")
		_greeting = 3.5
	_life.spoke(self, say())


## Mostra a próxima fala sobre a cabeça e a devolve.
func say() -> String:
	var lines: Array = person["lines"]
	_line = (_line + 1) % lines.size()
	_bubble.say(lines[_line])
	return lines[_line]


func is_talking() -> bool:
	return _bubble.is_talking()


func look_to(point: Vector3) -> void:
	_yaw = atan2(point.x - global_position.x, point.z - global_position.z)
	if _seat:
		_yaw = rotation.y
