class_name PlayerCombat
extends Node
## Combate do herói: ataque básico, skills, recurso, nível e morte. As skills da Vanguarda ficam aqui;
## as das outras classes, em ClassSkills. O recurso de todas usa o nome "fury" no código.
## Skills, custos e recargas vêm de combat_and_monsters.json.

signal fury_changed(current: float, maximum: float)
signal experience_changed(current: int, needed: int, level: int)
signal skill_used(index: int)
## Um golpe comum ou skill saiu.
signal swung
signal action_denied(reason: String)
signal blessing_changed(seconds: float)
signal player_died
signal leveled_up(level: int)
signal player_respawned
## A skill mirou em um monstro fora do alcance: alguém precisa levar o herói até ele e usar a skill de novo.
signal chase_requested(index: int, monster: Monster, reach: float)

## Como cada classe luta. "basic": alcance do golpe comum; "regen": recurso por segundo.
const STYLES := {
	"blade_vanguard": {"basic": "melee", "start": 40.0, "regen": 0.0, "per_hit": 9.0, "when_hurt": 5.0, "color": Color("#ff8a2e")},
	"aether_arcanist": {"basic": "orb", "start": 100.0, "regen": 7.0, "per_hit": 3.0, "when_hurt": 0.0, "color": Color("#8f7bff")},
	"sylvan_ranger": {"basic": "arrow", "start": 60.0, "regen": 3.0, "per_hit": 8.0, "when_hurt": 0.0, "color": Color("#4fd08a")},
	"rune_gunblade": {"basic": "melee", "start": 50.0, "regen": 2.5, "per_hit": 8.0, "when_hurt": 3.0, "color": Color("#3fc4e8")},
}
const RANGED_RANGE := 13.0
const RANGED_HALF_ANGLE := 0.42
const RANGED_POWER := 0.9
const MAX_FURY := 100.0
const FURY_PER_HIT := 9.0

const ATTACK_DURATION := 0.58
const ATTACK_HIT_TIME := 0.24
const ATTACK_RANGE := 2.7
## Sequência do golpe corpo a corpo: corte, volta mais rápida e golpe pesado.
## O tempo e a força médios são os de um golpe só, para o dano por segundo não mudar.
const COMBO := [
	{"time": 0.93, "power": 0.9, "reach": 1.0, "arc": 1.0},
	{"time": 0.79, "power": 0.9, "reach": 1.0, "arc": 1.0},
	{"time": 1.28, "power": 1.2, "reach": 1.12, "arc": 1.25},
]
## Segundos sem golpear que fazem a sequência voltar ao começo.
const COMBO_WAIT := 0.7
## Tecla apertada um pouco antes de o herói poder agir: vale por este tempo.
const EARLY_PRESS := 0.2
## Pausa e intervalo mínimo entre as pausas dos acertos críticos.
const CRITICAL_HOLD := 0.035
const CRITICAL_WAIT := 0.35
const ATTACK_HALF_ANGLE := 1.15
## Distância em que o golpe se corrige sozinho para o inimigo mais próximo da mira.
const AIM_ASSIST_RANGE := 3.6

## Até onde as skills procuram sozinhas o monstro mais próximo: mais ou menos o que aparece na tela.
const AUTO_RANGE := 22.0
## De quão perto cada tipo de skill acerta o alvo. Os tipos que não estão aqui não miram em ninguém.
const SKILL_REACH := {
	"aoe_melee": 2.4, "gap_closer": 8.0, "aoe_ranged": 4.5, "aoe_ground": 11.0, "cone_ranged": 11.0,
	"cc_aoe": 11.0, "mid_range": 9.0, "aoe_dash": 6.0, "summon": 8.0,
	"line_quake": 7.0, "chain": 11.0, "arrow_rain": 11.0, "pressure_bomb": 9.0,
}
const TARGET_REFRESH := 0.1

const SPIN_DURATION := 0.5
const SPIN_RADIUS := 3.3
const LEAP_DURATION := 0.55
const LEAP_MAX_DISTANCE := 9.0
const LEAP_RADIUS := 3.2
const LEAP_STUN := 1.2
const SHIELD_DURATION := 6.0
const SHIELD_DEFENSE_BONUS := 0.35
const SHIELD_HEALTH_RATIO := 0.25
const POTION_HEAL_RATIO := 0.4
## Espera entre um frasco e outro.
const POTION_WAIT := 3.0
## O máximo que os equipamentos tiram da recarga das habilidades.
const MAX_COOLDOWN_CUT := 0.3
## Bênção dada por alguns NPCs: mais ataque por um tempo.
const BLESSING_TIME := 180.0
const BLESSING_ATTACK := 0.15
const RESPAWN_DELAY := 2.8
const UNARMED_POWER := 4.0
## Fora de combate, a vida volta aos poucos.
const REGEN_DELAY := 6.0
## Segundos em guarda depois do último golpe dado ou recebido.
const GUARD_TIME := 5.0
const REGEN_PER_SECOND := 0.04

# Itens únicos da Vanguarda.
## Manoplas do Redemoinho: segundos tirados do Salto por inimigo atingido, e o máximo por giro.
const REFUND_PER_HIT := 0.3
const REFUND_MOST := 1.5
## Grevas do Ímã Abissal.
const PULL_RADIUS := 5.0
const PULL_TIME := 0.28
## Couraça da Vingança.
const THORNS_RADIUS := 3.0
const THORNS_POWER := 0.4
const THORNS_WAIT := 1.0

## O que salta de um monstro atingido, conforme a classe.
const HIT_KINDS := {"blade_vanguard": "spark", "aether_arcanist": "star", "sylvan_ranger": "leaf", "rune_gunblade": "spark"}
const HIT_PALETTES := {"blade_vanguard": "steel", "aether_arcanist": "arcane", "sylvan_ranger": "nature", "rune_gunblade": "rune"}
const BLADE_COLOR := Color(1.0, 0.86, 0.55, 0.9)
const FURY_COLOR := Color(1.0, 0.5, 0.22, 0.95)

