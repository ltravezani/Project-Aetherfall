class_name Monster
extends CharacterBody3D
## Monstro comum: ronda perto de casa, persegue quem chega perto, avisa o golpe e volta se for longe demais.
## Vida, ataque e nível vêm de combat_and_monsters.json; o ritmo de cada espécie, de BEHAVIORS.

signal died(monster: Monster)

enum State { IDLE, PATROL, CHASE, WIND_UP, RECOVER, RETURN, STUNNED, DEAD }

const BEHAVIORS := {
	"slime_aether": {
		"visual": "res://scenes/monsters/slime_visual.tscn", "patrol_speed": 1.3, "chase_speed": 3.6,
		"aggro": 8.0, "range": 1.5, "wind_up": 0.6, "recover": 1.1, "radius": 0.55, "height": 1.1,
	},
	"goblin_scavenger": {
		"visual": "res://scenes/monsters/goblin_visual.tscn", "patrol_speed": 1.4, "chase_speed": 5.0,
		"aggro": 11.0, "range": 1.5, "wind_up": 0.5, "recover": 0.9, "radius": 0.4, "height": 1.45,
	},
	"ember_skeleton": {
		"visual": "res://scenes/monsters/skeleton_visual.tscn", "patrol_speed": 1.2, "chase_speed": 4.4,
		"aggro": 10.0, "range": 1.6, "wind_up": 0.55, "recover": 0.9, "radius": 0.45, "height": 1.8,
	},
	# Com "projectile", o golpe é uma bola de fogo lançada de longe.
	"ash_cultist": {
		"visual": "res://scenes/monsters/cultist_visual.tscn", "patrol_speed": 1.2, "chase_speed": 4.0,
		"aggro": 13.0, "range": 9.0, "wind_up": 0.8, "recover": 1.5, "radius": 0.4, "height": 1.85, "projectile": true,
	},
	# Com "raises", de tempos em tempos levanta um ajudante em vez de atirar.
	"forge_bonecaller": {
		"visual": "res://scenes/monsters/caller_visual.tscn", "patrol_speed": 1.1, "chase_speed": 3.8,
		"aggro": 13.0, "range": 9.5, "wind_up": 0.9, "recover": 1.6, "radius": 0.45, "height": 2.0, "projectile": true,
		"raises": "ember_skeleton",
	},
	"sylvan_stalker": {
		"visual": "res://scenes/monsters/stalker_visual.tscn", "patrol_speed": 1.6, "chase_speed": 5.4,
		"aggro": 11.0, "range": 1.7, "wind_up": 0.5, "recover": 0.8, "radius": 0.7, "height": 1.3,
	},
	"corrupted_treant": {
		"visual": "res://scenes/monsters/treant_visual.tscn", "patrol_speed": 0.9, "chase_speed": 3.3,
		"aggro": 10.0, "range": 2.4, "wind_up": 0.95, "recover": 1.3, "radius": 0.9, "height": 3.3,
	},
	"frost_lancer": {
		"visual": "res://scenes/monsters/lancer_visual.tscn", "patrol_speed": 1.3, "chase_speed": 4.8,
		"aggro": 11.0, "range": 2.3, "wind_up": 0.55, "recover": 0.9, "radius": 0.45, "height": 2.0,
	},
	"crystal_golem": {
		"visual": "res://scenes/monsters/crystal_golem_visual.tscn", "patrol_speed": 0.8, "chase_speed": 3.2,
		"aggro": 10.0, "range": 2.6, "wind_up": 1.0, "recover": 1.4, "radius": 1.0, "height": 3.2,
	},
	"boss_ignis_cinder_king": {
		"visual": "res://scenes/monsters/ignis_visual.tscn", "patrol_speed": 1.5, "chase_speed": 4.6,
		"aggro": 26.0, "range": 2.6, "wind_up": 0.75, "recover": 0.8, "radius": 1.0, "height": 3.6,
	},
	"clockwork_sentry": {
		"visual": "res://scenes/monsters/sentry_visual.tscn", "patrol_speed": 1.2, "chase_speed": 4.6,
		"aggro": 11.0, "range": 2.0, "wind_up": 0.6, "recover": 0.9, "radius": 0.5, "height": 2.0,
	},
	"boss_hiberna_winter_regent": {
		"visual": "res://scenes/monsters/hiberna_visual.tscn", "patrol_speed": 1.5, "chase_speed": 4.4,
		"aggro": 26.0, "range": 3.0, "wind_up": 0.75, "recover": 0.8, "radius": 1.0, "height": 3.7,
	},
	"thawed_soldier": {
		"visual": "res://scenes/monsters/thawed_soldier_visual.tscn", "patrol_speed": 1.3, "chase_speed": 4.8,
		"aggro": 11.0, "range": 1.9, "wind_up": 0.55, "recover": 0.9, "radius": 0.45, "height": 2.0,
	},
	# "element" muda a cor do disparo e tira dele o dano de fogo.
	"drowned_archer": {
		"visual": "res://scenes/monsters/drowned_archer_visual.tscn", "patrol_speed": 1.2, "chase_speed": 4.4,
		"aggro": 14.0, "range": 10.5, "wind_up": 0.8, "recover": 1.4, "radius": 0.4, "height": 1.9, "projectile": true,
		"element": "water",
	},
	"siege_breaker": {
		"visual": "res://scenes/monsters/siege_breaker_visual.tscn", "patrol_speed": 0.9, "chase_speed": 3.6,
		"aggro": 12.0, "range": 2.8, "wind_up": 1.0, "recover": 1.3, "radius": 0.85, "height": 3.1,
	},
	"royal_guard": {
		"visual": "res://scenes/monsters/royal_guard_visual.tscn", "patrol_speed": 1.3, "chase_speed": 5.0,
		"aggro": 11.0, "range": 2.4, "wind_up": 0.55, "recover": 0.8, "radius": 0.45, "height": 2.1,
	},
	"boss_alaric_thaw_prince": {
		"visual": "res://scenes/monsters/alaric_visual.tscn", "patrol_speed": 1.5, "chase_speed": 4.6,
		"aggro": 27.0, "range": 3.0, "wind_up": 0.75, "recover": 0.8, "radius": 1.0, "height": 3.8,
	},
	"black_sentinel": {
		"visual": "res://scenes/monsters/black_sentinel_visual.tscn", "patrol_speed": 1.3, "chase_speed": 5.0,
		"aggro": 11.0, "range": 2.3, "wind_up": 0.55, "recover": 0.85, "radius": 0.5, "height": 2.2,
	},
	"scout_drone": {
		"visual": "res://scenes/monsters/scout_drone_visual.tscn", "patrol_speed": 1.6, "chase_speed": 5.2,
		"aggro": 14.0, "range": 9.5, "wind_up": 0.75, "recover": 1.3, "radius": 0.5, "height": 2.3, "projectile": true,
		"element": "violet",
	},
	"iron_beetle": {
		"visual": "res://scenes/monsters/iron_beetle_visual.tscn", "patrol_speed": 1.4, "chase_speed": 5.4,
		"aggro": 11.0, "range": 1.9, "wind_up": 0.6, "recover": 0.9, "radius": 0.85, "height": 1.7,
	},
	"slag_beetle": {
		"visual": "res://scenes/monsters/slag_beetle_visual.tscn", "patrol_speed": 1.4, "chase_speed": 5.4,
		"aggro": 12.0, "range": 1.9, "wind_up": 0.6, "recover": 0.85, "radius": 0.85, "height": 1.7,
	},
	"slag_smith": {
		"visual": "res://scenes/monsters/slag_smith_visual.tscn", "patrol_speed": 1.0, "chase_speed": 4.2,
		"aggro": 12.0, "range": 2.8, "wind_up": 0.9, "recover": 1.1, "radius": 0.8, "height": 3.0,
	},
	"glass_stalker": {
		"visual": "res://scenes/monsters/glass_stalker_visual.tscn", "patrol_speed": 1.7, "chase_speed": 5.8,
		"aggro": 12.0, "range": 1.8, "wind_up": 0.48, "recover": 0.75, "radius": 0.75, "height": 1.4,
	},
	"wire_gardener": {
		"visual": "res://scenes/monsters/wire_gardener_visual.tscn", "patrol_speed": 0.9, "chase_speed": 3.8,
		"aggro": 11.0, "range": 2.7, "wind_up": 0.9, "recover": 1.15, "radius": 0.9, "height": 3.3,
	},
	"hour_shade": {
		"visual": "res://scenes/monsters/hour_shade_visual.tscn", "patrol_speed": 1.3, "chase_speed": 4.6,
		"aggro": 14.0, "range": 10.0, "wind_up": 0.75, "recover": 1.25, "radius": 0.45, "height": 2.1, "projectile": true,
		"element": "hour",
	},
	"archive_trilobite": {
		"visual": "res://scenes/monsters/archive_trilobite_visual.tscn", "patrol_speed": 1.0, "chase_speed": 4.4,
		"aggro": 12.0, "range": 2.6, "wind_up": 0.85, "recover": 1.1, "radius": 1.2, "height": 2.6,
	},
	"boss_hand_hours": {
		"visual": "res://scenes/monsters/hand_hours_visual.tscn", "patrol_speed": 1.4, "chase_speed": 4.4,
		"aggro": 25.0, "range": 3.2, "wind_up": 0.8, "recover": 0.85, "radius": 1.1, "height": 4.2,
	},
	"boss_hand_minutes": {
		"visual": "res://scenes/monsters/hand_minutes_visual.tscn", "patrol_speed": 1.5, "chase_speed": 4.8,
		"aggro": 25.0, "range": 3.0, "wind_up": 0.7, "recover": 0.8, "radius": 0.9, "height": 3.8,
	},
	"boss_hand_seconds": {
		"visual": "res://scenes/monsters/hand_seconds_visual.tscn", "patrol_speed": 1.6, "chase_speed": 5.6,
		"aggro": 25.0, "range": 2.6, "wind_up": 0.55, "recover": 0.7, "radius": 0.8, "height": 3.4,
	},
	# Preso ao centro da arena: não persegue.
	"boss_meridian": {
		"visual": "res://scenes/monsters/meridian_visual.tscn", "patrol_speed": 0.0, "chase_speed": 0.0,
		"aggro": 28.0, "range": 3.4, "wind_up": 0.8, "recover": 0.9, "radius": 1.6, "height": 6.6,
	},
	"boss_bell_ringer": {
		"visual": "res://scenes/monsters/bell_ringer_visual.tscn", "patrol_speed": 1.4, "chase_speed": 4.4,
		"aggro": 26.0, "range": 3.4, "wind_up": 0.8, "recover": 0.85, "radius": 1.2, "height": 4.6,
	},
	# Capítulo 4: os Semluz do sul de Ysmerel e a corte de Ithravel.
	"dusk_blade": {
		"visual": "res://scenes/monsters/dusk_blade_visual.tscn", "patrol_speed": 1.4, "chase_speed": 5.4,
		"aggro": 11.0, "range": 1.9, "wind_up": 0.5, "recover": 0.8, "radius": 0.45, "height": 2.0,
	},
	"dusk_archer": {
		"visual": "res://scenes/monsters/dusk_archer_visual.tscn", "patrol_speed": 1.3, "chase_speed": 4.6,
		"aggro": 14.0, "range": 10.5, "wind_up": 0.75, "recover": 1.3, "radius": 0.4, "height": 1.95, "projectile": true,
		"element": "violet",
	},
	"dusk_weaver": {
		"visual": "res://scenes/monsters/dusk_weaver_visual.tscn", "patrol_speed": 1.1, "chase_speed": 4.0,
		"aggro": 14.0, "range": 10.0, "wind_up": 0.9, "recover": 1.5, "radius": 0.45, "height": 2.3, "projectile": true,
		"element": "violet", "raises": "gloom_hound",
	},
	"gloom_hound": {
		"visual": "res://scenes/monsters/gloom_hound_visual.tscn", "patrol_speed": 1.8, "chase_speed": 6.2,
		"aggro": 13.0, "range": 1.7, "wind_up": 0.42, "recover": 0.75, "radius": 0.6, "height": 1.3,
	},
	"rot_treant": {
		"visual": "res://scenes/monsters/rot_treant_visual.tscn", "patrol_speed": 0.9, "chase_speed": 3.8,
		"aggro": 11.0, "range": 2.7, "wind_up": 0.9, "recover": 1.15, "radius": 0.95, "height": 3.5,
	},
	"moon_wisp": {
		"visual": "res://scenes/monsters/moon_wisp_visual.tscn", "patrol_speed": 1.7, "chase_speed": 5.0,
		"aggro": 13.0, "range": 9.0, "wind_up": 0.7, "recover": 1.2, "radius": 0.45, "height": 1.9, "projectile": true,
		"element": "moon",
	},
	"fallen_knight": {
		"visual": "res://scenes/monsters/fallen_knight_visual.tscn", "patrol_speed": 1.3, "chase_speed": 5.2,
		"aggro": 11.0, "range": 2.1, "wind_up": 0.52, "recover": 0.8, "radius": 0.5, "height": 2.2,
	},
	"mirror_maiden": {
		"visual": "res://scenes/monsters/mirror_maiden_visual.tscn", "patrol_speed": 1.2, "chase_speed": 4.6,
		"aggro": 14.0, "range": 10.0, "wind_up": 0.75, "recover": 1.2, "radius": 0.45, "height": 2.2, "projectile": true,
		"element": "moon",
	},
	# Com "still", só anda enquanto o herói anda.
	"living_statue": {
		"visual": "res://scenes/monsters/living_statue_visual.tscn", "patrol_speed": 1.0, "chase_speed": 6.4,
		"aggro": 15.0, "range": 2.6, "wind_up": 0.7, "recover": 1.0, "radius": 0.6, "height": 2.7, "still": true,
	},
	"boss_othrael": {
		"visual": "res://scenes/monsters/othrael_visual.tscn", "patrol_speed": 1.5, "chase_speed": 5.0,
		"aggro": 26.0, "range": 3.2, "wind_up": 0.7, "recover": 0.8, "radius": 1.3, "height": 4.4,
	},
	"boss_castellan": {
		"visual": "res://scenes/monsters/castellan_visual.tscn", "patrol_speed": 1.2, "chase_speed": 4.2,
		"aggro": 18.0, "range": 3.4, "wind_up": 0.8, "recover": 0.85, "radius": 1.1, "height": 4.2,
	},
	"boss_naevra": {
		"visual": "res://scenes/monsters/naevra_visual.tscn", "patrol_speed": 1.4, "chase_speed": 4.6,
		"aggro": 25.0, "range": 3.2, "wind_up": 0.7, "recover": 0.8, "radius": 0.9, "height": 4.2,
	},
}
## Longe disso o monstro nem se mexe, para poupar processamento.
const ACTIVE_DISTANCE := 60.0
const LEASH_MARGIN := 14.0
const ACCELERATION := 22.0
const TURN_SPEED := 9.0
## Folga do golpe: quem sai do alcance durante o aviso escapa.
const HIT_MARGIN := 0.7
## Quem levanta ajudantes: quantos de uma vez e o tempo entre um e outro.
const MOST_RAISED := 2
const RAISE_INTERVAL := 7.0
const RAISE_TIME := 1.3

