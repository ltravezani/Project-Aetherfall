class_name WeaponVisual
extends Node3D
## Arma na mão, com o brilho do refino: cada faixa de UpgradeSystem.get_visual_tier tem sua aura.

const MODEL := preload("res://assets/environment/props/sword_bronze.gltf")
const AURA_SCENE := preload("res://scenes/vfx/upgrade_aura.tscn")
const AURA_SHADER := preload("res://assets/shaders/upgrade_aura.gdshader")
const HALO_SHADER := preload("res://assets/shaders/upgrade_halo.gdshader")
## Distância da corda do arco em repouso até o punho.
const STRING_REST := 0.2

## Armas montadas por código: metal, madeira e cristal de cada uma. A Espada Larga usa o modelo pronto.
const PALETTES := {
	"wpn_crimson_fang": [Color("#c9363f"), Color("#3a2030"), Color("#ffb14a")],
	"wpn_sap_claymore": [Color("#8fb8a4"), Color("#4a5a34"), Color("#5affc0")],
	"wpn_blizzard_breaker": [Color("#6f87a8"), Color("#2e3a58"), Color("#8fe0ff")],
	"wpn_starlight_staff": [Color("#c98f3c"), Color("#6b4630"), Color("#ffe98a")],
	"wpn_steam_scepter": [Color("#b0592f"), Color("#3b3236"), Color("#ff9a4d")],
	"wpn_frost_nova_rod": [Color("#9db8d8"), Color("#3f5f8f"), Color("#8fe6ff")],
	"wpn_broken_sun_staff": [Color("#e8b73f"), Color("#4a2a2a"), Color("#ffd23f")],
	"wpn_windsong_bow": [Color("#c9b48a"), Color("#8a5a34"), Color("#a8ffd0")],
	"wpn_geared_bow": [Color("#c98f3c"), Color("#4b3b34"), Color("#ffc56b")],
	"wpn_sylvara_longbow": [Color("#d8c070"), Color("#2f8a58"), Color("#7dffb0")],
	"wpn_aurora_bow": [Color("#c4d4f0"), Color("#4a4a8f"), Color("#c79aff")],
	"wpn_chronos_gunblade": [Color("#b9c2cf"), Color("#5a3b28"), Color("#5fd8ff")],
	"wpn_lightning_rivet": [Color("#8fa6c4"), Color("#3b3b4a"), Color("#6fb4ff")],
	"wpn_copper_thunder": [Color("#c4703f"), Color("#3f2a24"), Color("#ffe07a")],
	"wpn_ember_railblade": [Color("#5a5f78"), Color("#2b2430"), Color("#ff8a2b")],
	"unq_lonely_comet": [Color("#7a4a34"), Color("#2c2238"), Color("#ff9a4a")],
	"unq_split_prism": [Color("#c98f3c"), Color("#2e2a44"), Color("#ff9ae0")],
}
## glow: luz do shader semi-anime. aura: camada de energia. sparks: partículas por segundo de vida.
const TIERS := {
	"limpo_semi_anime": {"color": Color.WHITE, "glow": 0.0, "pulse": 0.0, "aura": 0.0, "flow": 0.0, "sparks": 0, "prismatic": 0.0, "first": 0},
	"brilho_metalico_suave": {"color": Color("#bcd8ff"), "glow": 0.42, "pulse": 0.15, "aura": 0.45, "flow": 0.5, "sparks": 0, "prismatic": 0.0, "first": 7},
	"aura_dourada_pulsante": {"color": Color("#ffbe3d"), "glow": 0.62, "pulse": 0.45, "aura": 0.7, "flow": 0.9, "sparks": 10, "prismatic": 0.0, "first": 9},
	"halo_e_trilha": {"color": Color("#45c8ff"), "glow": 0.75, "pulse": 0.3, "aura": 1.0, "flow": 1.4, "sparks": 18, "prismatic": 0.0, "first": 11},
	"prismatico_continuo": {"color": Color("#ffffff"), "glow": 0.7, "pulse": 0.2, "aura": 1.15, "flow": 1.8, "sparks": 34, "prismatic": 1.0, "first": 13},
}

var level := 0