var style: Dictionary = STYLES[PlayerSession.class_id]
var fury: float = style["start"]
## Acima de 1, os golpes comuns saem mais rápido.
var haste := 1.0
var level := 1
var experience := 0
var attack_power := 0.0
var critical_chance := 0.0
var critical_damage := 0.0
var fury_gain := 1.0
var skills: Array[Dictionary] = []
var cooldowns: Array[float] = []
var passive: ClassPassive
## Tempo restante da ação atual; novos golpes esperam ela terminar.
var busy_left := 0.0
## A ação atual é o golpe comum, não uma skill.
var is_basic_attack := false
var shield_left := 0.0
## Falta para poder beber outro frasco.
var potion_wait := 0.0
## Segundos de jogo desde que o mapa abriu; serve de relógio para os efeitos.
var clock := 0.0
## Amuleto do Canto sem Fim: Disparos Triplos que ainda saem de graça.
var free_shots := 0
## Nos testes, substitui a mira do mouse por um ponto do mundo.
var aim_override: Variant = null

var _since_hurt := REGEN_DELAY
var _guard_left := 0.0
var _shield_bursts := false
var _attack_held := false
## Pedidos feitos cedo demais: o espaço da barra e o clique, com o tempo que ainda valem.
var _early_slot := -1
var _early_slot_left := 0.0
var _early_attack_left := 0.0
var _combo_step := 0
var _combo_until := 0.0
var _next_hold := 0.0
## O herói caiu durante uma conversa: quem devolve o controle é ela.
var _fell_talking := false
var _base_defense := 0.0
var _base_speed := 0.0
var _base_dash := 0.0
## Bônus da evolução do herói, por atributo.
var _growth := {}
## Soma dos equipamentos em uso.
var _gear := {}
## Efeitos dos itens únicos em uso.
var _uniques: PackedStringArray = []
var _next_thorns := 0.0
var _halo: MeshInstance3D
var _weapon := WeaponVisual.new()
var _wings := WingVisual.new()
var _armor := ArmorVisual.new()
var _class_skills := ClassSkills.new(self)
var haste_left := 0.0
## Pegada da arma; "high" faz o cajado subir acima da cabeça nas magias de área.
var grip: WeaponGrip
var _respawn_point := Vector3.ZERO
## Efeitos marcados para daqui a pouco: [tempo restante, função, se é do golpe comum].
var _pending: Array[Array] = []
var _aegis := AegisVisual.new()
## Monstro sob a mira; só ele mostra o nome, para os textos não se amontoarem.
var _aimed: Monster
## O monstro que a próxima skill vai buscar, com uma marca no chão.
var auto_target: Monster
var _until_target := 0.0
var _target_mark: MeshInstance3D
## Alvo escolhido pela ação que está saindo agora; toma o lugar do mouse em aim_point().
var _locked: Monster

@onready var player: Player = get_parent()
@onready var health: Health = $"../Health"


func _ready() -> void:
	level = PlayerSession.level
	experience = PlayerSession.experience
	for skill: Dictionary in GameDatabase.skills:
		if skill["class_id"] == PlayerSession.class_id:
			skills.append(skill)
			cooldowns.append(0.0)
	passive = ClassPassive.new(self)
	PlayerSession.check_hotbar(skills)
	_base_speed = player.move_speed
	_base_dash = player.dash_cooldown
	HeroProgress.changed.connect(_on_equipment_changed)
	_weapon.plain_overlay = Player.HIDDEN_LOOK
	# O jogador só fica pronto depois dos filhos; o modelo, irmão anterior, já está montado.
	grip = WeaponGrip.equip($"../Model/Character", _weapon, WeaponGrip.STYLES[PlayerSession.class_id])
	_wings.setup(player)
	_armor.setup_on($"../Model")
	_halo = WeaponVisual.create_halo()
	_halo.position = Vector3(0.0, 1.42, 0.26)
	_halo.scale = Vector3.ONE * 0.62
	$"../Model".add_child(_halo)
	Inventory.equipment_changed.connect(_on_equipment_changed)
	_on_equipment_changed()
	health.revive()
	health.current = maxf(1.0, health.maximum * PlayerSession.health_ratio)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	player.dash_started.connect(_drop_attack)
	player.add_child.call_deferred(_aegis)
	_target_mark = _create_target_mark()
	set_respawn_point(player.global_position)


func _physics_process(delta: float) -> void:
	busy_left = maxf(0.0, busy_left - delta)
	potion_wait = maxf(0.0, potion_wait - delta)
	clock += delta
	_guard_left = GUARD_TIME if busy_left > 0.0 or _since_hurt < 0.1 else maxf(0.0, _guard_left - delta)
	for i in cooldowns.size():
		cooldowns[i] = maxf(0.0, cooldowns[i] - delta)
	if shield_left > 0.0:
		shield_left -= delta
		if shield_left <= 0.0 or health.shield <= 0.0:
			_end_shield()
			_burst_shield()
	if PlayerSession.blessing_left > 0.0:
		var before := ceili(PlayerSession.blessing_left)
		PlayerSession.blessing_left = maxf(0.0, PlayerSession.blessing_left - delta)
		if ceili(PlayerSession.blessing_left) != before:
			blessing_changed.emit(PlayerSession.blessing_left)
		if PlayerSession.blessing_left <= 0.0:
			_update_stats()
	if haste_left > 0.0:
		haste_left -= delta
		if haste_left <= 0.0:
			haste = 1.0
	var regen: float = style["regen"] + _growth.get("regen", 0.0)
	if regen > 0.0 and fury < MAX_FURY:
		add_fury(regen * delta)
	_run_pending(delta)
	_update_auto_target(delta)
	_update_aimed()
	if not player.input_enabled or health.is_dead():
		_early_slot = -1
		_early_attack_left = 0.0
		return
	_use_early_slot(delta)
	# Vale onde o clique começou: segurar o botão e passar por cima do chat não interrompe os golpes.
	if Input.is_action_just_pressed("attack"):
		_attack_held = not _is_over_interface()
		_early_attack_left = EARLY_PRESS if _attack_held else 0.0
	if not Input.is_action_pressed("attack"):
		_attack_held = false
	if (_attack_held or _early_attack_left > 0.0) and attack():
		_early_attack_left = 0.0
	_early_attack_left -= delta
	_regenerate(delta)