var monster_id := ""
var data := {}
var state := State.IDLE
var body_radius := 0.5
## Poder de um monstro de elite, uma chave de ElitePower.POWERS; vazio nos comuns.
var elite := ""

var _behavior := {}
var _size := 1.0
var _home := Vector3.ZERO
var _territory := 20.0
var _goal := Vector3.ZERO
var _state_left := 1.0
var _blocked_time := 0.0
var _detour_left := 0.0
var _detour_side := 1.0
var _telegraph: MeshInstance3D
var _player: Player
var _visual: MonsterVisual
## Puxão das Grevas do Ímã Abissal.
var _pull_left := 0.0
var _pull_velocity := Vector3.ZERO
var _raised: Array[Monster] = []
## Quem este monstro ataca em vez do herói, como a pessoa escoltada; ela responde a can_be_hit() e take_hit(dano).
var prey: Node3D
## Parado como pedra porque o herói parou: ver "still" em BEHAVIORS.
var is_frozen := false
var _until_raise := 0.0
var _is_raising := false

@onready var health: Health = $Health
@onready var _bar: MeshInstance3D = $HealthBar
@onready var _name_label: Label3D = $NameLabel


## Chame antes de adicionar à cena. "home" e "territory" vêm de spawn_zones em maps.json.
func setup(id: String, home: Vector3, territory: float) -> void:
	monster_id = id
	data = GameDatabase.get_monster_by_id(id)
	_behavior = BEHAVIORS[id]
	_home = home
	_territory = territory
	body_radius = _behavior["radius"]