## Camada por cima da arma sem aura: na mão do herói, o contorno que aparece atrás de obstáculos.
var plain_overlay: Material
var _item_id := ""
var _toons: Array[ShaderMaterial] = []
var _aura: ShaderMaterial
var _sparks: GPUParticles3D
## As duas metades da corda do arco e a flecha encaixada nela.
var _strings: Array[MeshInstance3D] = []
var _nocked: MeshInstance3D
var _string_end := Vector3.ZERO
var _tip: Marker3D


static func tier(for_level: int) -> Dictionary:
	return TIERS[UpgradeSystem.get_visual_tier(for_level)]


## Halo das costas; use update_halo quando o nível da arma mudar.
static func create_halo() -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.7
	var material := ShaderMaterial.new()
	material.shader = HALO_SHADER
	quad.material = material
	var halo := MeshInstance3D.new()
	halo.name = "Halo"
	halo.mesh = quad
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return halo


static func update_halo(halo: MeshInstance3D, for_level: int) -> void:
	var look := tier(for_level)
	halo.visible = for_level >= 11
	var material := halo.mesh.surface_get_material(0) as ShaderMaterial
	material.set_shader_parameter("halo_color", look["color"])
	material.set_shader_parameter("prismatic", look["prismatic"])
	material.set_shader_parameter("strength", _boost(for_level) * 0.8)


## Mostra o item, ou esconde a arma se ele estiver vazio. "preview_level" serve à prévia da forja.
func show_item(item: Dictionary, preview_level := -1) -> void:
	visible = not item.is_empty()
	level = 0
	if item.is_empty():
		return
	if _item_id != item["item_id"]:
		_item_id = item["item_id"]
		_build()
	_apply(int(item["level"]) if preview_level < 0 else preview_level)


## Cor do rastro do golpe. A partir de +11 ele toma a cor da aura.
func trail_color(original: Color) -> Color:
	if level < 11:
		return original
	if level >= 13:
		return Color(Color.from_hsv(fmod(Time.get_ticks_msec() * 0.0007, 1.0), 0.65, 1.0), original.a)
	return Color(tier(level)["color"], original.a)


## Marca na ponta da lâmina, do cajado ou do arco.
func tip() -> Marker3D:
	if not is_instance_valid(_tip):
		_tip = Marker3D.new()
		_tip.position.y = 0.95
		add_child(_tip)
	return _tip


func trail_time(original: float) -> float:
	return original * (1.5 if level >= 11 or HeroProgress.weapon_level() >= int(GameDatabase.progression["masteries"]["weapon"]["trail_level"]) else 1.0)


## Dentro da mesma faixa, cada nível brilha um pouco mais.
static func _boost(for_level: int) -> float:
	return 1.0 + (for_level - int(tier(for_level)["first"])) * 0.18


func _build() -> void:
	for old in get_children():
		old.free()
	_toons.clear()
	_strings.clear()
	_string_end = Vector3.ZERO
	_nocked = null
	_aura = ShaderMaterial.new()
	_aura.shader = AURA_SHADER
	if PALETTES.has(_item_id):
		_build_custom()
	else:
		var model := MODEL.instantiate()
		for body in model.find_children("*", "StaticBody3D", true, false):
			body.free()
		add_child(model)
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for surface in mesh.mesh.get_surface_count():
				var toon := _toon(Color.WHITE)
				toon.set_shader_parameter("albedo_texture", (mesh.mesh.surface_get_material(surface) as BaseMaterial3D).albedo_texture)
				mesh.set_surface_override_material(surface, toon)
			mesh.set_meta("aura", true)
	_sparks = AURA_SCENE.instantiate()
	add_child(_sparks)