## Usa eventos em vez de consultar o teclado, para a tecla que fecha uma conversa não virar uma skill.
func _unhandled_input(event: InputEvent) -> void:
	if not player.input_enabled or health.is_dead() or event.is_echo():
		return
	# Alt+número leva até a missão.
	if event is InputEventKey and event.alt_pressed:
		return
	for i in PlayerSession.SLOT_ACTIONS.size():
		if event.is_action_pressed(PlayerSession.SLOT_ACTIONS[i]):
			if _can_act() or PlayerSession.hotbar[i] == "potion":
				use_slot(i)
			else:
				# Com o botão do golpe apertado, a skill espera o golpe inteiro; senão, só vale um pouco antes da hora.
				_early_slot = i
				_early_slot_left = maxf(EARLY_PRESS, busy_left + 0.05 if is_basic_attack else 0.0)


func _use_early_slot(delta: float) -> void:
	if _early_slot < 0:
		return
	if _can_act():
		var slot := _early_slot
		_early_slot = -1
		use_slot(slot)
	_early_slot_left -= delta
	if _early_slot_left <= 0.0:
		_early_slot = -1


## A esquiva desiste do golpe comum que ainda não acertou e libera a próxima ação.
func _drop_attack() -> void:
	if not is_basic_attack or busy_left <= 0.0:
		return
	busy_left = 0.0
	_pending = _pending.filter(func(entry: Array) -> bool: return not entry[2])


## Guarda o que precisa seguir com o jogador para o próximo mapa.
func _exit_tree() -> void:
	store_progress()


func store_progress() -> void:
	PlayerSession.level = level
	PlayerSession.experience = experience
	PlayerSession.health_ratio = 1.0 if health.is_dead() else health.current / health.maximum


func set_respawn_point(point: Vector3) -> void:
	_respawn_point = point


func attack() -> bool:
	if not _can_act():
		return false
	is_basic_attack = true
	swung.emit()
	_locked = _basic_target()
	if style["basic"] != "melee":
		_shoot()
		_locked = null
		return true
	var step := _combo_step if clock < _combo_until else 0
	var blow: Dictionary = COMBO[step]
	busy_left = ATTACK_DURATION * blow["time"] / haste
	_combo_step = (step + 1) % COMBO.size()
	_combo_until = clock + busy_left + COMBO_WAIT
	var yaw := aim_yaw(AIM_ASSIST_RANGE)
	_locked = null
	var is_back := step == 1
	var is_heavy := step == 2
	var reach: float = ATTACK_RANGE * blow["reach"]
	var half_angle: float = ATTACK_HALF_ANGLE * blow["arc"]
	var pressure := passive.spend_on_basic()
	player.play_action("Sword_Attack", busy_left, 0.55, yaw, is_back)
	Sfx.play("swing", player, -9.0 if is_heavy else -12.0)
	after(ATTACK_HIT_TIME * blow["time"] / haste, func() -> void:
		Vfx.slash(player, player.global_position + Vector3.UP * (0.9 if is_back else 1.05), yaw, reach, 2.6 * blow["arc"], SkillFx.PALETTE["rune"][0] if pressure > 1.0 else FURY_COLOR if is_heavy else BLADE_COLOR, _weapon.trail_time(0.34 if is_heavy else 0.28), edge_color(), is_back)
		var targets := monsters_within(player.global_position, reach).filter(func(monster: Monster) -> bool:
			var to_monster := monster.global_position - player.global_position
			return absf(angle_difference(yaw, atan2(-to_monster.x, -to_monster.z))) < half_angle)
		_break_props(reach, yaw, half_angle)
		if is_heavy:
			SkillFx.dust_ring(player, player.global_position + Vector3.FORWARD.rotated(Vector3.UP, yaw) * 1.4, 0.6, 8)
		if strike(targets, basic_ratio() * blow["power"] * pressure) > 0:
			add_fury(style["per_hit"])
			if is_heavy:
				player.camera_rig.shake(0.1), true)
	return true


## Golpe comum das classes à distância: um projétil na direção da mira.
func _shoot() -> void:
	busy_left = ATTACK_DURATION / haste
	var yaw := aim_yaw(RANGED_RANGE, RANGED_HALF_ANGLE)
	var is_arrow: bool = style["basic"] == "arrow"
	grip.high = false
	player.play_action("Pistol_Shoot" if is_arrow else "Spell_Simple_Shoot", busy_left, 0.75, yaw)
	Sfx.play("swing" if is_arrow else "crystal", player, -13.0, 0.15)
	after(0.16 / haste, func() -> void:
		var bolt := PlayerBolt.launch(self, yaw, style["basic"], effect_color(), RANGED_POWER * basic_ratio())
		bolt.hit.connect(func(_monster: Monster) -> void: add_fury(style["per_hit"])), true)


## Usa o que estiver no espaço da barra: habilidade, poção ou nada.
func use_slot(slot: int) -> void:
	var action := PlayerSession.hotbar[slot]
	if action == "potion":
		drink_potion()
	elif skill_index(action) >= 0:
		use_skill(skill_index(action))