## Leva o monstro a outro nível, na proporção em que as espécies crescem. Chame depois de setup() e antes de make_elite().
func scale_to(level: int) -> void:
	var old := int(data["level"])
	if level == old:
		return
	data = data.duplicate()
	data["level"] = level
	data["hp"] = roundf(data["hp"] * _usual_health(level) / _usual_health(old))
	data["atk"] = roundf(data["atk"] * _usual_attack(level) / _usual_attack(old))
	var rate: float = data["xp"] / usual_xp(old)
	# As espécies das primeiras regiões rendem muito para o nível delas; longe dali, isso não vale.
	data["xp"] = roundi(usual_xp(level) * (rate if data["tier"] == "boss" else minf(rate, 1.3 if old < 50 else 2.0)))


static func _usual_health(level: int) -> float:
	return 40.0 + 14.0 * level + 1.4 * level * level


static func _usual_attack(level: int) -> float:
	return 6.0 + 2.5 * level


static func usual_xp(level: int) -> float:
	return 20.0 + 0.12 * level * level * level


## Multiplica vida, ataque e velocidade. Chame antes de adicionar à cena.
func strengthen(hp: float, attack: float, speed: float) -> void:
	data = data.duplicate()
	data["hp"] = roundf(data["hp"] * hp)
	data["atk"] = roundf(data["atk"] * attack)
	_behavior = _behavior.duplicate()
	_behavior["patrol_speed"] *= speed
	_behavior["chase_speed"] *= speed