func _apply(new_level: int) -> void:
	level = new_level
	var look := tier(level)
	var boost := _boost(level)
	for toon in _toons:
		toon.set_shader_parameter("upgrade_glow_color", look["color"])
		toon.set_shader_parameter("upgrade_glow_intensity", look["glow"] * boost)
		toon.set_shader_parameter("upgrade_pulse_amount", look["pulse"])
		toon.set_shader_parameter("upgrade_prismatic", look["prismatic"])
	_aura.set_shader_parameter("aura_color", look["color"])
	_aura.set_shader_parameter("strength", look["aura"] * boost)
	_aura.set_shader_parameter("flow_speed", look["flow"])
	_aura.set_shader_parameter("prismatic", look["prismatic"])
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if mesh.has_meta("aura"):
			mesh.material_overlay = _aura if look["aura"] > 0.0 else plain_overlay
	_sparks.emitting = look["sparks"] > 0
	if look["sparks"] > 0:
		_sparks.amount = roundi(look["sparks"] * boost)
		(_sparks.material_override as ShaderMaterial).set_shader_parameter("spark_color", look["color"])
		(_sparks.material_override as ShaderMaterial).set_shader_parameter("prismatic", look["prismatic"])


func _toon(color: Color) -> ShaderMaterial:
	var toon := ShaderMaterial.new()
	toon.shader = CharacterModel.TOON_SHADER
	toon.set_shader_parameter("albedo_color", color)
	_toons.append(toon)
	return toon


## Cajados, arcos e lâminas-pistola: punho na origem e ponta para +Y, como a espada.
func _build_custom() -> void:
	var metal := MeshKit.begin()
	var wood := MeshKit.begin()
	var gem := MeshKit.begin()
	match GameDatabase.get_item_by_id(_item_id)["class_id"]:
		"blade_vanguard":
			_shape_sword(metal, wood, gem)
		"aether_arcanist":
			_shape_staff(metal, wood, gem)
		"sylvan_ranger":
			_shape_bow(metal, wood, gem)
		_:
			_shape_gunblade(metal, wood, gem)
	var colors: Array = PALETTES[_item_id]
	for part: Array in [[metal, colors[0]], [wood, colors[1]]]:
		var mesh := MeshKit.instance(self, part[0], _toon(part[1]))
		mesh.set_meta("aura", true)
	MeshKit.instance(self, gem, MeshKit.matte(colors[2], 1.8))
	if _string_end != Vector3.ZERO:
		_add_string(MeshKit.matte(colors[2], 1.8))


func _add_string(material: Material) -> void:
	for i in 2:
		var half := MeshKit.begin()
		MeshKit.tube(half, [Vector3.ZERO, Vector3.UP], [0.007, 0.007], 4)
		_strings.append(MeshKit.instance(self, half, material))
	var arrow := MeshKit.begin()
	MeshKit.tube(arrow, [Vector3.ZERO, Vector3.FORWARD * 0.72], [0.009, 0.009], 5)
	MeshKit.crystal(arrow, Vector3.FORWARD * 0.7, Vector3.FORWARD, 0.14, 0.025, Color.WHITE)
	_nocked = MeshKit.instance(self, arrow, material)
	pull_string(0.0)


## Puxa a corda do arco "amount" metros para trás; com ela esticada, a flecha aparece.
func pull_string(amount: float) -> void:
	if _strings.is_empty():
		return
	var nock := Vector3(0.0, 0.0, STRING_REST + amount)
	for i in 2:
		var end := _string_end * Vector3(1.0, 1.0 if i == 0 else -1.0, 1.0)
		var way := end - nock
		_strings[i].transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())).scaled_local(Vector3(1.0, way.length(), 1.0)), nock)
	_nocked.visible = amount > 0.02
	_nocked.position = nock