## Animação de quem está parado: em guarda durante a luta, relaxado fora dela.
func stance() -> StringName:
	return &"Sword_Idle" if _guard_left > 0.0 and style["basic"] == "melee" else &"Idle"


func skill_index(id: String) -> int:
	return skills.find_custom(func(skill: Dictionary) -> bool: return skill["id"] == id)


## O clique em um botão ou no chat não pode virar um golpe.
func _is_over_interface() -> bool:
	var hovered := get_viewport().gui_get_hovered_control()
	return hovered is BaseButton or hovered != null and hovered.mouse_filter == Control.MOUSE_FILTER_STOP


func use_skill(index: int) -> bool:
	if not _can_act():
		return false
	var skill := skills[index]
	# Botas do Caminho de Volta: o segundo uso não olha recarga nem custo.
	if can_return(index):
		is_basic_attack = false
		_class_skills.blink_back()
		skill_used.emit(index)
		return true
	if cooldowns[index] > 0.0:
		action_denied.emit("%s em recarga" % skill["name"])
		return false
	if fury < skill_cost(index):
		action_denied.emit("%s insuficiente" % resource_name())
		return false
	_locked = nearest_visible() if SKILL_REACH.has(skill["kind"]) else null
	if _locked != null and not player.is_moving_by_hand():
		var reach: float = SKILL_REACH[skill["kind"]] + _locked.body_radius
		if flat_distance(player.global_position, _locked.global_position) > reach:
			chase_requested.emit(index, _locked, reach)
			_locked = null
			return false
	is_basic_attack = false
	swung.emit()
	add_fury(-skill_cost(index))
	skill = passive.on_skill(skill)
	if skill["kind"] == "cone_ranged":
		free_shots = maxi(0, free_shots - 1)
	cooldowns[index] = skill["cooldown"]
	match skill["kind"]:
		"aoe_melee":
			_spin(skill)
		"gap_closer":
			_leap(skill)
		"buff":
			_shield(skill)
		_:
			_class_skills.call(skill["kind"], skill)
	_locked = null
	skill_used.emit(index)
	return true


func has_unique(effect: String) -> bool:
	return effect in _uniques


## Custo de agora: o Amuleto do Canto sem Fim zera o dos Disparos seguintes ao Hino.
func skill_cost(index: int) -> float:
	if passive.has_echo() and skills[index]["power_ratio"] > 0.0:
		return 0.0
	return 0.0 if free_shots > 0 and skills[index]["kind"] == "cone_ranged" else skills[index]["cost"]


## Verdadeiro enquanto o Passo Etéreo pode voltar ao ponto de partida.
func can_return(index: int) -> bool:
	return skills[index]["kind"] == "mobility" and return_left() > 0.0


func return_left() -> float:
	return maxf(0.0, _class_skills.return_until - clock)



## Gesto de magia que não prende o herói: ele segue andando e pode atacar em seguida.
func cast_free(high: bool, seconds := 0.45) -> void:
	grip.high = high
	player.play_action("Spell_Simple_Shoot", seconds, 1.0, player.model.rotation.y)


func resource_name() -> String:
	return GameDatabase.get_class_by_id(PlayerSession.class_id)["resource"]


func hasten(factor: float, seconds: float) -> void:
	haste = factor
	haste_left = seconds


## Cor dos efeitos da classe.
func effect_color() -> Color:
	return style["color"]


## A partir de +11, a aura do refino tinge a borda dos efeitos. Antes disso, transparente.
func edge_color() -> Color:
	return Color(_weapon.trail_color(Color.WHITE), 1.0) if _weapon.level >= 11 else Color.TRANSPARENT


## Ponta da arma, para os rastros.
func weapon_tip() -> Node3D:
	return _weapon.tip()


func drink_potion() -> bool:
	if potion_wait > 0.0 or health.current >= health.maximum:
		action_denied.emit("A vida já está cheia" if health.current >= health.maximum else "Próxima poção em %d s" % ceili(potion_wait))
		return false
	if not Inventory.use_potion():
		action_denied.emit("Sem poções. Um frasco volta a cada %d monstros, e as vilas enchem o cinto" % Inventory.kills_per_potion())
		return false
	potion_wait = POTION_WAIT
	HeroProgress.potion_used = true
	var amount := health.maximum * potion_ratio()
	health.heal(amount)
	Sfx.play("potion", player, -7.0, 0.04)
	SkillFx.burst(player, player.global_position + Vector3.UP * 0.4, "star", Color("#7dff9b"), 12, 0.9, Vector3.UP, 35.0, 0.55)
	SkillFx.flash(player, player.global_position + Vector3.UP * 1.0, Color("#5fe08a"), 2.4, "brilho", 0.35)
	Vfx.floating_text(player, player.global_position + Vector3.UP * 2.0, "+%d" % roundi(amount), Color("#7dff9b"))
	return true


func potion_ratio() -> float:
	return (POTION_HEAL_RATIO + _growth.get("potion", 0.0) + _gear.get("potion_heal", 0.0)) * (1.0 - Echoes.value("potion_cut"))


func basic_ratio() -> float:
	return 1.0 + _growth.get("basic_damage", 0.0) + _gear.get("basic_damage", 0.0)


func bless() -> void:
	PlayerSession.blessing_left = BLESSING_TIME
	_update_stats()
	health.heal(health.maximum)
	Sfx.play("shield", player, -6.0, 0.0)
	Vfx.shockwave(player, player.global_position, 3.0, Color(0.5, 1.0, 0.8, 0.9), 0.8)
	blessing_changed.emit(BLESSING_TIME)


