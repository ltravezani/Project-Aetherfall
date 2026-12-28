class_name ClassSkills
extends RefCounted
## Skills da Arcanista, da Guardiã e do Artífice, e a Fenda da Vanguarda. Cada função tem o nome do "kind" em combat_and_monsters.json.

const AIM_REACH := 12.0
const GOLD := Color(1.0, 0.78, 0.32, 0.95)
const SPIRAL_RADIUS := 6.0
const METEOR_RADIUS := 3.8
const METEOR_DELAY := 0.75
const BLINK_DISTANCE := 8.0
const SNARE_RADIUS := 3.6
const SNARE_TIME := 2.5
const HYMN_HEAL := 0.18
const HYMN_HASTE := 1.15
const HYMN_TIME := 8.0
const TURRET_TIME := 10.0
const ARC_DISTANCE := 7.5
const ARC_WIDTH := 1.8
const RIFT_STEPS := 5
const RIFT_STEP := 2.0
const RIFT_WIDTH := 1.7
const RIFT_STUN := 0.8
const RIFT_BURN_POWER := 0.35
const CHAIN_TARGETS := 5
const CHAIN_REACH := 7.0
const CHAIN_LOSS := 0.85
const RAIN_RADIUS := 3.6
const RAIN_WAVES := 6
const RAIN_TIME := 2.5
const RAIN_LAST_POWER := 0.35
const BOMB_FLIGHT := 0.4
const BOMB_FUSE := 0.55
const BOMB_PULL := 5.0
const BOMB_RADIUS := 3.4
const BOMB_CLUSTER_POWER := 0.12

# Itens únicos.
## Coroa do Eco Estelar: quando a terceira onda chega ao centro, e a parte do dano.
const ECHO_DELAY := 1.12
const ECHO_POWER := 0.35
## Cajado do Cometa Solitário.
const COMET_POWER := 1.25
const COMET_RADIUS := METEOR_RADIUS * 0.7
const COMET_STUN := 1.0
## Botas do Caminho de Volta.
const RETURN_TIME := 3.0
## Braçadeiras da Flecha que Volta.
const ARROW_RETURN_POWER := 0.4
## Calças das Raízes Famintas.
const SPREAD_RADIUS := 5.0
const SPREAD_TIME := 1.5
## Amuleto do Canto sem Fim.
const FREE_SHOTS := 3
## Óculos dos Gêmeos de Latão.
const TWIN_POWER := 0.6
## Botas da Corda Infinita.
const REWIND_TIME := 4.0
const REWIND_REACH := 1.6
## Lâmina do Prisma Partido.
const SPLIT_POWER := 0.4
## Elmo do Último Portão.
const RIFT_RETURN_TIME := 1.0
const RIFT_RETURN_POWER := 0.6
## Luvas dos Minutos Roubados.
const STOLEN_TIME := 0.5
## Botas do Céu Paciente: levas a mais, até onde a chuva enxerga e quanto anda por leva.
const FOLLOW_WAVES := 2
const FOLLOW_REACH := 9.0
const FOLLOW_STEP := 2.4
## Caldeira Inquieta.
const BOUNCE_REACH := 9.0
const BOUNCE_POWER := 0.6

var _combat: PlayerCombat
## Até quando, no relógio do combate, o Passo Etéreo pode voltar.
var return_until := 0.0

var _return_point := Vector3.ZERO
var _return_mark: Node3D

static var _fade: GradientTexture2D
static var _rock: ArrayMesh
static var _ticks: ArrayMesh
static var _bomb: ArrayMesh


func _init(combat: PlayerCombat) -> void:
	_combat = combat


# --- Vanguarda da Lâmina ----------------------------------------------------------------------


## A espada desce e o chão se abre em linha reta, até uma parede ou a beira do piso.
func line_quake(skill: Dictionary) -> void:
	var player := _combat.player
	_combat.busy_left = 0.6
	var yaw := _combat.aim_yaw(RIFT_STEPS * RIFT_STEP, PlayerCombat.RANGED_HALF_ANGLE)
	player.play_action("Sword_Attack", 0.6, 0.2, yaw)
	Sfx.play("swing", player, -6.0)
	var way := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var struck: Array[Monster] = []
	_combat.after(0.26, func() -> void:
		player.camera_rig.shake(0.25)
		SkillFx.hold(player, 0.05)
		var from := player.global_position
		var hot: Color = SkillFx.PALETTE["fire"][0]
		var places: Array[Vector3] = []
		var space := player.get_world_3d().direct_space_state
		for i in RIFT_STEPS:
			var place := _on_ground(from + way * RIFT_STEP * (i + 0.7))
			var sight := PhysicsRayQueryParameters3D.create(from + Vector3.UP, place + Vector3.UP, 1 | DungeonBuilder.WALL_LAYER)
			if not player.get_parent().call("has_floor", Vector2(place.x, place.z)) or not space.intersect_ray(sight).is_empty():
				break
			places.append(place)
		if places.is_empty():
			places.append(from)
		for i in places.size():
			_combat.after(i * 0.06, _open_rift.bind(places[i], skill, struck, i == places.size() - 1))
		if _combat.has_unique("rift_return"):
			# Volta da ponta até o herói e fere de novo quem ainda estiver no caminho.
			var back := skill.duplicate()
			back["power_ratio"] = skill["power_ratio"] * RIFT_RETURN_POWER
			var again: Array[Monster] = []
			for i in places.size():
				_combat.after(RIFT_RETURN_TIME + i * 0.06, _open_rift.bind(places[places.size() - 1 - i], back, again, i == places.size() - 1))
		if skill["has_milestone"]:
			_combat.after(0.85, func() -> void:
				Sfx.play("impact", player, -7.0, 0.2)
				var burnt: Array[Monster] = []
				for place in places:
					SkillFx.burst(player, place + Vector3.UP * 0.1, "ember", hot, 12, 1.8, Vector3.UP, 25.0, 0.8)
					SkillFx.flip(player, place + Vector3.UP * 0.9, "blast", Color.WHITE, 2.8)
					for monster in _combat.monsters_within(place, RIFT_WIDTH):
						if not monster in burnt:
							burnt.append(monster)
				_combat.strike(burnt, skill["power_ratio"] * RIFT_BURN_POWER)))


func _open_rift(place: Vector3, skill: Dictionary, struck: Array[Monster], is_last: bool) -> void:
	var player := _combat.player
	var hot: Color = SkillFx.PALETTE["gold" if skill["has_milestone"] else "fire"][0]
	SkillFx.mark(player, place, "crack", RIFT_WIDTH * 1.1, hot, 2.4, 0.06)
	SkillFx.burst(player, place + Vector3.UP * 0.1, "shard", SkillFx.PALETTE["earth"][0], 8, 1.1, Vector3.UP, 35.0, 0.5)
	SkillFx.dust_ring(player, place, 0.7, 7)
	SkillFx.flash(player, place + Vector3.UP * 0.4, hot, 1.8)
	if skill["rank"] >= 3:
		SkillFx.burst(player, place + Vector3.UP * 0.1, "ember", hot, 8, 1.2, Vector3.UP, 30.0, 0.5)
	if is_last:
		SkillFx.light(player, place, hot)
		SkillFx.flip(player, place + Vector3.UP * 0.8, "smoke", Color(0.72, 0.6, 0.5, 0.6), 4.0)
	Sfx.play("break", player, -9.0, 0.2)
	_combat.break_props_at(place, RIFT_WIDTH)
	var fresh := _combat.monsters_within(place, RIFT_WIDTH).filter(func(monster: Monster) -> bool: return not monster in struck)
	struck.append_array(fresh)
	_combat.strike(fresh, skill["power_ratio"])
	for monster: Monster in fresh:
		monster.stun(RIFT_STUN)