## Aumenta o corpo, a altura e o alcance. Chame antes de adicionar à cena.
func grow(factor: float) -> void:
	_size *= factor
	_behavior = _behavior.duplicate()
	_behavior["height"] *= factor
	body_radius *= factor


## Persegue o herói de qualquer lugar, até "reach" metros. Para quem nasce em um desafio.
func hunt(reach: float) -> void:
	_behavior = _behavior.duplicate()
	_behavior["aggro"] = reach


## Transforma o monstro em um de elite. Chame depois de setup() e antes de adicionar à cena.
func make_elite(power: String) -> void:
	elite = power
	data = data.duplicate()
	data["tier"] = "elite"
	data["elite"] = power
	data["hp"] = data["hp"] * 2.0
	data["xp"] = roundi(data["xp"] * 2.5)
	_behavior = _behavior.duplicate()
	_behavior["height"] *= ElitePower.SIZE
	body_radius *= 1.15
	if power == "swift":
		_behavior["patrol_speed"] *= 1.35
		_behavior["chase_speed"] *= 1.45
		_behavior["wind_up"] *= 0.75
		_behavior["recover"] *= 0.7


func _ready() -> void:
	health.setup(data["hp"], CombatMath.monster_defense(int(data["level"])) + (ElitePower.ARMOR if elite == "armored" else 0.0))
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_visual = load(_behavior["visual"]).instantiate()
	add_child(_visual)
	_visual.scale *= _size
	Outline.dress(_visual)
	if elite != "":
		_visual.scale *= ElitePower.SIZE
		add_child(ElitePower.create(self))
	var shape := CapsuleShape3D.new()
	shape.radius = body_radius
	shape.height = maxf(_behavior["height"], body_radius * 2.0)
	$CollisionShape3D.shape = shape
	$CollisionShape3D.position.y = shape.height / 2.0
	_name_label.text = "%s  Nv. %d" % [display_name(), data["level"]]
	_name_label.position.y = _behavior["height"] + 0.75
	_bar.position.y = _behavior["height"] + 0.45
	_bar.hide()
	_name_label.hide()
	if elite != "":
		_name_label.modulate = ElitePower.color(elite)
		_name_label.visibility_range_end = 24.0
		_name_label.show()
	rotation.y = randf() * TAU
	_state_left = randf_range(0.5, 3.0)
	_player = get_tree().get_first_node_in_group("player")