func _shape_sword(metal: SurfaceTool, wood: SurfaceTool, gem: SurfaceTool) -> void:
	MeshKit.tube(wood, [Vector3(0, -0.24, 0), Vector3(0, -0.08, 0), Vector3(0, 0.08, 0)], [0.024, 0.029, 0.025], 8)
	MeshKit.lathe(metal, [Vector2(0.0, -0.32), Vector2(0.036, -0.28), Vector2(0.026, -0.23)], 8)
	match _item_id:
		"wpn_crimson_fang":
			# Lâmina curva de um gume só, com o dorso em dentes.
			var edge := PackedVector2Array([Vector2(-0.05, 0.1), Vector2(-0.1, 0.3), Vector2(-0.1, 0.55), Vector2(-0.04, 0.84), Vector2(0.14, 1.14),
					Vector2(0.1, 0.98), Vector2(0.15, 0.92), Vector2(0.075, 0.78), Vector2(0.115, 0.7), Vector2(0.05, 0.55), Vector2(0.09, 0.47), Vector2(0.04, 0.33), Vector2(0.05, 0.1)])
			MeshKit.plate(metal, edge, 0.032, 0.02)
			MeshKit.tube(gem, [Vector3(-0.03, 0.14, 0), Vector3(-0.055, 0.34, 0), Vector3(-0.045, 0.58, 0), Vector3(0.02, 0.84, 0)], [0.021, 0.02, 0.019, 0.003], 6)
			for side: float in [-1.0, 1.0]:
				MeshKit.tube(wood, [Vector3(0, 0.09, 0), Vector3(side * 0.1, 0.11, 0), Vector3(side * 0.16, 0.2 if side < 0.0 else 0.03, 0)], [0.03, 0.025, 0.002], 7)
		"wpn_sap_claymore":
			# Lâmina larga em forma de folha, com a seiva correndo no meio.
			MeshKit.plate(metal, PackedVector2Array([Vector2(-0.05, 0.12), Vector2(-0.075, 0.3), Vector2(-0.13, 0.62), Vector2(-0.1, 0.92), Vector2(0, 1.22),
					Vector2(0.1, 0.92), Vector2(0.13, 0.62), Vector2(0.075, 0.3), Vector2(0.05, 0.12)]), 0.034, 0.028)
			MeshKit.tube(gem, [Vector3(0, 0.14, 0), Vector3(0, 0.6, 0), Vector3(0, 1.06, 0)], [0.022, 0.022, 0.003], 6)
			for side: float in [-1.0, 1.0]:
				for i in 3:
					var root := Vector3(0, 0.38 + i * 0.2, 0)
					MeshKit.tube(gem, [root, root + Vector3(side * (0.075 - i * 0.008), 0.09, 0)], [0.018, 0.004], 5)
				MeshKit.tube(wood, [Vector3(0, 0.08, 0), Vector3(side * 0.1, 0.06, 0.01), Vector3(side * 0.19, 0.12, 0), Vector3(side * 0.17, 0.2, 0), Vector3(side * 0.13, 0.17, 0)], [0.034, 0.028, 0.021, 0.014, 0.005], 7)
				MeshKit.plate(gem, PackedVector2Array([Vector2(side * 0.18, 0.12), Vector2(side * 0.24, 0.15), Vector2(side * 0.3, 0.24), Vector2(side * 0.21, 0.21)]), 0.014, 0.006)
		"wpn_blizzard_breaker":
			# Cristal de gelo em lascas, preso por uma guarda de ferro.
			MeshKit.crystal(gem, Vector3(0, 0.12, 0), Vector3.UP, 1.12, 0.1, Color.WHITE)
			for shard: Array in [[-1.0, 0.2, 0.62, 0.32], [1.0, 0.3, 0.56, 0.26], [-1.0, 0.5, 0.4, 0.38], [1.0, 0.62, 0.32, 0.34]]:
				MeshKit.crystal(gem, Vector3(shard[0] * 0.045, shard[1], 0), Vector3(shard[0] * shard[3], 1, 0).normalized(), shard[2], 0.05, Color(0.86, 0.94, 1.0))
			MeshKit.plate(metal, PackedVector2Array([Vector2(-0.2, 0.16), Vector2(-0.24, 0.05), Vector2(-0.1, 0.06), Vector2(0, 0.02), Vector2(0.1, 0.06), Vector2(0.24, 0.05),
					Vector2(0.2, 0.16), Vector2(0.09, 0.14), Vector2(0.07, 0.28), Vector2(0, 0.2), Vector2(-0.07, 0.28), Vector2(-0.09, 0.14)]), 0.12, 0.016)