# --- Arcanista Etéreo ------------------------------------------------------------------------


## Espíritos saem em espiral do corpo; o dano vem em duas ondas.
func aoe_ranged(skill: Dictionary) -> void:
	var player := _combat.player
	_combat.busy_left = 0.6
	_combat.grip.high = true
	player.play_action("Spell_Simple_Shoot", 0.6, 0.75, player.model.rotation.y)
	Sfx.play("crystal", player, -6.0)
	var center := player.global_position + Vector3.UP
	# Com o marco, os espíritos e a runa ficam brancos e dourados.
	var tone: Array = SkillFx.PALETTE["gold" if skill["has_milestone"] else "arcane"]
	SkillFx.mark(player, player.global_position, "rune", 2.6, tone[0], 1.5, 0.25)
	for i in 8:
		var spirit := Node3D.new()
		player.get_parent().add_child(spirit)
		spirit.global_position = center
		MonsterVisual.blob(spirit, Vector3.ZERO, Vector3.ONE * 0.26, PlayerBolt.glow_material(tone[1]))
		Steampunk.add_halo(spirit, Vector3.ZERO, tone[1], 1.3)
		FxRibbon.follow(spirit, tone[0], 0.38, 0.32)
		if _combat.edge_color().a > 0.0:
			FxRibbon.follow(spirit, _combat.edge_color(), 0.1, 0.4)
		var start := TAU * i / 8.0
		var tween := spirit.create_tween()
		tween.tween_method(func(part: float) -> void:
			var angle := start + part * 3.6
			spirit.global_position = center + Vector3(cos(angle), sin(part * PI) * 0.5, sin(angle)) * (0.6 + part * SPIRAL_RADIUS)
			spirit.rotation.y = -angle + PI
			spirit.scale = Vector3.ONE * minf(1.0, (1.0 - part) * 4.0 + 0.01), 0.0, 1.0, 0.95)
		tween.tween_callback(spirit.queue_free)
	for wave: float in [0.28, 0.62]:
		_combat.after(wave, func() -> void:
			var radius := SPIRAL_RADIUS * (0.65 if wave < 0.5 else 1.0)
			SkillFx.flip(player, player.global_position, "vortex", Color(tone[0], 0.2), radius * 2.1, true)
			Vfx.shockwave(player, player.global_position, radius, Color(tone[0], 0.4), 0.35, _combat.edge_color())
			if skill["rank"] >= 3:
				SkillFx.burst(player, player.global_position + Vector3.UP * 0.6, "star", tone[1], 14, 0.9, Vector3.UP, 70.0, radius * 0.6)
			_combat.break_props_at(player.global_position, radius)
			var struck := _combat.strike(_combat.monsters_within(player.global_position, radius), skill["power_ratio"] / 2.0)
			if skill["has_milestone"] and struck > 0:
				_combat.add_fury(minf(struck * 3.0, 12.0)))
	if _combat.has_unique("spiral_return"):
		_combat.after(ECHO_DELAY - 0.42, _echo_spirits.bind(tone))
		_combat.after(ECHO_DELAY, func() -> void:
			var here := player.global_position
			SkillFx.flash(player, here + Vector3.UP, tone[1], 2.6)
			SkillFx.burst(player, here + Vector3.UP, "star", tone[1], 16, 1.2, Vector3.UP, 120.0)
			Sfx.play("crystal", player, -8.0, 0.2)
			_combat.strike(_combat.monsters_within(here, SPIRAL_RADIUS), skill["power_ratio"] * ECHO_POWER))