func is_alive() -> bool:
	return state != State.DEAD


func set_aimed(aimed: bool) -> void:
	_name_label.visible = (aimed or elite != "") and is_alive()


func display_name() -> String:
	return data["name"] + (" " + ElitePower.POWERS[elite][0] if elite != "" else "")


func is_chasing() -> bool:
	return state in [State.CHASE, State.WIND_UP, State.RECOVER]


## Arrasta o monstro até um ponto e o deixa tonto por um instante.
func pull_to(point: Vector3, seconds: float) -> void:
	if not is_alive():
		return
	stun(seconds + 0.35)
	_pull_left = seconds
	_pull_velocity = (point - global_position) * Vector3(1, 0, 1) / seconds


func stun(seconds: float) -> void:
	if not is_alive():
		return
	_cancel_telegraph()
	_enter(State.STUNNED, seconds)
	_visual.set_stunned(true)


func _physics_process(delta: float) -> void:
	if state == State.DEAD or _player == null:
		return
	var target: Node3D = prey if is_instance_valid(prey) and prey.can_be_hit() else _player
	var to_player := (target.global_position - global_position) * Vector3(1, 0, 1)
	var active := to_player.length() < ACTIVE_DISTANCE
	if active != _visual.visible:
		_visual.visible = active
		_visual.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	if not active:
		return
	if _behavior.has("still") and _holds_still(to_player):
		_move(Vector3.ZERO, delta)
		return
	_state_left -= delta
	_until_raise -= delta
	var wanted := Vector3.ZERO
	match state:
		State.IDLE:
			if _sees_player(to_player):
				_enter(State.CHASE)
			elif _state_left <= 0.0:
				_goal = _patrol_point()
				_enter(State.PATROL, 6.0)
		State.PATROL:
			wanted = _towards(_goal, _behavior["patrol_speed"])
			if _sees_player(to_player):
				_enter(State.CHASE)
			elif _state_left <= 0.0 or _distance_to(_goal) < 0.6:
				_enter(State.IDLE, randf_range(1.5, 4.0))
		State.CHASE:
			if _player.health.is_dead() or _distance_to(_home) > _territory + LEASH_MARGIN:
				_enter(State.RETURN)
			elif to_player.length() <= _reach() and _can_raise():
				_is_raising = true
				_enter(State.WIND_UP, RAISE_TIME)
				_visual.raise_up(RAISE_TIME)
			elif to_player.length() <= _reach():
				_enter(State.WIND_UP, _behavior["wind_up"])
				_visual.wind_up(_behavior["wind_up"])
				var warned := 1.0 if _is_ranged() else _reach() + HIT_MARGIN
				_telegraph = Vfx.telegraph(self, global_position, warned, _behavior["wind_up"])
			else:
				wanted = _towards(target.global_position, _behavior["chase_speed"])
		State.WIND_UP:
			_turn_to(to_player, delta)
			if _state_left <= 0.0:
				_telegraph = null
				_visual.strike()
				if _is_raising:
					_raise_helper(to_player)
				elif _is_ranged():
					FireBolt.launch(self, _player, data["atk"], _behavior.get("element", "fire"))
				elif to_player.length() <= _reach() + HIT_MARGIN and target.can_be_hit():
					if target == _player:
						_player.health.take_damage(data["atk"] * randf_range(0.9, 1.1), false, self)
					else:
						target.take_hit(data["atk"])
				_enter(State.RECOVER, _behavior["recover"])
		State.RECOVER:
			if _state_left <= 0.0:
				_enter(State.CHASE)
		State.RETURN:
			wanted = _towards(_home, _behavior["chase_speed"])
			if _distance_to(_home) < _territory * 0.5 or _state_left < -12.0:
				health.revive()
				_bar.hide()
				_enter(State.IDLE, 1.0)
		State.STUNNED:
			if _state_left <= 0.0:
				_visual.set_stunned(false)
				_enter(State.CHASE)
	_move(wanted, delta)