func gain_experience(amount: int) -> void:
	experience += roundi(amount * (1.0 + _growth.get("xp", 0.0)))
	var before := level
	while experience >= needed_experience() and level < HeroProgress.max_level():
		experience -= needed_experience()
		level += 1
		PlayerSession.level = level
		_update_stats()
		# Um golpe que já estava no ar pode render nível a quem caiu; ele só levanta ao renascer.
		if not health.is_dead():
			health.revive()
		Sfx.play("level_up", player, -6.0, 0.0)
		Vfx.shockwave(player, player.global_position, 4.0, Color(1.0, 0.86, 0.4, 0.9), 0.8)
		Vfx.floating_text(player, player.global_position + Vector3.UP * 2.4, "Nível %d!" % level, Color("#ffd257"), 1.5)
		leveled_up.emit(level)
	if level > before:
		EffectFx.play(player, player.global_position, "pilar", "ouro", 2.4, 1.8)
	experience_changed.emit(experience, needed_experience(), level)


func needed_experience() -> int:
	var curve: Array = GameDatabase.economy["xp_curve"]
	return int(curve[mini(level, curve.size()) - 1]["xp_to_next"])


func monsters_within(point: Vector3, radius: float) -> Array[Monster]:
	var found: Array[Monster] = []
	for monster: Monster in get_tree().get_nodes_in_group("monsters"):
		if monster.is_alive() and flat_distance(point, monster.global_position) < radius + monster.body_radius:
			found.append(monster)
	return found


# --- Skills ----------------------------------------------------------------------------------


func _spin(skill: Dictionary) -> void:
	busy_left = SPIN_DURATION
	player.play_action("Sword_Attack", SPIN_DURATION, 0.55, player.model.rotation.y)
	player.spin(SPIN_DURATION, 2)
	Sfx.play("swing", player, -6.0)
	# Os golpes do giro somam o power_ratio da skill; com o marco, um terceiro soma mais 20%.
	var hits := 3 if skill["has_milestone"] else 2
	var share: float = skill["power_ratio"] * (1.2 if hits == 3 else 1.0) / hits
	SkillFx.dust_ring(player, player.global_position, 1.6)
	var touched: Array[Monster] = []
	for hit in hits:
		after(0.1 + hit * (0.2 if hits == 2 else 0.15), func() -> void:
			var last := hit == 2
			Vfx.slash(player, player.global_position + Vector3.UP * (0.85 + hit * 0.35), randf() * TAU, SPIN_RADIUS * (1.12 if last else 1.0), TAU, Color(1.0, 0.24, 0.08, 1.0) if last else FURY_COLOR, _weapon.trail_time(0.34), edge_color())
			if skill["rank"] >= 3:
				SkillFx.burst(player, player.global_position + Vector3.UP * 0.9, "spark" if not last else "ember", SkillFx.PALETTE["fire"][0 if last else 1], 12, 1.0, Vector3.UP, 60.0, SPIN_RADIUS * 0.6)
			_break_props(SPIN_RADIUS)
			var targets := monsters_within(player.global_position, SPIN_RADIUS)
			if has_unique("spin_refund"):
				_refund_leap(targets, touched)
			strike(targets, share))


## Manoplas do Redemoinho: cada inimigo novo do giro adianta o próximo Salto.
func _refund_leap(targets: Array[Monster], touched: Array[Monster]) -> void:
	var leap := skills.find_custom(func(skill: Dictionary) -> bool: return skill["kind"] == "gap_closer")
	for monster in targets:
		if monster in touched or touched.size() * REFUND_PER_HIT >= REFUND_MOST - 0.01:
			continue
		touched.append(monster)
		if cooldowns[leap] <= 0.0:
			continue
		cooldowns[leap] = maxf(0.0, cooldowns[leap] - REFUND_PER_HIT)
		FxRibbon.between(player, monster.global_position + Vector3.UP * 0.8, player.global_position + Vector3.UP * 1.1, SkillFx.PALETTE["gold"][0], 0.22, 0.35)


func _leap(skill: Dictionary) -> void:
	busy_left = LEAP_DURATION + 0.1
	var landing := aim_point()
	var target := _nearest_to(landing, 3.0)
	if target != null:
		# Cai ao lado do inimigo, não em cima dele.
		var away := (player.global_position - target.global_position) * Vector3(1, 0, 1)
		landing = target.global_position + away.normalized() * (target.body_radius + 0.8)
	var jump := (landing - player.global_position) * Vector3(1, 0, 1)
	jump = jump.limit_length(LEAP_MAX_DISTANCE)
	player.leap(jump, LEAP_DURATION)
	Sfx.play("swing", player, -6.0)
	var radius := 4.0 if skill["has_milestone"] else LEAP_RADIUS
	SkillFx.dust_ring(player, player.global_position, 0.8, 8)
	FxRibbon.follow(weapon_tip(), FURY_COLOR, 0.42, 0.34, LEAP_DURATION + 0.05)
	if edge_color().a > 0.0:
		FxRibbon.follow(weapon_tip(), edge_color(), 0.14, 0.4, LEAP_DURATION + 0.05)
	after(LEAP_DURATION, func() -> void:
		_leap_landing(radius, skill)
		Sfx.play("impact", player, -4.0)
		player.camera_rig.shake(0.35)
		_break_props(radius)
		if has_unique("leap_pull"):
			_pull_around()
		var targets := monsters_within(player.global_position, radius)
		strike(targets, skill["power_ratio"])
		for monster in targets:
			monster.stun(2.0 if skill["has_milestone"] else LEAP_STUN))


## Grevas do Ímã Abissal: quem está em volta desliza até perto do herói.
func _pull_around() -> void:
	var here := player.global_position
	SkillFx.flip(player, here, "vortex", Color(SkillFx.PALETTE["rune"][0], 0.3), PULL_RADIUS * 1.6, true)
	Vfx.shockwave(player, here, PULL_RADIUS, Color(SkillFx.PALETTE["rune"][0], 0.5), 0.3, edge_color())
	for monster in monsters_within(here, PULL_RADIUS):
		var way := (monster.global_position - here) * Vector3(1, 0, 1)
		if way.length() < 0.1:
			continue
		FxRibbon.between(player, monster.global_position + Vector3.UP * 0.7, here + Vector3.UP * 0.5, SkillFx.PALETTE["rune"][0], 0.3, 0.3)
		monster.pull_to(here + way.normalized() * (monster.body_radius + 1.0), PULL_TIME)