## Coroa do Eco Estelar: os espíritos voltam de fora para o centro.
func _echo_spirits(tone: Array) -> void:
	var player := _combat.player
	for i in 8:
		var spirit := Node3D.new()
		player.get_parent().add_child(spirit)
		MonsterVisual.blob(spirit, Vector3.ZERO, Vector3.ONE * 0.2, PlayerBolt.glow_material(tone[0]))
		var start := TAU * i / 8.0
		var place := func(part: float) -> void:
			var angle := start - part * 1.6
			spirit.global_position = player.global_position + Vector3(cos(angle), 0, sin(angle)) * SPIRAL_RADIUS * (1.0 - part) + Vector3.UP
		place.call(0.0)
		FxRibbon.follow(spirit, tone[1], 0.3, 0.3)
		var tween := spirit.create_tween()
		tween.tween_method(place, 0.0, 1.0, 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_callback(spirit.queue_free)


## Círculo dourado no chão e, logo depois, cinco meteoros.
func aoe_ground(skill: Dictionary) -> void:
	var player := _combat.player
	var target := _ground_aim()
	_combat.busy_left = 0.55
	_combat.grip.high = true
	player.play_action("Spell_Simple_Shoot", 0.55, 0.7, _yaw_to(target))
	Sfx.play("shield", player, -10.0)
	if _combat.has_unique("lone_meteor"):
		_lone_comet(target, skill)
		return
	Vfx.telegraph(player, target, METEOR_RADIUS, METEOR_DELAY + 0.5).set_instance_shader_parameter("ring_color", Color(GOLD, 0.6))
	for i in 5:
		var offset := Vector2.from_angle(TAU * i / 5.0 + 0.5) * (METEOR_RADIUS * 0.55 if i > 0 else 0.0)
		var landing := _on_ground(target + Vector3(offset.x, 0.0, offset.y))
		var delay := METEOR_DELAY - 0.35 + i * 0.12
		_combat.after(delay, _drop_meteor.bind(landing, skill, i == 0))
	for wave in 3:
		_combat.after(METEOR_DELAY + wave * 0.22, func() -> void:
			player.camera_rig.shake(0.22)
			_combat.break_props_at(target, METEOR_RADIUS)
			_combat.strike(_combat.monsters_within(target, METEOR_RADIUS), skill["power_ratio"] / 3.0))
	if skill["has_milestone"]:
		for burn in 3:
			_combat.after(METEOR_DELAY + 1.0 + burn * 0.6, func() -> void:
				SkillFx.burst(player, target + Vector3.UP * 0.1, "ember", SkillFx.PALETTE["fire"][0], 22, 1.7, Vector3.UP, 25.0, METEOR_RADIUS * 0.65)
				SkillFx.burst(player, target + Vector3.UP * 0.2, "smoke", Color(0.16, 0.12, 0.11, 0.4), 6, 1.0, Vector3.UP, 30.0, METEOR_RADIUS * 0.4)
				_combat.strike(_combat.monsters_within(target, METEOR_RADIUS), skill["power_ratio"] * 0.15))


## Cajado do Cometa Solitário: um meteoro só, maior e mais forte, em uma área menor.
func _lone_comet(target: Vector3, skill: Dictionary) -> void:
	var player := _combat.player
	Vfx.telegraph(player, target, COMET_RADIUS, METEOR_DELAY + 0.2).set_instance_shader_parameter("ring_color", Color(SkillFx.PALETTE["fire"][0], 0.7))
	_combat.after(METEOR_DELAY - 0.35, _drop_meteor.bind(target, skill, true, 1.25))
	_combat.after(METEOR_DELAY, func() -> void:
		player.camera_rig.shake(0.45)
		Vfx.shockwave(player, target, COMET_RADIUS * 1.15, Color(SkillFx.PALETTE["fire"][0], 0.7), 0.4, _combat.edge_color())
		SkillFx.burst(player, target + Vector3.UP * 0.1, "shard", Color("#3a2620"), 16, 1.4, Vector3.UP, 50.0, 0.8)
		SkillFx.dust_ring(player, target, COMET_RADIUS * 0.5, 18)
		_combat.break_props_at(target, COMET_RADIUS)
		var targets := _combat.monsters_within(target, COMET_RADIUS)
		_combat.strike(targets, skill["power_ratio"] * COMET_POWER)
		for monster in targets:
			monster.stun(COMET_STUN))
	if skill["has_milestone"]:
		for burn in 3:
			_combat.after(METEOR_DELAY + 1.0 + burn * 0.6, func() -> void:
				SkillFx.burst(player, target + Vector3.UP * 0.1, "ember", SkillFx.PALETTE["fire"][0], 18, 1.6, Vector3.UP, 25.0, COMET_RADIUS * 0.65)
				_combat.strike(_combat.monsters_within(target, COMET_RADIUS), skill["power_ratio"] * 0.15))


## Pedra em brasa com cauda de fogo; a sombra cresce no chão até a queda, e o buraco fica por três segundos.
func _drop_meteor(landing: Vector3, skill: Dictionary, is_first: bool, size := 0.62) -> void:
	const FALL := 0.35
	var player := _combat.player
	var fire: Array = SkillFx.PALETTE["fire"]
	var meteor := Node3D.new()
	player.get_parent().add_child(meteor)
	meteor.global_position = landing + Vector3(3.5, 11.0, -1.4)
	var stone := MeshInstance3D.new()
	stone.mesh = _meteor_rock()
	stone.scale = Vector3.ONE * (size if is_first else 0.46)
	stone.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
	meteor.add_child(stone)
	Steampunk.add_halo(meteor, Vector3.ZERO, fire[0], 2.6 * maxf(1.0, size / 0.62))
	FxRibbon.follow(meteor, fire[0], 0.95 * maxf(1.0, size / 0.62), 0.26)
	FxRibbon.follow(meteor, fire[1], 0.35, 0.18)
	var shadow := Vfx.telegraph(player, landing, 1.3, FALL + 0.05)
	shadow.set_instance_shader_parameter("ring_color", Color(0.05, 0.02, 0.02, 0.9))
	var tween := meteor.create_tween()
	tween.tween_property(meteor, "global_position", landing, FALL).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(stone, "rotation", stone.rotation + Vector3(5, 3, 0), FALL)
	tween.tween_callback(func() -> void:
		SkillFx.mark(player, landing, "crack" if is_first else "burn", 2.0 if is_first else 1.5, fire[0], 3.0)
		SkillFx.flash(player, landing + Vector3.UP * 0.4, fire[0], 2.4)
		SkillFx.flip(player, landing + Vector3.UP * 1.1, "explosion" if is_first else "blast", Color.WHITE, (5.0 if is_first else 3.6) * maxf(1.0, size))
		SkillFx.burst(player, landing + Vector3.UP * 0.1, "shard", Color("#3a2620"), 7, 1.0, Vector3.UP, 45.0)
		SkillFx.burst(player, landing + Vector3.UP * 0.1, "spark", fire[1], 9, 1.0, Vector3.UP, 60.0)
		if skill["rank"] >= 3:
			SkillFx.burst(player, landing + Vector3.UP * 0.3, "smoke", Color(0.18, 0.13, 0.12, 0.45), 5, 1.1, Vector3.UP, 30.0)
		if is_first:
			SkillFx.light(player, landing, fire[0], 3.0, 0.7, 9.0)
			SkillFx.hold(player, 0.05)
			if skill["has_milestone"]:
				SkillFx.mark(player, landing, "burn", METEOR_RADIUS if size < 1.0 else COMET_RADIUS, Color("#ff5a1a"), 3.4, 0.4)
		Sfx.play("impact", meteor, -8.0, 0.2)
		meteor.queue_free())


## Pedra irregular com veios acesos.
static func _meteor_rock() -> ArrayMesh:
	if _rock == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 9
		var stone := MeshKit.begin()
		var veins := MeshKit.begin()
		var rows: Array[PackedVector3Array] = []
		for i in 7:
			var row := PackedVector3Array()
			for k in 9:
				var polar := PI * i / 6.0
				var angle := TAU * k / 9.0
				row.append(Vector3(sin(polar) * cos(angle), cos(polar), sin(polar) * sin(angle)) * rng.randf_range(0.82, 1.12))
			rows.append(row)
		for i in 6:
			for k in 9:
				var next := (k + 1) % 9
				MeshKit.quad(stone, rows[i][k], rows[i][next], rows[i + 1][next], rows[i + 1][k], Color.WHITE)
				if (i + k) % 3 == 0:
					MeshKit.tube(veins, [rows[i][k] * 1.0, rows[i + 1][next] * 1.0], [0.07, 0.05], 5)
		var look := MeshKit.matte(Color("#2e211d"))
		look.cull_mode = BaseMaterial3D.CULL_DISABLED
		stone.set_material(look)
		_rock = stone.commit()
		veins.set_material(MeshKit.matte(Color("#ff8a2e"), 2.2))
		veins.commit(_rock)
	return _rock


## Teleporte curto na direção da mira, sem atravessar paredes nem cair fora do chão.
func mobility(skill: Dictionary) -> void:
	var player := _combat.player
	var from := player.global_position
	var way := (_combat.aim_point() - from) * Vector3(1, 0, 1)
	# Quem está andando foge para onde anda; parado, vai para o lado do mouse.
	var pace := player.velocity * Vector3(1, 0, 1)
	if _combat.aim_override == null and GraphicsQuality.options["auto_aim"] and pace.length() > 1.0:
		way = pace.normalized() * BLINK_DISTANCE
	if way.length() < 0.5:
		way = -player.model.global_basis.z * BLINK_DISTANCE
	way = way.limit_length(BLINK_DISTANCE)
	var space := player.get_world_3d().direct_space_state
	var landing := from
	# Avança meio metro por vez e para no primeiro obstáculo ou vão.
	var body := SphereShape3D.new()
	body.radius = 0.45
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = 1 | 16
	for i in range(1, floori(way.length() / 0.5) + 1):
		var point := from + way.normalized() * i * 0.5
		if not player.get_parent().call("has_floor", Vector2(point.x, point.z)):
			break
		point = _on_ground(point)
		query.transform = Transform3D(Basis.IDENTITY, point + Vector3.UP * 1.1)
		if absf(point.y - landing.y) > 0.6 or not space.intersect_shape(query, 1).is_empty():
			break
		landing = point
	var tone: Array = SkillFx.PALETTE["arcane"]
	SkillFx.silhouette(player.model.get_node("Character"), tone[0])
	SkillFx.flip(player, from + Vector3.UP, "vortex", Color(tone[0], 0.6), 2.4, false, 1.3)
	SkillFx.flip(player, landing + Vector3.UP, "vortex", Color(tone[0], 0.6), 2.8, false, 1.3)
	if skill["has_milestone"]:
		SkillFx.mark(player, from, "rune", 2.5, SkillFx.PALETTE["gold"][0], 1.0, 0.1)
		SkillFx.flash(player, from + Vector3.UP, SkillFx.PALETTE["gold"][1], 3.2)
		SkillFx.burst(player, from + Vector3.UP, "star", SkillFx.PALETTE["gold"][1], 20, 1.5, Vector3.UP, 180.0)
		var near := _combat.monsters_within(from, 2.5)
		_combat.strike(near, 0.6)
		for monster in near:
			monster.stun(1.0)
	if _combat.has_unique("blink_back"):
		_remember_start(from)
	player.global_position = landing + Vector3.UP * 0.05
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	player.model.rotation.y = atan2(-way.x, -way.z)
	_combat.cast_free(false, 0.35)
	player.protect(0.35)
	FxRibbon.between(player, from + Vector3.UP, landing + Vector3.UP, tone[0], 0.9, 0.5)
	if _combat.edge_color().a > 0.0:
		FxRibbon.between(player, from + Vector3.UP, landing + Vector3.UP, _combat.edge_color(), 0.2, 0.6)
	_light_column(landing, tone[0])
	SkillFx.burst(player, landing + Vector3.UP * 0.8, "star", tone[1], 14, 0.9, Vector3.UP, 120.0)
	if skill["rank"] >= 3:
		SkillFx.burst(player, from.lerp(landing, 0.5) + Vector3.UP, "star", tone[0], 12, 0.7, Vector3.UP, 180.0)
	Sfx.play("dash", player, -5.0)


## Botas do Caminho de Volta: uma marca fica no ponto de partida enquanto a volta estiver valendo.
func _remember_start(point: Vector3) -> void:
	_return_point = point
	return_until = _combat.clock + RETURN_TIME
	_return_mark = SkillFx.mark(_combat.player, point, "rune", 1.5, SkillFx.PALETTE["gold"][0], RETURN_TIME / 0.6, 0.1)
	_combat.after(RETURN_TIME, _forget_start.bind(return_until))


func _forget_start(until: float) -> void:
	if until != return_until:
		return
	return_until = 0.0
	if is_instance_valid(_return_mark):
		_return_mark.queue_free()


func blink_back() -> void:
	var player := _combat.player
	var from := player.global_position
	var tone: Array = SkillFx.PALETTE["gold"]
	SkillFx.silhouette(player.model.get_node("Character"), tone[0])
	player.global_position = _return_point + Vector3.UP * 0.05
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	player.protect(0.35)
	_combat.cast_free(false, 0.35)
	FxRibbon.between(player, from + Vector3.UP, _return_point + Vector3.UP, tone[0], 0.9, 0.5)
	_light_column(_return_point, tone[0])
	SkillFx.burst(player, _return_point + Vector3.UP * 0.8, "star", tone[1], 14, 0.9, Vector3.UP, 120.0)
	Sfx.play("dash", player, -5.0, 0.2)
	_forget_start(return_until)


## Coluna curta de luz na chegada.
func _light_column(foot: Vector3, color: Color) -> void:
	var column := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.42
	tube.bottom_radius = 0.55
	tube.height = 3.2
	tube.radial_segments = 14
	tube.cap_top = false
	tube.cap_bottom = false
	column.mesh = tube
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.albedo_color = Color(color, 0.55)
	look.albedo_texture = _column_fade()
	column.material_override = look
	column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_combat.player.get_parent().add_child(column)
	column.global_position = foot + Vector3.UP * 1.6
	var tween := column.create_tween().set_parallel()
	tween.tween_property(column, "scale", Vector3(0.05, 1.25, 0.05), 0.35).set_ease(Tween.EASE_IN)
	tween.tween_property(look, "albedo_color:a", 0.0, 0.35)
	tween.chain().tween_callback(column.queue_free)


## Forte no chão e transparente no alto.
static func _column_fade() -> GradientTexture2D:
	if _fade == null:
		_fade = GradientTexture2D.new()
		_fade.gradient = Gradient.new()
		_fade.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE])
		_fade.width = 4
		_fade.height = 32
		_fade.fill_from = Vector2.ZERO
		_fade.fill_to = Vector2(0, 1)
	return _fade