## As estátuas só andam enquanto o herói anda. De perto elas lutam, para ele não ganhar só por ficar parado.
func _holds_still(to_player: Vector3) -> bool:
	var was_frozen := is_frozen
	is_frozen = state in [State.IDLE, State.PATROL, State.CHASE] and to_player.length() > _reach() + 1.2 and Vector2(_player.velocity.x, _player.velocity.z).length() < 0.8
	if is_frozen != was_frozen:
		_visual.set_frozen(is_frozen)
	return is_frozen


func _move(wanted: Vector3, delta: float) -> void:
	wanted = _avoid_obstacles(wanted, delta)
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(wanted, ACCELERATION * delta)
	if _pull_left > 0.0:
		_pull_left -= delta
		horizontal = _pull_velocity if _pull_left > 0.0 else Vector3.ZERO
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
	if wanted != Vector3.ZERO:
		_turn_to(wanted, delta)
	_visual.set_motion(Vector2(velocity.x, velocity.z).length())


## Sem malha de navegação: quando fica preso em algo, contorna por um lado durante um instante.
func _avoid_obstacles(wanted: Vector3, delta: float) -> Vector3:
	if wanted == Vector3.ZERO:
		_blocked_time = 0.0
		return wanted
	var real := get_real_velocity() * Vector3(1, 0, 1)
	_blocked_time = _blocked_time + delta if real.length() < wanted.length() * 0.35 else 0.0
	_detour_left -= delta
	if _blocked_time > 0.35 and _detour_left <= 0.0:
		_blocked_time = 0.0
		_detour_left = 0.8
		_detour_side = -_detour_side
	return wanted.rotated(Vector3.UP, _detour_side * 1.2) if _detour_left > 0.0 else wanted