func _shape_staff(metal: SurfaceTool, wood: SurfaceTool, gem: SurfaceTool) -> void:
	MeshKit.tube(wood, [Vector3(0, -0.75, 0), Vector3(0.01, 0.0, 0), Vector3(-0.01, 0.8, 0)], [0.022, 0.03, 0.026], 8)
	MeshKit.lathe(metal, [Vector2(0.0, -0.84), Vector2(0.035, -0.76), Vector2(0.028, -0.68)], 8)
	MeshKit.lathe(metal, [Vector2(0.03, 0.72), Vector2(0.06, 0.78), Vector2(0.035, 0.86), Vector2(0.0, 0.88)], 10)
	match _item_id:
		"wpn_steam_scepter":
			# Caldeira com visor aceso, manômetro e dois canos de escape.
			MeshKit.lathe(metal, [Vector2(0.03, 0.84), Vector2(0.1, 0.92), Vector2(0.115, 1.06), Vector2(0.09, 1.18), Vector2(0.03, 1.24), Vector2(0.0, 1.25)], 14)
			for at: float in [0.95, 1.15]:
				MeshKit.hoop(wood, Vector3(0, at, 0), 0.112, 0.013, 0.0, TAU, Basis(Vector3.RIGHT, PI / 2.0))
			for side: float in [-1.0, 1.0]:
				MeshKit.lathe(gem, [Vector2(0.0, -0.05), Vector2(0.05, 0.0), Vector2(0.0, 0.05)], 10, Color.WHITE, Vector3(0, 1.05, side * 0.085))
				MeshKit.tube(metal, [Vector3(side * 0.08, 0.94, 0), Vector3(side * 0.17, 0.98, 0), Vector3(side * 0.17, 1.2, 0), Vector3(side * 0.19, 1.28, 0)], [0.022, 0.022, 0.022, 0.032], 8)
			metal.append_from(Steampunk.gear_mesh(0.1, 10, 0.03), 0, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, 1.25, 0)))
		"wpn_frost_nova_rod":
			# Floco de neve de seis braços.
			for i in 6:
				var way := Vector3(sin(TAU * i / 6.0), cos(TAU * i / 6.0), 0)
				var side := Vector3(way.y, -way.x, 0)
				MeshKit.crystal(gem, Vector3(0, 1.08, 0), way, 0.27, 0.026, Color.WHITE)
				for turn: float in [-1.0, 1.0]:
					MeshKit.crystal(gem, Vector3(0, 1.08, 0) + way * 0.13, (way + side * turn).normalized(), 0.1, 0.015, Color(0.85, 0.95, 1.0))
			MeshKit.hoop(metal, Vector3(0, 1.08, 0), 0.105, 0.012)
			MeshKit.crystal(gem, Vector3(0, 0.98, 0), Vector3.UP, 0.2, 0.05, Color.WHITE)
		"unq_lonely_comet":
			# Cometa preso na ponta, com a cauda descendo em volta do cabo.
			var heart := Vector3(0.02, 1.1, 0)
			MeshKit.lathe(metal, [Vector2(0.0, -0.17), Vector2(0.12, -0.13), Vector2(0.18, -0.01), Vector2(0.13, 0.12), Vector2(0.0, 0.17)], 7, Color.WHITE, heart)
			for i in 7:
				var way := Vector3(cos(i * 2.4), sin(i * 1.7) * 0.8, sin(i * 2.4)).normalized()
				MeshKit.crystal(gem, heart + way * 0.09, way, 0.15, 0.05, Color.WHITE)
			for i in 5:
				var turn := TAU * i / 5.0
				var points := PackedVector3Array()
				var radii := PackedFloat32Array()
				for k in 9:
					var part := k / 8.0
					var angle := turn + part * 3.4
					points.append(Vector3(cos(angle), 0, sin(angle)) * lerpf(0.19, 0.035, part) + Vector3(0.02 * (1.0 - part), 1.13 - part * 0.66, 0))
					radii.append(lerpf(0.034, 0.003, part))
				MeshKit.tube(gem if i % 2 == 0 else metal, points, radii, 6)
			MeshKit.hoop(metal, heart, 0.27, 0.014, 0.0, TAU, Basis(Vector3.RIGHT, 1.1) * Basis(Vector3.UP, 0.4))
			MeshKit.lathe(gem, [Vector2(0.0, -0.03), Vector2(0.03, 0.0), Vector2(0.0, 0.03)], 8, Color.WHITE, heart + Basis(Vector3.RIGHT, 1.1) * Basis(Vector3.UP, 0.4) * Vector3(0.27, 0, 0))
		"wpn_broken_sun_staff":
			# Sol partido: meio disco inteiro e a outra metade em cacos.
			MeshKit.lathe(gem, [Vector2(0.0, -0.075), Vector2(0.075, 0.0), Vector2(0.0, 0.075)], 12, Color.WHITE, Vector3(0, 1.08, 0))
			MeshKit.hoop(metal, Vector3(0, 1.08, 0), 0.14, 0.02, PI * 0.42, PI * 1.62)
			for i in 9:
				var angle := PI * 0.45 + i * PI * 1.14 / 6.0
				var way := Vector2(cos(angle), sin(angle))
				var side := way.orthogonal()
				var lost := i >= 7
				var foot := Vector2(0.02 if lost else 0.0, 1.08) + way * (0.2 if lost else 0.15)
				var length := 0.09 if lost else 0.17 if i % 2 == 0 else 0.11
				MeshKit.plate(gem if lost else metal, PackedVector2Array([foot - side * 0.03, foot + side * 0.03, foot + way * length]), 0.026, 0.006)
		_:
			# Garras em volta do cristal, com uma estrela de latão.
			for i in 4:
				var out := Vector3(cos(TAU * i / 4.0), 0, sin(TAU * i / 4.0))
				MeshKit.tube(metal, [Vector3(0, 0.82, 0), out * 0.15 + Vector3.UP * 0.95, out * 0.17 + Vector3.UP * 1.1, out * 0.07 + Vector3.UP * 1.27], [0.025, 0.022, 0.018, 0.005], 6)
			MeshKit.crystal(gem, Vector3(0, 0.92, 0), Vector3.UP, 0.32, 0.075, Color.WHITE)