## Raio que passa de um inimigo ao mais próximo que ainda não foi atingido.
func chain(skill: Dictionary) -> void:
	var player := _combat.player
	_combat.busy_left = 0.5
	_combat.grip.high = false
	var aim := _ground_aim()
	player.play_action("Spell_Simple_Shoot", 0.5, 0.75, _yaw_to(aim))
	Sfx.play("crystal", player, -5.0, 0.15)
	var first := _nearest_fresh(aim, 3.0, [])
	_combat.after(0.16, func() -> void:
		var hand := _combat.weapon_tip().global_position
		var start := first if is_instance_valid(first) and first.is_alive() else _nearest_fresh(aim, 3.0, [])
		if start == null:
			SkillFx.lightning(player, hand, aim + Vector3.UP * 0.3, SkillFx.PALETTE["arcane"][0], 0.3, 0.2)
			SkillFx.burst(player, aim + Vector3.UP * 0.2, "star", SkillFx.PALETTE["arcane"][1], 8, 0.8)
			return
		_jump(skill, hand, start, [], 1.0))


## O alvo pode ter sumido enquanto o raio vinha; por isso ele chega sem tipo.
func _jump(skill: Dictionary, from: Vector3, aimed: Variant, struck: Array[Monster], share: float) -> void:
	if not is_instance_valid(aimed) or not aimed.is_alive():
		return
	var target: Monster = aimed
	var player := _combat.player
	var golden: bool = skill["has_milestone"]
	var tone: Array = SkillFx.PALETTE["gold" if golden else "arcane"]
	var chest := target.global_position + Vector3.UP * minf(1.2, target.body_radius + 0.6)
	SkillFx.lightning(player, from, chest, tone[0], 0.34, 0.24)
	if skill["rank"] >= 3:
		SkillFx.lightning(player, from, chest, tone[1], 0.22, 0.1)
	if _combat.edge_color().a > 0.0:
		SkillFx.lightning(player, from, chest, _combat.edge_color(), 0.26, 0.08)
	SkillFx.flash(player, chest, tone[1], 1.9, "raio", 0.22)
	SkillFx.burst(player, chest, "star", tone[1], 7, 0.9, Vector3.UP, 120.0)
	SkillFx.light(player, chest, tone[0], 1.8, 0.25)
	Sfx.play("crystal", target, -11.0, 0.3)
	_combat.break_props_at(target.global_position, 1.2)
	_combat.strike([target], skill["power_ratio"] * share)
	if not struck.is_empty() and _combat.has_unique("chain_refund"):
		_steal_time(chest)
	struck.append(target)
	if struck.size() >= (8 if golden else CHAIN_TARGETS):
		return
	var here := target.global_position
	var next := _nearest_fresh(here, CHAIN_REACH, struck)
	if next != null:
		_combat.after(0.09, _jump.bind(skill, chest, next, struck, share * (0.95 if golden else CHAIN_LOSS)))


## Luvas dos Minutos Roubados: o salto adianta a recarga das outras skills.
func _steal_time(from: Vector3) -> void:
	var player := _combat.player
	for i in _combat.cooldowns.size():
		if _combat.skills[i]["kind"] != "chain":
			_combat.cooldowns[i] = maxf(0.0, _combat.cooldowns[i] - STOLEN_TIME)
	FxRibbon.between(player, from, player.global_position + Vector3.UP * 1.2, SkillFx.PALETTE["gold"][0], 0.12, 0.35)


func _nearest_fresh(point: Vector3, reach: float, struck: Array[Monster]) -> Monster:
	var best: Monster = null
	for monster in _combat.monsters_within(point, reach):
		if not monster in struck and (best == null or _combat.flat_distance(point, monster.global_position) < _combat.flat_distance(point, best.global_position)):
			best = monster
	return best


# --- Guardiã Silvestre -----------------------------------------------------------------------


func cone_ranged(skill: Dictionary) -> void:
	var player := _combat.player
	_combat.busy_left = 0.45 / _combat.haste
	var yaw := _combat.aim_yaw(PlayerCombat.RANGED_RANGE, PlayerCombat.RANGED_HALF_ANGLE)
	player.play_action("Pistol_Shoot", _combat.busy_left, 0.75, yaw)
	Sfx.play("swing", player, -8.0)
	_combat.after(0.14, func() -> void:
		var string := player.global_position + Vector3(-sin(yaw), 0, -cos(yaw)) * 0.55 + Vector3.UP * PlayerBolt.HEIGHT
		SkillFx.flash(player, string, SkillFx.PALETTE["nature"][1], 1.3, "estrela")
		if skill["rank"] >= 3:
			SkillFx.burst(player, string, "leaf", _combat.effect_color(), 9, 1.3, Vector3(-sin(yaw), 0.2, -cos(yaw)), 40.0)
		for fan: float in [-0.2, 0.0, 0.2, -0.38, 0.38] if skill["has_milestone"] else [-0.2, 0.0, 0.2]:
			# As duas flechas de fora, do marco, são douradas.
			var tone: Color = _combat.effect_color() if absf(fan) < 0.3 else SkillFx.PALETTE["gold"][0]
			var arrow := PlayerBolt.launch(_combat, yaw + fan, "arrow", tone, skill["power_ratio"] * (0.7 if absf(fan) < 0.3 else 0.35))
			arrow.pierces = true
			if _combat.has_unique("arrow_return"):
				arrow.returns = ARROW_RETURN_POWER)