func _enter(next: State, seconds := 0.0) -> void:
	state = next
	_state_left = seconds


func _sees_player(to_player: Vector3) -> bool:
	return to_player.length() < _behavior["aggro"] and _player.input_enabled and not _player.health.is_dead() \
			and _distance_to(_home) < _territory + LEASH_MARGIN * 0.5


func _is_ranged() -> bool:
	return _behavior.has("projectile")


func _can_raise() -> bool:
	if not _behavior.has("raises") or _until_raise > 0.0:
		return false
	_raised = _raised.filter(func(helper: Variant) -> bool: return is_instance_valid(helper) and helper.is_alive())
	return _raised.size() < MOST_RAISED


## O ajudante sai do chão entre quem o chamou e o herói. Não rende experiência nem itens.
func _raise_helper(to_player: Vector3) -> void:
	_is_raising = false
	_until_raise = RAISE_INTERVAL
	var helper := MonsterSpawner.create(_behavior["raises"], _home, _territory, int(data["level"]))
	Echoes.prepare(helper)
	helper.position = global_position + to_player.limit_length(minf(3.0, to_player.length() * 0.5)) + Vector3.UP * 0.1
	_player.get_parent().add_child(helper)
	_raised.append(helper)
	var tone := Color("#ff7a2a") if _behavior.get("element", "fire") == "fire" else Color("#9a6cff")
	SkillFx.mark(self, helper.position, "burn", 1.4, tone, 2.0, 0.1)
	SkillFx.burst(self, helper.position, "ember", tone.lightened(0.2), 14)
	Vfx.shockwave(self, helper.position, 1.8, Color(tone, 0.95), 0.5)
	Sfx.play("break", helper, -10.0)
	helper._visual.rise()
	helper._enter(State.STUNNED, 1.2)


func _reach() -> float:
	return _behavior["range"] + body_radius


func _patrol_point() -> Vector3:
	var offset := Vector2.from_angle(randf() * TAU) * randf_range(3.0, 7.0)
	var point := global_position + Vector3(offset.x, 0.0, offset.y)
	return point if _flat(point - _home) < _territory else _home


func _towards(point: Vector3, speed: float) -> Vector3:
	return ((point - global_position) * Vector3(1, 0, 1)).normalized() * speed


func _distance_to(point: Vector3) -> float:
	return _flat(point - global_position)


func _flat(offset: Vector3) -> float:
	return Vector2(offset.x, offset.z).length()


func _turn_to(direction: Vector3, delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 1.0 - exp(-TURN_SPEED * delta))


func _cancel_telegraph() -> void:
	_is_raising = false
	if is_instance_valid(_telegraph):
		_telegraph.queue_free()
	_telegraph = null


func _on_damaged(amount: int, critical: bool, _source: Node3D) -> void:
	_visual.flash()
	_bar.show()
	_bar.set_instance_shader_parameter("ratio", health.current / health.maximum)
	var point: Vector3 = global_position + Vector3.UP * (_behavior["height"] + 0.5)
	if GraphicsQuality.options["numbers"]:
		Vfx.floating_text(self, point, "%d%s" % [amount, "!" if critical else ""], Color("#ffd257") if critical else Color.WHITE, 1.35 if critical else 1.0)
	if state in [State.IDLE, State.PATROL]:
		_enter(State.CHASE)


func _on_died(_source: Node3D) -> void:
	state = State.DEAD
	_cancel_telegraph()
	collision_layer = 0
	_bar.hide()
	_name_label.hide()
	# Sem quem os chamou, os ajudantes desmoronam.
	for helper: Variant in _raised:
		if is_instance_valid(helper) and helper.is_alive():
			helper.health.take_damage(helper.health.maximum * 10.0)
	died.emit(self)
	var duration := _visual.die()
	create_tween().tween_callback(queue_free).set_delay(duration)