## Chão rachado em brasa, pedras e poeira.
func _leap_landing(radius: float, skill: Dictionary) -> void:
	var here := player.global_position
	var hot: Color = SkillFx.PALETTE["gold" if skill["has_milestone"] else "fire"][0]
	SkillFx.mark(player, here, "crack", radius * 1.05, hot, 3.0)
	SkillFx.burst(player, here + Vector3.UP * 0.1, "shard", SkillFx.PALETTE["earth"][0], 16 if skill["has_milestone"] else 11, 1.0, Vector3.UP, 48.0, radius * 0.35)
	SkillFx.dust_ring(player, here, radius * 0.45, 18)
	SkillFx.flash(player, here + Vector3.UP * 0.4, hot, radius * 1.1)
	SkillFx.light(player, here, hot)
	SkillFx.flip(player, here + Vector3.UP * 0.7, "smoke", Color(0.72, 0.6, 0.5, 0.65), radius * 1.7)
	Vfx.shockwave(player, here, radius, Color(hot, 0.55), 0.3, edge_color())
	if skill["rank"] >= 3:
		SkillFx.burst(player, here + Vector3.UP * 0.1, "ember", hot, 16, 1.2, Vector3.UP, 40.0, radius * 0.5)
	SkillFx.hold(player, 0.07)


func _shield(skill: Dictionary) -> void:
	shield_left = SHIELD_DURATION + skill["more_time"]
	_shield_bursts = skill["has_milestone"]
	health.shield = health.maximum * (SHIELD_HEALTH_RATIO + skill["more_ratio"])
	health.defense = _base_defense * (1.0 + SHIELD_DEFENSE_BONUS)
	_aegis.close(shield_left, skill["rank"])
	cast_free(true)
	Sfx.play("shield", player, -6.0, 0.0)
	SkillFx.dust_ring(player, player.global_position, 1.0, 8)


func _end_shield() -> void:
	shield_left = 0.0
	health.shield = 0.0
	health.defense = _base_defense
	_aegis.open(_shield_bursts and not health.is_dead())


## Marco da Égide: o que sobrou do escudo explode em volta.
func _burst_shield() -> void:
	if not _shield_bursts or health.is_dead():
		return
	_shield_bursts = false
	var here := player.global_position + Vector3.UP * 0.9
	Vfx.shockwave(player, player.global_position, SPIN_RADIUS, Color(0.45, 0.8, 1.0, 0.6), 0.35, edge_color())
	SkillFx.flash(player, here, Color("#8fd0ff"), 3.4)
	SkillFx.flip(player, player.global_position, "ring_spark", Color("#5fb8ff"), SPIN_RADIUS * 2.2, true, 1.4)
	SkillFx.burst(player, here, "spark", SkillFx.PALETTE["brass"][1], 18, 1.2, Vector3.UP, 90.0, 1.0)
	Sfx.play("impact", player, -6.0)
	strike(monsters_within(player.global_position, SPIN_RADIUS), 0.8)


# --- Apoio -----------------------------------------------------------------------------------


## O monstro vivo mais próximo do herói, sem parede no meio. Nulo com a opção desligada.
func nearest_visible(reach := AUTO_RANGE) -> Monster:
	if aim_override != null or not GraphicsQuality.options["auto_aim"]:
		return null
	var here := player.global_position
	var near := monsters_within(here, reach)
	near.sort_custom(func(a: Monster, b: Monster) -> bool: return flat_distance(here, a.global_position) < flat_distance(here, b.global_position))
	var space := player.get_world_3d().direct_space_state
	for monster in near:
		var sight := PhysicsRayQueryParameters3D.create(here + Vector3.UP * 1.3, monster.global_position + Vector3.UP * 1.0, 1 | DungeonBuilder.WALL_LAYER)
		if space.intersect_ray(sight).is_empty():
			return monster
	return null


## O golpe comum segue o mouse quando ele aponta para um monstro ou um barril; senão, busca quem está ao alcance.
func _basic_target() -> Monster:
	var point := aim_point()
	if _nearest_to(point, 1.6) != null:
		return null
	for prop: Breakable in get_tree().get_nodes_in_group("breakables"):
		if flat_distance(point, prop.global_position) < 1.5:
			return null
	return nearest_visible(AIM_ASSIST_RANGE if style["basic"] == "melee" else RANGED_RANGE)


func _update_auto_target(delta: float) -> void:
	_until_target -= delta
	if _until_target <= 0.0:
		_until_target = TARGET_REFRESH
		auto_target = nearest_visible() if not health.is_dead() else null
	var is_shown := is_instance_valid(auto_target) and auto_target.is_alive()
	_target_mark.visible = is_shown
	if is_shown:
		_target_mark.global_position = auto_target.global_position + Vector3.UP * 0.12
		_target_mark.rotation.y += delta * 1.2
		_target_mark.scale = Vector3.ONE * (auto_target.body_radius + 0.45)


## Aro de latão com quatro setas para dentro, deitado sob o alvo.
func _create_target_mark() -> MeshInstance3D:
	var tool := MeshKit.begin()
	for i in 32:
		if i % 8 in [3, 4]:
			continue
		var a := Vector3(cos(TAU * i / 32.0), 0, sin(TAU * i / 32.0))
		var b := Vector3(cos(TAU * (i + 1) / 32.0), 0, sin(TAU * (i + 1) / 32.0))
		MeshKit.quad(tool, a * 0.9, a, b, b * 0.9)
	for i in 4:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 4.0 - TAU / 8.0)
		var side := way.cross(Vector3.UP) * 0.14
		MeshKit.triangle(tool, way * 0.66, way * 1.02 - side, way * 1.02 + side)
	var material := MeshKit.matte(Color("#ffb347"), 1.6)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mark := MeshInstance3D.new()
	mark.mesh = tool.commit()
	mark.material_override = material
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.top_level = true
	mark.hide()
	player.add_child.call_deferred(mark)
	return mark