## Raízes brotam do chão e prendem quem estiver na área.
func cc_aoe(skill: Dictionary) -> void:
	var player := _combat.player
	var target := _ground_aim()
	_combat.busy_left = 0.5
	_combat.grip.high = true
	player.play_action("Spell_Simple_Shoot", 0.5, 0.7, _yaw_to(target))
	var held := 3.5 if skill["has_milestone"] else SNARE_TIME
	# O chão racha antes de as raízes saírem.
	_combat.after(0.1, func() -> void: SkillFx.mark(player, target, "root", SNARE_RADIUS, _combat.effect_color(), held + 0.8, 0.22))
	_combat.after(0.3, func() -> void:
		Sfx.play("break", player, -8.0, 0.1)
		SkillFx.burst(player, target + Vector3.UP * 0.1, "shard", SkillFx.PALETTE["earth"][0], 14, 0.8, Vector3.UP, 35.0, SNARE_RADIUS * 0.45)
		SkillFx.dust_ring(player, target, SNARE_RADIUS * 0.5, 14)
		if skill["rank"] >= 3:
			SkillFx.burst(player, target + Vector3.UP * 0.6, "leaf", SkillFx.PALETTE["nature"][0], 14, 1.2, Vector3.UP, 50.0, SNARE_RADIUS * 0.5)
		_grow_roots(target, held, skill["has_milestone"])
		var targets := _combat.monsters_within(target, SNARE_RADIUS)
		if _combat.has_unique("root_spread"):
			for monster in targets:
				_watch_rooted(monster, held)
		_combat.strike(targets, skill["power_ratio"])
		for monster in targets:
			monster.stun(held)
		if skill["has_milestone"]:
			_combat.after(1.4, func() -> void:
				Vfx.shockwave(player, target, SNARE_RADIUS, Color(SkillFx.PALETTE["gold"][0], 0.5), 0.35, _combat.edge_color())
				SkillFx.burst(player, target + Vector3.UP * 0.8, "star", SkillFx.PALETTE["gold"][0], 16, 1.0, Vector3.UP, 60.0, SNARE_RADIUS * 0.5)
				_combat.strike(_combat.monsters_within(target, SNARE_RADIUS), skill["power_ratio"] * 0.4)))


## Calças das Raízes Famintas: quem morre preso passa as raízes ao vizinho mais próximo, que também pode passá-las adiante.
func _watch_rooted(monster: Monster, held: float) -> void:
	var until := _combat.clock + held
	monster.died.connect(func(dead: Monster) -> void:
		if _combat.clock > until or not _combat.is_inside_tree():
			return
		var next: Monster = null
		for other in _combat.monsters_within(dead.global_position, SPREAD_RADIUS):
			if other.state != Monster.State.STUNNED and (next == null or _combat.flat_distance(dead.global_position, other.global_position) < _combat.flat_distance(dead.global_position, next.global_position)):
				next = other
		if next == null:
			return
		FxRibbon.between(_combat.player, dead.global_position + Vector3.UP * 0.2, next.global_position + Vector3.UP * 0.2, SkillFx.PALETTE["nature"][0], 0.35, 0.6)
		_grow_roots(_on_ground(next.global_position), SPREAD_TIME, false, 1.1, 6)
		next.stun(SPREAD_TIME)
		_watch_rooted(next, SPREAD_TIME), CONNECT_ONE_SHOT)