func _shape_bow(metal: SurfaceTool, wood: SurfaceTool, gem: SurfaceTool) -> void:
	var size := 1.0 if _item_id in ["wpn_windsong_bow", "wpn_geared_bow"] else 1.2
	_string_end = Vector3(0.0, 0.72, 0.2) * size
	MeshKit.lathe(gem, [Vector2(0.0, -0.05), Vector2(0.05, 0.0), Vector2(0.0, 0.05)], 8, Color.WHITE, Vector3(0, 0.0, -0.05))
	for side: float in [-1.0, 1.0]:
		MeshKit.tube(metal, [Vector3(0, side * 0.1, -0.02) * size, Vector3(0, side * 0.17, -0.035) * size], [0.045, 0.045], 8)
		match _item_id:
			"wpn_geared_bow":
				# Braços de aço com roldanas dentadas nas pontas.
				MeshKit.tube(wood, [Vector3.ZERO, Vector3(0, side * 0.22, -0.05), Vector3(0, side * 0.36, -0.08)], [0.035, 0.036, 0.03], 7)
				MeshKit.tube(metal, [Vector3(0, side * 0.32, -0.085), Vector3(0, side * 0.55, -0.01), Vector3(0, side * 0.7, 0.14)], [0.022, 0.02, 0.018], 7)
				metal.append_from(Steampunk.gear_mesh(0.1, 9, 0.035), 0, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, side * 0.72, 0.17)))
				metal.append_from(Steampunk.gear_mesh(0.07, 8, 0.05), 0, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, side * 0.34, -0.08)))
			"wpn_sylvara_longbow":
				# Galho vivo, com folhas ao longo do braço.
				MeshKit.tube(wood, [Vector3.ZERO, Vector3(0.01, side * 0.25, -0.07) * size, Vector3(-0.01, side * 0.5, 0.0) * size, Vector3(0, side * 0.7, 0.18) * size, Vector3(0, side * 0.84, 0.13) * size, Vector3(0, side * 0.86, 0.05) * size], [0.036, 0.038, 0.029, 0.018, 0.011, 0.003], 7)
				for i in 4:
					var root := Vector2(0.06 - i * 0.045, side * (0.24 + i * 0.16)) * size
					var place := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, root.y, -root.x))
					MeshKit.plate(gem if i % 2 == 0 else metal, PackedVector2Array([Vector2(0, 0), Vector2(0.07, side * 0.02), Vector2(0.16, side * 0.1), Vector2(0.05, side * 0.09)]), 0.014, 0.006, place)
			"wpn_aurora_bow":
				# Lascas de cristal que se afastam do punho.
				for i in 4:
					var foot := Vector3(0, side * (0.1 + i * 0.17), -0.05 + i * i * 0.022) * size
					MeshKit.crystal(gem if i % 2 == 1 else metal, foot, Vector3(0, side, -0.25 + i * 0.35).normalized(), 0.27 * size, 0.042 - i * 0.006, Color.WHITE)
					MeshKit.crystal(gem, foot + Vector3(0, side * 0.05, -0.02), Vector3(0, side * 0.6, -0.8).normalized(), 0.17 - i * 0.025, 0.018, Color(0.9, 0.85, 1.0))
				MeshKit.tube(wood, [Vector3.ZERO, Vector3(0, side * 0.45, -0.03) * size, Vector3(0, side * 0.72, 0.2) * size], [0.034, 0.02, 0.008], 6)
			_:
				MeshKit.tube(wood, [Vector3.ZERO, Vector3(0, side * 0.25, -0.05), Vector3(0, side * 0.52, 0.03), Vector3(0, side * 0.7, 0.2), Vector3(0, side * 0.78, 0.17)], [0.035, 0.035, 0.026, 0.016, 0.006], 7)
				MeshKit.tube(metal, [Vector3(0, side * 0.44, -0.004), Vector3(0, side * 0.5, 0.02)], [0.036, 0.034], 8)