func _update_aimed() -> void:
	var pointed := _nearest_to(aim_point(), 1.6)
	var target := pointed if pointed != null else auto_target if is_instance_valid(auto_target) and auto_target.is_alive() else null
	if is_instance_valid(_aimed) and _aimed != target:
		_aimed.set_aimed(false)
	_aimed = target
	if target != null:
		target.set_aimed(true)
	GamePointer.context = "attack" if pointed != null else ""


func _regenerate(delta: float) -> void:
	_since_hurt += delta
	if _since_hurt > REGEN_DELAY and health.current < health.maximum:
		health.heal(health.maximum * REGEN_PER_SECOND * delta)


## Verdadeiro se ninguém luta com o herói há "seconds" segundos.
func is_calm(seconds: float) -> bool:
	return busy_left <= 0.0 and _since_hurt > seconds and _guard_left < GUARD_TIME - seconds


func _can_act() -> bool:
	return busy_left <= 0.0 and not health.is_dead() and not player.is_invulnerable


## Quebra barris, caixas e vasos ao alcance do golpe.
func _break_props(radius: float, yaw := 0.0, half_angle := TAU) -> void:
	for prop: Breakable in get_tree().get_nodes_in_group("breakables"):
		var offset := prop.global_position - player.global_position
		if Vector2(offset.x, offset.z).length() < radius + Breakable.RADIUS and absf(angle_difference(yaw, atan2(-offset.x, -offset.z))) < half_angle:
			prop.shatter()


## Quebra o que estiver em volta de um ponto, como o fim de um projétil.
func break_props_at(point: Vector3, radius: float) -> void:
	for prop: Breakable in get_tree().get_nodes_in_group("breakables"):
		if flat_distance(point, prop.global_position) < radius + Breakable.RADIUS:
			prop.shatter()


## Fere os alvos e devolve quantos foram atingidos.
func strike(targets: Array, power_ratio: float) -> int:
	var is_critical := false
	for monster: Monster in targets:
		# Maestria, bestiário, título e juramento somam entre si em vez de se multiplicar.
		var more: float = 1.0 + _growth.get("damage", 0.0) + HeroProgress.bestiary_damage(monster.monster_id) + passive.bonus_against(monster)
		if monster.health.current < monster.health.maximum * 0.3:
			more += _growth.get("execute", 0.0)
		var hit := CombatMath.roll(attack_power, power_ratio * more, critical_chance, critical_damage)
		monster.health.take_damage(hit[0], hit[1], player)
		passive.on_hit(monster)
		SkillFx.impact(player, monster.global_position + Vector3.UP * minf(1.1, monster.body_radius + 0.5), _hit_colors()[1 if hit[1] else 0], 0.7 if hit[1] else 0.75 / sqrt(targets.size()), HIT_KINDS[PlayerSession.class_id])
		SkillFx.flip(player, monster.global_position + Vector3.UP * minf(1.2, monster.body_radius + 0.6), "hit_big" if hit[1] else "hit", _hit_colors()[0], 3.4 if hit[1] else 2.3)
		if hit[1]:
			is_critical = true
			player.camera_rig.shake(0.12)
	if is_critical:
		Sfx.play("critical", player, -6.0, 0.06)
		if clock >= _next_hold:
			_next_hold = clock + CRITICAL_WAIT
			SkillFx.hold(player, CRITICAL_HOLD)
	elif not targets.is_empty():
		Sfx.play("hit", player, -7.0)
	return targets.size()


func _hit_colors() -> Array:
	return SkillFx.PALETTE[HIT_PALETTES[PlayerSession.class_id]]


func add_fury(amount: float) -> void:
	fury = clampf(fury + amount * (fury_gain if amount > 0.0 else 1.0), 0.0, MAX_FURY)
	fury_changed.emit(fury, MAX_FURY)


## Números do herói com os bônus "growth" da evolução, já com os itens. O painel usa a mesma conta na prévia.
func compute_stats(growth: Dictionary) -> Dictionary:
	var player_class := GameDatabase.get_class_by_id(PlayerSession.class_id)
	var bonus := _gear
	var weapon_power: float = bonus.get("attack", 0.0) + (0.0 if Inventory.equipped.has("weapon") else UNARMED_POWER)
	var stats := CombatMath.player_stats(player_class["base_stats"], weapon_power, level)
	return {
		"attack": stats["attack"] + growth.get("attack", 0.0),
		"defense": (stats["defense"] + bonus.get("defense", 0.0) + growth.get("defense", 0.0)) * (1.0 + growth.get("defense_ratio", 0.0)),
		"health": (stats["health"] + bonus.get("health", 0.0) + growth.get("health", 0.0)) * (1.0 + growth.get("health_ratio", 0.0) + bonus.get("health_ratio", 0.0)),
		"crit_chance": bonus.get("crit_chance", 0.0) + growth.get("crit_chance", 0.0),
		"crit_damage": bonus.get("crit_damage", 0.0) + growth.get("crit_damage", 0.0),
		"skill_damage": growth.get("skill_damage", 0.0),
		"fury_gain": bonus.get("fury_gain", 0.0) + growth.get("fury_gain", 0.0),
		"speed": bonus.get("speed", 0.0) + growth.get("speed", 0.0),
		"fire_resist": minf(bonus.get("fire_resist", 0.0), Health.MAX_FIRE_RESIST),
	}