## As raízes ficam enquanto a prisão durar e murcham no fim. Com o marco, têm botões dourados.
func _grow_roots(center: Vector3, seconds: float, golden: bool, radius := SNARE_RADIUS, count := 14) -> void:
	var tool := MeshKit.begin()
	var glow := MeshKit.begin()
	for i in count:
		var angle := TAU * i / count + randf() * 0.3
		var out := Vector3(cos(angle), 0, sin(angle))
		var foot := _on_ground(center + out * randf_range(0.6, radius)) - center
		var tall := randf_range(0.8, 1.7)
		var side := out.cross(Vector3.UP) * randf_range(-0.6, 0.6)
		var path := [foot + Vector3.DOWN * 0.2, foot + side * 0.4 + Vector3.UP * tall * 0.6, foot - out * 0.4 + side + Vector3.UP * tall, foot - out * 0.8 + side * 0.6 + Vector3.UP * tall * 0.8]
		MeshKit.tube(tool, path, [0.16, 0.11, 0.07, 0.01], 6)
		MeshKit.lathe(glow, [Vector2(0.0, -0.09), Vector2(0.09, 0.0), Vector2(0.0, 0.11)], 6, Color.WHITE, path[2])
	var roots := Node3D.new()
	roots.name = "Roots"
	_combat.player.get_parent().add_child(roots)
	roots.global_position = center
	var bark := MeshKit.matte(Color("#5b7a44"))
	var buds := MeshKit.matte(SkillFx.PALETTE["gold"][0] if golden else Color(_combat.effect_color(), 1.0), 1.4)
	MeshKit.instance(roots, tool, bark)
	MeshKit.instance(roots, glow, buds)
	roots.scale.y = 0.05
	var tween := roots.create_tween()
	tween.tween_property(roots, "scale:y", 1.0, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(bark, "albedo_color", Color("#4a3c2c"), 0.5).set_delay(seconds - 0.72)
	tween.parallel().tween_property(buds, "emission_energy_multiplier", 0.0, 0.5).set_delay(seconds - 0.72)
	tween.tween_property(roots, "scale", Vector3(0.75, 0.05, 0.75), 0.45).set_ease(Tween.EASE_IN)
	tween.tween_callback(roots.queue_free)


func buff_heal(skill: Dictionary) -> void:
	var player := _combat.player
	var amount: float = player.health.maximum * (HYMN_HEAL + skill["more_ratio"])
	player.health.heal(amount)
	_combat.hasten(HYMN_HASTE, HYMN_TIME)
	if _combat.has_unique("free_shots"):
		_combat.free_shots = FREE_SHOTS
	_combat.cast_free(true, 0.6)
	if skill["has_milestone"]:
		for second in 8:
			_combat.after(second + 1.0, func() -> void:
				if not player.health.is_dead():
					player.health.heal(player.health.maximum * 0.01))
	Sfx.play("level_up", player, -12.0)
	Vfx.floating_text(player, player.global_position + Vector3.UP * 2.0, "+%d" % roundi(amount), Color("#7dff9b"))
	var tone: Array = SkillFx.PALETTE["gold" if skill["has_milestone"] else "nature"]
	_leaf_spiral(tone[0], 3 if skill["rank"] >= 3 else 2)
	_foot_ring(tone[0])
	SkillFx.light(player, player.global_position, tone[0], 1.8, 0.8)


## Folhas que sobem girando em volta do herói.
func _leaf_spiral(color: Color, arms: int) -> void:
	const LEAVES := 12
	const TIME := 1.5
	var spiral := Node3D.new()
	_combat.player.add_child(spiral)
	var look := MeshKit.matte(color, 0.9)
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in arms * LEAVES:
		var leaf := MeshInstance3D.new()
		leaf.mesh = SkillFx._mesh("leaf")
		leaf.material_override = look
		leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		leaf.scale = Vector3.ONE * 0.01
		spiral.add_child(leaf)
		var start := TAU * (i % arms) / arms
		var wait := (i / arms) * 0.055
		var tween := leaf.create_tween()
		tween.tween_interval(wait)
		tween.tween_method(func(part: float) -> void:
			var angle := start + part * 7.5
			leaf.position = Vector3(cos(angle), 0.0, sin(angle)) * (1.15 - part * 0.55) + Vector3.UP * (0.1 + part * 2.5)
			leaf.rotation = Vector3(part * 9.0, -angle, part * 6.0)
			leaf.scale = Vector3.ONE * 1.9 * minf(1.0, minf(part * 6.0, (1.0 - part) * 4.0) + 0.01), 0.0, 1.0, TIME - 0.6)
	spiral.create_tween().tween_callback(spiral.queue_free).set_delay(TIME)


## Aro de folhas nos pés enquanto a pressa do hino durar.
func _foot_ring(color: Color) -> void:
	var old := _combat.player.get_node_or_null("HymnRing")
	if old != null:
		old.free()
	var ring := MeshInstance3D.new()
	ring.name = "HymnRing"
	var tool := MeshKit.begin()
	for i in 16:
		var angle := TAU * i / 16.0
		var out := Vector3(cos(angle), 0, sin(angle))
		var along := Vector3(-sin(angle), 0, cos(angle))
		var tip := out * 0.98 + along * 0.2
		for flip: float in [-1.0, 1.0]:
			MeshKit.triangle(tool, out * 0.86, out * 0.92 + along * 0.08 + out * flip * 0.05, tip, Color.WHITE)
	ring.mesh = tool.commit()
	var look := MeshKit.matte(color, 1.3)
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = look
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position.y = 0.08
	_combat.player.add_child(ring)
	var tween := ring.create_tween()
	tween.tween_property(ring, "rotation:y", HYMN_TIME * 1.4, HYMN_TIME)
	tween.parallel().tween_property(look, "albedo_color:a", 0.0, 0.8).set_delay(HYMN_TIME - 0.8)
	tween.tween_callback(ring.queue_free)


## Um tiro para o alto e seis levas de flechas sobre a área.
func arrow_rain(skill: Dictionary) -> void:
	var player := _combat.player
	var target := _ground_aim()
	_combat.busy_left = 0.5
	player.play_action("Pistol_Shoot", 0.5, 0.6, _yaw_to(target))
	Sfx.play("swing", player, -7.0)
	var tone: Color = _combat.effect_color()
	SkillFx.flash(player, player.global_position + Vector3.UP * 1.9, tone, 1.6, "estrela", 0.25)
	SkillFx.burst(player, player.global_position + Vector3.UP * 1.8, "leaf", tone, 8, 1.8, Vector3.UP, 18.0)
	if _combat.has_unique("rain_follow"):
		_patient_rain(target, skill, tone)
		return
	Vfx.telegraph(player, target, RAIN_RADIUS, RAIN_TIME + 0.4).set_instance_shader_parameter("ring_color", Color(tone, 0.55))
	for wave in RAIN_WAVES:
		_combat.after(0.4 + wave * RAIN_TIME / RAIN_WAVES, _arrow_wave.bind(target, skill, skill["power_ratio"] / RAIN_WAVES, false))
	if skill["has_milestone"]:
		_combat.after(0.5 + RAIN_TIME, _arrow_wave.bind(target, skill, skill["power_ratio"] * RAIN_LAST_POWER, true))


## Botas do Céu Paciente: antes de cada leva, a chuva anda na direção do inimigo mais próximo dela.
func _patient_rain(target: Vector3, skill: Dictionary, tone: Color) -> void:
	var waves := RAIN_WAVES + FOLLOW_WAVES
	var every := RAIN_TIME / RAIN_WAVES
	var ring := Vfx.telegraph(_combat.player, target, RAIN_RADIUS, waves * every + 0.4)
	ring.set_instance_shader_parameter("ring_color", Color(tone, 0.55))
	# Em uma lista, para todas as levas lerem o mesmo lugar.
	var cloud: Array[Vector3] = [target]
	for wave in waves:
		_combat.after(0.4 + wave * every, func() -> void:
			var prey := _nearest_fresh(cloud[0], FOLLOW_REACH, [])
			if wave > 0 and prey != null:
				var way := (prey.global_position - cloud[0]) * Vector3(1, 0, 1)
				cloud[0] = _on_ground(cloud[0] + way.limit_length(FOLLOW_STEP))
				if is_instance_valid(ring):
					ring.create_tween().tween_property(ring, "global_position", cloud[0] + Vector3.UP * 0.05, every * 0.8)
			_arrow_wave(cloud[0], skill, skill["power_ratio"] / RAIN_WAVES, false))
	if skill["has_milestone"]:
		_combat.after(0.5 + waves * every, func() -> void: _arrow_wave(cloud[0], skill, skill["power_ratio"] * RAIN_LAST_POWER, true))


func _arrow_wave(target: Vector3, skill: Dictionary, power: float, golden: bool) -> void:
	const FALL := 0.16
	var player := _combat.player
	var tone: Color = SkillFx.PALETTE["gold"][0] if golden else _combat.effect_color()
	for i in 9 if golden else 7 if skill["rank"] >= 3 else 5:
		var offset := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * RAIN_RADIUS * 0.92
		var foot := _on_ground(target + Vector3(offset.x, 0.0, offset.y))
		var arrow := MeshInstance3D.new()
		arrow.mesh = PlayerBolt._get_arrow()
		arrow.material_override = MeshKit.matte(SkillFx.PALETTE["gold"][1] if golden else Color("#d9c39a"))
		arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		player.get_parent().add_child(arrow)
		var lean := Vector3(randf_range(-0.8, 0.8), 7.5, randf_range(-0.8, 0.8))
		arrow.look_at_from_position(foot + lean, foot, Vector3.RIGHT)
		arrow.scale = Vector3.ONE * 1.5
		FxRibbon.follow(arrow, tone, 0.16, 0.14, FALL + 0.05)
		var tween := arrow.create_tween()
		tween.tween_property(arrow, "global_position", foot + lean.normalized() * 0.5, FALL)
		tween.tween_interval(0.7)
		tween.tween_property(arrow, "scale", Vector3.ONE * 0.05, 0.25)
		tween.tween_callback(arrow.queue_free)
	_combat.after(FALL, func() -> void:
		SkillFx.burst(player, target + Vector3.UP * 0.15, "leaf", tone, 8, 1.0, Vector3.UP, 60.0, RAIN_RADIUS * 0.6)
		SkillFx.dust_ring(player, target, RAIN_RADIUS * 0.5, 8)
		Sfx.play("hit", player, -12.0, 0.3)
		if golden:
			SkillFx.flash(player, target + Vector3.UP * 0.5, tone, 3.2)
			Vfx.shockwave(player, target, RAIN_RADIUS, Color(tone, 0.55), 0.35, _combat.edge_color())
		_combat.break_props_at(target, RAIN_RADIUS)
		var targets := _combat.monsters_within(target, RAIN_RADIUS)
		_combat.strike(targets, power)
		if golden:
			for monster in targets:
				monster.stun(1.0))


# --- Artífice Rúnico -------------------------------------------------------------------------


## Corte rápido seguido de um disparo que atravessa os inimigos.
func mid_range(skill: Dictionary) -> void:
	var player := _combat.player
	_combat.busy_left = 0.55
	var yaw := _combat.aim_yaw(10.0, PlayerCombat.RANGED_HALF_ANGLE)
	player.play_action("Sword_Attack", 0.55, 0.6, yaw)
	Sfx.play("swing", player, -8.0)
	_combat.after(0.18, func() -> void:
		Vfx.slash(player, player.global_position + Vector3.UP * 1.05, yaw, 2.7, 2.6, _combat.effect_color(), 0.3, _combat.edge_color())
		_clock_marks(yaw)
		_muzzle(yaw, _combat.effect_color())
		if skill["rank"] >= 3:
			SkillFx.burst(player, _barrel(yaw), "spark", SkillFx.PALETTE["rune"][1], 10, 1.1, Vector3(-sin(yaw), 0.15, -cos(yaw)), 28.0)
		Sfx.play("impact", player, -9.0, 0.2)
		var near := _combat.monsters_within(player.global_position, 2.7).filter(func(monster: Monster) -> bool:
			var way := monster.global_position - player.global_position
			return absf(angle_difference(yaw, atan2(-way.x, -way.z))) < PlayerCombat.ATTACK_HALF_ANGLE)
		_combat.strike(near, skill["power_ratio"] * 0.5)
		var shot := PlayerBolt.launch(_combat, yaw, "rune", _combat.effect_color(), skill["power_ratio"] * 0.65)
		shot.pierces = true
		if _combat.has_unique("split_shot"):
			shot.splits = SPLIT_POWER)
	if skill["has_milestone"]:
		_combat.after(0.36, func() -> void:
			_muzzle(yaw, SkillFx.PALETTE["fire"][0])
			PlayerBolt.launch(_combat, yaw, "rune", SkillFx.PALETTE["fire"][0], skill["power_ratio"] * 0.3).pierces = true)


func _barrel(yaw: float) -> Vector3:
	return _combat.player.global_position + Vector3(-sin(yaw), 0, -cos(yaw)) * 1.0 + Vector3.UP * PlayerBolt.HEIGHT


## Clarão do cano e a nuvem de vapor que sobra.
func _muzzle(yaw: float, color: Color) -> void:
	var player := _combat.player
	SkillFx.flash(player, _barrel(yaw), color, 1.7, "clarao", 0.12)
	SkillFx.light(player, _barrel(yaw), color, 1.6, 0.18, 5.0)
	SkillFx.burst(player, _barrel(yaw), "steam", Color(0.85, 0.88, 0.92, 0.4), 6, 0.9, Vector3(-sin(yaw), 0.5, -cos(yaw)), 35.0)


## Doze traços de relógio no plano do corte, que se abrem e somem.
func _clock_marks(yaw: float) -> void:
	if _ticks == null:
		var tool := MeshKit.begin()
		for i in 12:
			var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0)
			var side := way.cross(Vector3.UP) * (0.045 if i % 3 == 0 else 0.024)
			var inner := 0.7 if i % 3 == 0 else 0.82
			MeshKit.quad(tool, way * inner - side, way * inner + side, way + side, way - side)
		MeshKit.quad(tool, Vector3(-0.03, 0, 0), Vector3(0.03, 0, 0), Vector3(0.012, 0, -0.62), Vector3(-0.012, 0, -0.62))
		_ticks = tool.commit()
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.albedo_color = Color(_combat.effect_color(), 0.9)
	var clock := MeshInstance3D.new()
	clock.mesh = _ticks
	clock.material_override = look
	clock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_combat.player.get_parent().add_child(clock)
	clock.global_position = _combat.player.global_position + Vector3.UP * 1.08
	clock.rotation.y = yaw + 1.2
	clock.scale = Vector3.ONE * 1.3
	var tween := clock.create_tween().set_parallel()
	tween.tween_property(clock, "scale", Vector3.ONE * 2.3, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(clock, "rotation:y", yaw - 1.2, 0.28)
	tween.tween_property(look, "albedo_color:a", 0.0, 0.25).set_delay(0.18)
	tween.chain().tween_callback(clock.queue_free)


func summon(skill: Dictionary) -> void:
	var player := _combat.player
	_combat.busy_left = 0.4
	var yaw := _combat.aim_yaw(PlayerCombat.AUTO_RANGE, 0.0) if GraphicsQuality.options["auto_aim"] else player.model.rotation.y
	player.play_action("Interact", 0.4, 0.5, yaw)
	var spot := _on_ground(player.global_position + Vector3.FORWARD.rotated(Vector3.UP, yaw) * 1.3)
	if not player.get_parent().call("has_floor", Vector2(spot.x, spot.z)):
		spot = player.global_position
	var spots: Array[Vector3] = [spot]
	var power: float = skill["power_ratio"] * 0.55
	if _combat.has_unique("twin_turrets"):
		power *= TWIN_POWER
		spots.clear()
		for side: float in [-1.0, 1.0]:
			var twin := _on_ground(player.global_position + Vector3.FORWARD.rotated(Vector3.UP, yaw + side * 0.75) * 1.7)
			spots.append(twin if player.get_parent().call("has_floor", Vector2(twin.x, twin.z)) else spot + Vector3(side * 0.5, 0, 0))
	SteamTurret.clear(_combat)
	for at in spots:
		SteamTurret.place(_combat, at, _combat.turret_time(), power).explodes = skill["has_milestone"]
		if skill["rank"] >= 3:
			SkillFx.mark(player, at, "rune", 1.7, _combat.effect_color(), 2.4, 0.2)


## Avança rente ao chão e deixa descargas pelo caminho.
func aoe_dash(skill: Dictionary) -> void:
	const TIME := 0.32
	var player := _combat.player
	var from := player.global_position
	var way := (_combat.aim_point() - from) * Vector3(1, 0, 1)
	if way.length() < 0.5:
		way = -player.model.global_basis.z
	way = way.normalized() * ARC_DISTANCE
	_combat.busy_left = TIME + 0.12
	player.leap(way, TIME, 0.25, &"Sword_Attack")
	player.protect(TIME)
	Sfx.play("dash", player, -4.0)
	var struck: Array[Monster] = []
	var tone: Color = SkillFx.PALETTE["gold"][0] if skill["has_milestone"] else _combat.effect_color()
	# Em lista porque o raio pode sumir antes da última descarga, e o Godot reclama de quem captura um nó que já se foi.
	var bolt: Array = [SkillFx.lightning(player, from + Vector3.UP * 0.9, from + Vector3.UP * 0.9, tone, TIME + 0.28, 0.22)]
	FxRibbon.follow(_combat.weapon_tip(), tone, 0.3, 0.3, TIME + 0.05)
	var rewound: Array[Node] = []
	for i in 5:
		_combat.after(TIME * (i + 0.5) / 5.0, func() -> void:
			var here := player.global_position
			if is_instance_valid(bolt[0]):
				bolt[0].to = here + Vector3.UP * 0.9
			SkillFx.burst(player, here + Vector3.UP * 0.5, "spark", tone.lerp(Color.WHITE, 0.4), 7, 0.9, Vector3.UP, 100.0)
			if i % 2 == 0:
				SkillFx.mark(player, here, "burn", ARC_WIDTH * 0.75, tone, 1.5, 0.05)
			# A partir do nível 3, faíscas compridas saltam para os lados.
			if skill["rank"] >= 3 and i % 2 == 1:
				var side := way.cross(Vector3.UP).normalized() * (1.6 if i == 1 else -1.6)
				SkillFx.lightning(player, here + Vector3.UP * 0.8, here + side + Vector3.UP * 0.1, tone, 0.2, 0.1)
			if i == 4:
				SkillFx.flash(player, here + Vector3.UP * 0.9, tone, 3.0 if skill["has_milestone"] else 1.8, "raio", 0.25)
				SkillFx.light(player, here, tone, 2.2, 0.3)
				SkillFx.flip(player, here, "ring_spark", tone, 4.6, true, 1.3)
			_combat.break_props_at(here, ARC_WIDTH)
			if _combat.has_unique("arc_rewind"):
				for turret: SteamTurret in player.get_tree().get_nodes_in_group("player_turrets"):
					if not turret in rewound and _combat.flat_distance(here, turret.global_position) < REWIND_REACH:
						rewound.append(turret)
						turret.rewind(REWIND_TIME)
			var fresh := _combat.monsters_within(here, ARC_WIDTH).filter(func(monster: Monster) -> bool: return not monster in struck)
			struck.append_array(fresh)
			_combat.strike(fresh, skill["power_ratio"])
			if skill["has_milestone"]:
				for monster: Monster in fresh:
					monster.stun(1.0))


## Bomba de latão que suga quem está perto e depois estoura.
func pressure_bomb(skill: Dictionary) -> void:
	var player := _combat.player
	var target := _ground_aim()
	_combat.busy_left = 0.45
	player.play_action("Interact", 0.45, 0.6, _yaw_to(target))
	Sfx.play("swing", player, -8.0)
	var bomb := _throw_bomb(player.global_position + Vector3.UP * 1.3, target, BOMB_FLIGHT, 1.0)
	var tone: Color = _combat.effect_color()
	Vfx.telegraph(player, target, BOMB_RADIUS, BOMB_FLIGHT + BOMB_FUSE).set_instance_shader_parameter("ring_color", Color(tone, 0.6))
	_combat.after(BOMB_FLIGHT, func() -> void:
		Sfx.play("anvil", player, -9.0, 0.2)
		SkillFx.flip(player, target, "vortex", Color(tone, 0.26), BOMB_PULL * 1.8, true)
		SkillFx.burst(player, target + Vector3.UP * 0.4, "steam", Color(0.88, 0.9, 0.94, 0.4), 8, 1.0)
		for monster in _combat.monsters_within(target, BOMB_PULL):
			var way := (monster.global_position - target) * Vector3(1, 0, 1)
			FxRibbon.between(player, monster.global_position + Vector3.UP * 0.7, target + Vector3.UP * 0.4, tone, 0.24, 0.3)
			if way.length() > 1.2:
				monster.pull_to(target + way.normalized() * (monster.body_radius + 0.6), 0.28))
	_combat.after(BOMB_FLIGHT + BOMB_FUSE, func() -> void:
		if is_instance_valid(bomb):
			bomb.queue_free()
		_blow_up(target, BOMB_RADIUS, skill["power_ratio"], 1.0)
		if _combat.has_unique("bomb_bounce"):
			_bounce_bomb(target, skill)
		if not skill["has_milestone"]:
			return
		for i in 4:
			var landing := _on_ground(target + Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + 0.5) / 4.0) * 2.6)
			var small := _throw_bomb(target + Vector3.UP * 0.5, landing, 0.35, 0.5)
			_combat.after(0.5, func() -> void:
				if is_instance_valid(small):
					small.queue_free()
				_blow_up(landing, 2.0, skill["power_ratio"] * BOMB_CLUSTER_POWER, 0.5)))