func _shape_gunblade(metal: SurfaceTool, wood: SurfaceTool, gem: SurfaceTool) -> void:
	MeshKit.tube(wood, [Vector3(0, 0.08, 0), Vector3(0.0, -0.06, 0), Vector3(0.03, -0.2, 0)], [0.028, 0.03, 0.034], 8)
	MeshKit.box(metal, Transform3D(Basis(), Vector3(0.0, 0.12, 0)), Vector3(0.2, 0.1, 0.07))
	MeshKit.hoop(metal, Vector3(0.05, 0.03, 0), 0.05, 0.008, -PI * 0.9, PI * 0.2)
	match _item_id:
		"wpn_lightning_rivet":
			# Dois trilhos com bobinas e um raio preso entre eles.
			for side: float in [-1.0, 1.0]:
				MeshKit.plate(metal, PackedVector2Array([Vector2(side * 0.03, 0.16), Vector2(side * 0.1, 0.18), Vector2(side * 0.1, 0.8), Vector2(side * 0.035, 1.02), Vector2(side * 0.04, 0.7)]), 0.045, 0.012)
				for i in 4:
					MeshKit.hoop(wood, Vector3(side * 0.07, 0.3 + i * 0.12, 0), 0.043, 0.012, 0.0, TAU, Basis(Vector3.RIGHT, PI / 2.0))
			MeshKit.tube(gem, [Vector3(0, 0.16, 0), Vector3(0.02, 0.34, 0), Vector3(-0.022, 0.42, 0), Vector3(0.02, 0.6, 0), Vector3(-0.02, 0.68, 0), Vector3(0.0, 0.94, 0)], [0.014, 0.014, 0.014, 0.014, 0.012, 0.003], 5)
		"wpn_copper_thunder":
			# Bacamarte de boca larga com uma baioneta embaixo.
			MeshKit.lathe(metal, [Vector2(0.05, 0.14), Vector2(0.056, 0.3), Vector2(0.046, 0.72), Vector2(0.06, 0.86), Vector2(0.105, 1.0), Vector2(0.112, 1.03), Vector2(0.09, 1.02), Vector2(0.04, 0.9), Vector2(0.0, 0.88)], 14, Color.WHITE, Vector3(-0.04, 0, 0))
			for at: float in [0.32, 0.6, 0.78]:
				MeshKit.hoop(wood, Vector3(-0.04, at, 0), 0.056, 0.013, 0.0, TAU, Basis(Vector3.RIGHT, PI / 2.0))
			MeshKit.plate(metal, PackedVector2Array([Vector2(0.02, 0.17), Vector2(0.13, 0.2), Vector2(0.15, 0.62), Vector2(0.06, 1.0), Vector2(0.03, 0.7)]), 0.026, 0.016)
			MeshKit.lathe(gem, [Vector2(0.0, -0.045), Vector2(0.045, 0.0), Vector2(0.0, 0.045)], 10, Color.WHITE, Vector3(-0.04, 0.22, 0.045))
			MeshKit.lathe(gem, [Vector2(0.0, 0.89), Vector2(0.05, 0.93), Vector2(0.0, 0.95)], 10, Color.WHITE, Vector3(-0.04, 0, 0))
		"unq_split_prism":
			# Prisma rachado ao meio: a lâmina se abre em duas pontas que não se tocam.
			for side: float in [-1.0, 1.0]:
				MeshKit.crystal(gem, Vector3(side * 0.035, 0.18, 0), Vector3(side * 0.13, 1, 0).normalized(), 0.95 if side > 0.0 else 0.8, 0.062, Color.WHITE)
				MeshKit.plate(metal, PackedVector2Array([Vector2(side * 0.03, 0.16), Vector2(side * 0.13, 0.2), Vector2(side * 0.19, 0.52), Vector2(side * 0.13, 0.42), Vector2(side * 0.09, 0.28)]), 0.05, 0.012)
				MeshKit.crystal(gem, Vector3(side * 0.16, 0.6, 0), Vector3(side * 0.5, 1, 0).normalized(), 0.2, 0.026, Color(1.0, 0.86, 0.96))
			MeshKit.crystal(gem, Vector3(0, 0.34, 0), Vector3.UP, 0.22, 0.02, Color(0.8, 0.95, 1.0))
			for at: float in [0.24, 0.36]:
				MeshKit.hoop(metal, Vector3(0, at, 0), 0.105, 0.014, 0.0, TAU, Basis(Vector3.RIGHT, PI / 2.0))
		"wpn_ember_railblade":
			# Lâmina larga partida ao meio por um trilho em brasa.
			MeshKit.plate(metal, PackedVector2Array([Vector2(-0.12, 0.17), Vector2(-0.02, 0.17), Vector2(-0.02, 1.02), Vector2(-0.12, 0.84)]), 0.05, 0.014)
			MeshKit.plate(metal, PackedVector2Array([Vector2(0.02, 0.17), Vector2(0.1, 0.17), Vector2(0.16, 0.3), Vector2(0.13, 0.5), Vector2(0.17, 0.62), Vector2(0.11, 0.98), Vector2(0.02, 1.2)]), 0.05, 0.018)
			MeshKit.box(gem, Transform3D(Basis(), Vector3(0, 0.58, 0)), Vector3(0.045, 0.82, 0.024))
			for i in 4:
				MeshKit.box(wood, Transform3D(Basis(), Vector3(0, 0.28 + i * 0.2, 0)), Vector3(0.085, 0.035, 0.06))
		_:
			# Lâmina de um gume só, com o cano nas costas e o relógio na guarda.
			MeshKit.plate(metal, PackedVector2Array([Vector2(-0.02, 0.16), Vector2(0.1, 0.2), Vector2(0.09, 0.78), Vector2(-0.02, 1.02)]), 0.03, 0.016)
			MeshKit.tube(metal, [Vector3(-0.045, 0.1, 0), Vector3(-0.045, 0.84, 0)], [0.03, 0.026], 8)
			MeshKit.tube(gem, [Vector3(-0.045, 0.83, 0), Vector3(-0.045, 0.87, 0)], [0.022, 0.018], 8)
			MeshKit.box(gem, Transform3D(Basis(), Vector3(0.03, 0.42, 0)), Vector3(0.022, 0.3, 0.036))
			for side: float in [-1.0, 1.0]:
				MeshKit.lathe(gem, [Vector2(0.0, -0.034), Vector2(0.034, 0.0), Vector2(0.0, 0.034)], 10, Color.WHITE, Vector3(0.01, 0.15, side * 0.045))
	if _item_id != "wpn_ember_railblade":
		metal.append_from(Steampunk.gear_mesh(0.1, 9, 0.09), 0, Transform3D(Basis(), Vector3(0.01, 0.15, 0)))