func _update_stats() -> void:
	_growth = HeroProgress.bonus()
	_gear = ItemStats.worn()
	_uniques = ItemStats.worn_uniques()
	var stats := compute_stats(_growth)
	attack_power = stats["attack"] * (1.0 + (BLESSING_ATTACK if PlayerSession.blessing_left > 0.0 else 0.0))
	_base_defense = stats["defense"]
	critical_chance = stats["crit_chance"]
	critical_damage = stats["crit_damage"]
	fury_gain = 1.0 + stats["fury_gain"]
	player.move_speed = _base_speed * (1.0 + stats["speed"])
	player.dash_cooldown = _base_dash - _growth.get("dash", 0.0)
	health.maximum = stats["health"]
	health.fire_resist = stats["fire_resist"]
	health.defense = _base_defense * (1.0 + (SHIELD_DEFENSE_BONUS if shield_left > 0.0 else 0.0))
	for i in skills.size():
		skills[i] = HeroProgress.ranked_skill(GameDatabase.skills[GameDatabase.skills.find_custom(func(base: Dictionary) -> bool: return base["id"] == skills[i]["id"])], _growth)
		skills[i]["cooldown"] *= (1.0 - minf(_gear.get("cooldown", 0.0), MAX_COOLDOWN_CUT)) * (1.0 - Echoes.value("cooldown"))
		skills[i]["power_ratio"] *= 1.0 + ItemStats.set_skill_bonus(skills[i]["id"])


func turret_time() -> float:
	return ClassSkills.TURRET_TIME + _growth.get("turret", 0.0)


func _on_equipment_changed() -> void:
	_update_stats()
	health.current = minf(health.current, health.maximum)
	health.changed.emit(health.current, health.maximum)
	var shown := Inventory.shown()
	_weapon.show_item(shown.get("weapon", {}))
	_wings.show_item(shown.get("wings", {}))
	_armor.show_items(shown)
	WeaponVisual.update_halo(_halo, _weapon.level)


func after(seconds: float, action: Callable, is_basic := false) -> void:
	_pending.append([seconds, action, is_basic])


func _run_pending(delta: float) -> void:
	var due: Array[Callable] = []
	for entry in _pending:
		entry[0] -= delta
		if entry[0] <= 0.0:
			due.append(entry[1])
	_pending = _pending.filter(func(entry: Array) -> bool: return entry[0] > 0.0)
	for action in due:
		action.call()


## Direção do golpe: o mouse, corrigida para o inimigo mais próximo dessa direção.
func aim_yaw(assist_range: float, half_angle := ATTACK_HALF_ANGLE) -> float:
	var direction := (aim_point() - player.global_position) * Vector3(1, 0, 1)
	if direction.length() < 0.2:
		direction = -player.model.global_basis.z
	var yaw := atan2(-direction.x, -direction.z)
	var best := half_angle
	for monster in monsters_within(player.global_position, assist_range):
		var to_monster := monster.global_position - player.global_position
		var monster_yaw := atan2(-to_monster.x, -to_monster.z)
		var difference := absf(angle_difference(atan2(-direction.x, -direction.z), monster_yaw))
		if difference < best:
			best = difference
			yaw = monster_yaw
	return yaw


## Ponto do chão, na altura do jogador, para onde o mouse aponta.
func aim_point() -> Vector3:
	if aim_override != null:
		return aim_override
	if is_instance_valid(_locked):
		return _locked.global_position
	var camera := player.camera_rig.camera
	var mouse := get_viewport().get_mouse_position()
	var ground := Plane(Vector3.UP, player.global_position.y)
	var point: Variant = ground.intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	return point if point != null else player.global_position - player.model.global_basis.z * 3.0


func _nearest_to(point: Vector3, radius: float) -> Monster:
	var nearest: Monster = null
	for monster in monsters_within(point, radius):
		if nearest == null or flat_distance(point, monster.global_position) < flat_distance(point, nearest.global_position):
			nearest = monster
	return nearest


func flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- Vida e morte ----------------------------------------------------------------------------


func _on_damaged(amount: int, _critical: bool, source: Node3D) -> void:
	if shield_left > 0.0:
		_aegis.ripple(source.global_position if is_instance_valid(source) else player.global_position)
		if has_unique("aegis_thorns") and clock >= _next_thorns:
			_next_thorns = clock + THORNS_WAIT
			_thorns.call_deferred()
	_since_hurt = 0.0
	add_fury(style["when_hurt"])
	Sfx.play("hurt", player, -9.0)
	if GraphicsQuality.options["numbers"]:
		Vfx.floating_text(player, player.global_position + Vector3.UP * 1.9, str(amount), Color("#ff6b5e"))
	player.camera_rig.shake(0.1)


## Couraça da Vingança: o golpe recebido volta em espinhos de luz.
func _thorns() -> void:
	if health.is_dead():
		return
	var here := player.global_position
	Vfx.shockwave(player, here, THORNS_RADIUS, Color(SkillFx.PALETTE["fire"][0], 0.7), 0.3, edge_color())
	SkillFx.burst(player, here + Vector3.UP * 0.9, "shard", SkillFx.PALETTE["fire"][1], 14, 1.3, Vector3.UP, 95.0, 0.7)
	Sfx.play("impact", player, -9.0)
	strike(monsters_within(here, THORNS_RADIUS), THORNS_POWER)


func _on_died(_source: Node3D) -> void:
	_pending.clear()
	_class_skills.return_until = 0.0
	free_shots = 0
	_end_shield()
	_fell_talking = not player.input_enabled
	player.input_enabled = false
	player.play_death()
	player_died.emit()
	after(RESPAWN_DELAY, _respawn)


func _respawn() -> void:
	player.global_position = _respawn_point
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	player.camera_rig.snap()
	player.end_death()
	if not _fell_talking:
		player.input_enabled = true
	busy_left = 0.0
	health.revive()
	player_respawned.emit()