## Caldeira Inquieta: a bomba quica até outro inimigo, de preferência um que o primeiro estouro não pegou.
func _bounce_bomb(from: Vector3, skill: Dictionary) -> void:
	var prey := _nearest_fresh(from, BOUNCE_REACH, _combat.monsters_within(from, BOMB_RADIUS))
	if prey == null:
		prey = _nearest_fresh(from, BOUNCE_REACH, [])
	if prey == null:
		return
	var landing := _on_ground(prey.global_position)
	var bomb := _throw_bomb(from + Vector3.UP * 0.5, landing, BOMB_FLIGHT, 0.85)
	Vfx.telegraph(_combat.player, landing, BOMB_RADIUS, BOMB_FLIGHT + 0.1).set_instance_shader_parameter("ring_color", Color(_combat.effect_color(), 0.6))
	_combat.after(BOMB_FLIGHT + 0.05, func() -> void:
		if is_instance_valid(bomb):
			bomb.queue_free()
		_blow_up(landing, BOMB_RADIUS, skill["power_ratio"] * BOUNCE_POWER, 1.0))


func _throw_bomb(from: Vector3, to: Vector3, seconds: float, size: float) -> Node3D:
	if _bomb == null:
		var shell := MeshKit.begin()
		MeshKit.lathe(shell, [Vector2(0.0, -0.24), Vector2(0.15, -0.2), Vector2(0.24, -0.06), Vector2(0.24, 0.06), Vector2(0.15, 0.2), Vector2(0.07, 0.24), Vector2(0.07, 0.32), Vector2(0.0, 0.32)], 12, Color.WHITE)
		_bomb = shell.commit()
	var bomb := Node3D.new()
	_combat.player.get_parent().add_child(bomb)
	var body := MeshInstance3D.new()
	body.mesh = _bomb
	body.material_override = Steampunk.metal_material(Steampunk.COPPER)
	bomb.add_child(body)
	var gear := MeshInstance3D.new()
	gear.mesh = Steampunk.gear_mesh(0.3, 10, 0.07)
	gear.material_override = Steampunk.metal_material(Steampunk.BRASS)
	gear.rotation.x = PI / 2.0
	bomb.add_child(gear)
	Steampunk.add_halo(bomb, Vector3.ZERO, _combat.effect_color(), 1.5 * size)
	bomb.scale = Vector3.ONE * size
	FxRibbon.follow(bomb, _combat.effect_color(), 0.24 * size, 0.22, seconds)
	var move := func(part: float) -> void:
		bomb.global_position = from.lerp(to + Vector3.UP * 0.25 * size, part) + Vector3.UP * sin(part * PI) * 1.8 * size
		body.rotation = Vector3(part * 9.0, 0, part * 4.0)
	move.call(0.0)
	bomb.create_tween().tween_method(move, 0.0, 1.0, seconds)
	return bomb


func _blow_up(place: Vector3, radius: float, power: float, size: float) -> void:
	var player := _combat.player
	var fire: Array = SkillFx.PALETTE["fire"]
	SkillFx.flip(player, place + Vector3.UP * 1.1 * size, "explosion" if size >= 1.0 else "blast", Color.WHITE, 5.2 * size)
	SkillFx.flash(player, place + Vector3.UP * 0.5, fire[1], 3.0 * size)
	SkillFx.burst(player, place + Vector3.UP * 0.4, "gear", Steampunk.BRASS, 5 if size < 1.0 else 11, 1.1, Vector3.UP, 60.0)
	SkillFx.burst(player, place + Vector3.UP * 0.4, "spark", fire[1], 6 if size < 1.0 else 14, 1.1, Vector3.UP, 80.0)
	SkillFx.mark(player, place, "burn", radius * 0.75, fire[0], 2.2)
	if size >= 1.0:
		Vfx.shockwave(player, place, radius, Color(_combat.effect_color(), 0.6), 0.35, _combat.edge_color())
		SkillFx.light(player, place, fire[0])
		SkillFx.hold(player, 0.05)
		player.camera_rig.shake(0.28)
	Sfx.play("impact", player, -5.0 if size >= 1.0 else -10.0, 0.2)
	_combat.break_props_at(place, radius)
	_combat.strike(_combat.monsters_within(place, radius), power)


# --- Apoio -----------------------------------------------------------------------------------


func _ground_aim() -> Vector3:
	var from := _combat.player.global_position
	var way := (_combat.aim_point() - from) * Vector3(1, 0, 1)
	return _on_ground(from + way.limit_length(AIM_REACH))


func _on_ground(point: Vector3) -> Vector3:
	if Vfx.terrain != null:
		var height := Vfx.terrain.data.get_height(point)
		if not is_nan(height):
			return Vector3(point.x, height, point.z)
	return point


func _yaw_to(point: Vector3) -> float:
	var way := point - _combat.player.global_position
	return atan2(-way.x, -way.z)
