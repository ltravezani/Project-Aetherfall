class_name NpcLooks
extends RefCounted
## Aparência de cada NPC: traje, cabeça, cabelo, cores e animação de repouso.

const DIR := "res://assets/characters/quaternius/"

const LOOKS := {
	"npc_blacksmith_garin": {
		"outfit": "male_peasant", "parts": ["male_head", "hair_buzzed", "hair_beard"],
		"tint": Color("#d8a48c"), "hair": Color("#6b2f1a"),
	},
	"npc_merchant_lyra": {
		"outfit": "female_peasant", "parts": ["female_head", "hair_buns"],
		"tint": Color("#ffd9a0"), "hair": Color("#c98a3c"), "idle": "Idle_Talking",
	},
	"npc_guild_captain_kael": {
		"outfit": "male_ranger", "parts": ["male_head_hood", "hair_beard"],
		"tint": Color("#ffb0a0"), "hair": Color("#4a4a52"),
	},
	"npc_alchemist_mirelle": {
		"outfit": "female_ranger", "parts": ["female_head_hood"],
		"tint": Color("#c6a8ff"), "hair": Color("#5b3a78"),
	},
	"npc_stable_toren": {
		"outfit": "male_peasant", "parts": ["male_head", "hair_simpleparted"],
		"tint": Color("#bfe0a0"), "hair": Color("#7a5230"),
	},
	"npc_archivist_elena": {
		"outfit": "female_peasant", "parts": ["female_head", "hair_long"],
		"tint": Color("#a8c4ff"), "hair": Color("#d8d3cc"),
	},
	"npc_warehouse_bram": {
		"outfit": "male_peasant", "parts": ["male_head", "hair_simpleparted", "hair_beard"],
		"tint": Color("#c8c0d8"), "hair": Color("#2a2320"),
	},
	"npc_sentinel_rui": {
		"outfit": "male_ranger", "parts": ["male_head_hood"],
		"tint": Color("#9fc0ff"), "hair": Color("#2a2320"),
	},
	"npc_lost_scholar_vey": {
		"outfit": "male_peasant", "parts": ["male_head", "hair_simpleparted", "hair_beard"],
		"tint": Color("#d9b8ff"), "hair": Color("#b9b2a8"), "idle": "Idle_Talking",
	},
	"npc_ghost_peddler_ren": {
		"outfit": "male_ranger", "parts": ["male_head_hood"],
		"tint": Color("#a8f0ff"), "hair": Color("#d8f6ff"), "glow": Color("#4fd8ff"),
	},
	"npc_ranger_sylph": {
		"outfit": "female_ranger", "parts": ["female_head_hood"],
		"tint": Color("#7fe0b4"), "hair": Color("#d9e8d0"),
	},
	"npc_botanist_finn": {
		"outfit": "male_peasant", "parts": ["male_head", "hair_simpleparted"],
		"tint": Color("#a4d47c"), "hair": Color("#b5562a"), "idle": "Idle_Talking",
	},
	"npc_smith_lirael": {
		"outfit": "female_peasant", "parts": ["female_head", "hair_buns"],
		"tint": Color("#e0a878"), "hair": Color("#e8e2d4"),
	},
	"npc_spirit_ora": {
		"outfit": "female_peasant", "parts": ["female_head", "hair_long"],
		"tint": Color("#9af0ee"), "hair": Color("#dffcff"), "glow": Color("#49e0d8"),
	},
	"npc_scout_dario": {
		"outfit": "male_ranger", "parts": ["male_head_hood", "hair_beard"],
		"tint": Color("#c79a7a"), "hair": Color("#33241c"),
	},
	"npc_commander_valerie": {
		"outfit": "female_ranger", "parts": ["female_head", "hair_buns"],
		"tint": Color("#8aa6e0"), "hair": Color("#d8c08a"),
	},
	"npc_jeweler_sora": {
		"outfit": "female_peasant", "parts": ["female_head", "hair_long"],
		"tint": Color("#b8c8ff"), "hair": Color("#2c2c44"), "idle": "Idle_Talking",
	},
	"npc_smith_borin": {
		"outfit": "male_peasant", "parts": ["male_head", "hair_beard"],
		"tint": Color("#c98a5a"), "hair": Color("#a4471f"),
	},
	"npc_hermit_kuro": {
		"outfit": "male_ranger", "parts": ["male_head_hood", "hair_beard"],
		"tint": Color("#8c94a8"), "hair": Color("#e4e8f0"),
	},
	"npc_keeper_nea": {
		"outfit": "female_ranger", "parts": ["female_head_hood"],
		"tint": Color("#a0e4ff"), "hair": Color("#ffffff"), "glow": Color("#5fc8ff"),
	},
	"npc_clockmaker_isidro": {
		"outfit": "male_peasant", "parts": ["male_head", "hair_beard"],
		"tint": Color("#d8b070"), "hair": Color("#f0f0f4"), "idle": "Idle_Talking",
	},
	"npc_tower_peddler_quill": {
		"outfit": "male_ranger", "parts": ["male_head_hood"],
		"tint": Color("#e0a860"), "hair": Color("#c98a3c"), "glow": Color("#ffb45a"),
	},
	"npc_commander_vera": {
		"outfit": "female_ranger", "parts": ["female_head", "hair_buns"],
		"tint": Color("#dc6a5c"), "faded": 0.85, "hair": Color("#c9c4cc"), "gear": ["scarf", "plate"],
	},
	"npc_smith_brasa": {
		"outfit": "female_peasant", "parts": ["female_head", "hair_buns"],
		"tint": Color("#ec8a4c"), "faded": 0.85, "hair": Color("#d8552a"), "gear": ["goggles", "plate"],
	},
	"npc_quartermaster_otto": {
		"outfit": "male_peasant", "parts": ["male_head", "hair_beard"],
		"tint": Color("#6f86c0"), "faded": 0.85, "hair": Color("#8a8078"), "gear": ["goggles", "scarf"], "idle": "Idle_Talking",
	},
	"npc_healer_lumen": {
		"outfit": "female_peasant", "parts": ["female_head", "hair_long"],
		"tint": Color("#f0dcc0"), "hair": Color("#f2ead8"), "glow": Color("#ffcf8a"), "gear": ["scarf"],
	},
	"npc_scrapper_zeca": {
		"outfit": "male_ranger", "parts": ["male_head", "hair_simpleparted"],
		"tint": Color("#b8924e"), "faded": 0.85, "hair": Color("#5a3a22"), "gear": ["goggles"], "idle": "Idle_Talking",
	},
	"npc_vault_dona_cida": {
		"outfit": "female_peasant", "parts": ["female_head", "hair_buns"],
		"tint": Color("#a468b8"), "faded": 0.85, "hair": Color("#e8e4ea"),
	},
	"npc_child_nina": {
		"outfit": "female_peasant", "parts": ["female_head", "hair_simpleparted"],
		"tint": Color("#e0a04a"), "faded": 0.85, "hair": Color("#3a2620"), "gear": ["scarf"], "size": 0.68,
	},
	"npc_copyist_abilio": {
		"outfit": "male_peasant", "parts": ["male_head", "hair_beard"],
		"tint": Color("#7a68c8"), "faded": 0.85, "hair": Color("#dcd8e0"),
	},
	"npc_beacon_iris": {
		"outfit": "female_ranger", "parts": ["female_head", "hair_simpleparted"],
		"tint": Color("#f0a452"), "faded": 0.85, "hair": Color("#2a2440"), "gear": ["goggles", "scarf", "plate"],
	},
	"npc_scout_baltazar": {
		"outfit": "male_ranger", "parts": ["male_head_hood", "hair_beard"],
		"tint": Color("#b05a48"), "faded": 0.85, "hair": Color("#4a4048"), "gear": ["scarf", "plate"],
	},
	"npc_gardener_olivia": {
		"outfit": "female_peasant", "parts": ["female_head", "hair_long"],
		"tint": Color("#4eb08a"), "faded": 0.85, "hair": Color("#6a4030"), "gear": ["goggles"],
	},
	# Uma sentinela de ferro negro que desistiu da guerra: o corpo é o do monstro.
	"npc_sentinel_sete": {
		"outfit": "male_peasant", "parts": ["male_head", "hair_buzzed"],
		"visual": "res://scenes/monsters/black_sentinel_visual.tscn", "gear": [],
	},
	# Ysmerel. "elf" são os enfeites de ElfGear; todo elfo de lá traz a própria luz no peito ("heart").
	"npc_ilvane_vesper": {
		"outfit": "female_ranger", "parts": ["female_head_hood"],
		"tint": Color("#9ad8c4"), "faded": 0.7, "hair": Color("#e8c890"), "skin": Color("#fff0e4"), "elf": ["heart", "leaves"],
	},
	"npc_ilvane_home": {
		"outfit": "female_ranger", "parts": ["female_head", "hair_long"],
		"tint": Color("#9ad8c4"), "faded": 0.7, "hair": Color("#e8c890"), "skin": Color("#fff0e4"), "elf": ["ears", "heart", "leaves", "circlet"],
	},
	"npc_archkeeper_tamiel": {
		"outfit": "male_peasant", "parts": ["male_head", "hair_simpleparted"],
		"tint": Color("#d8c89a"), "faded": 0.8, "hair": Color("#8a5a34"), "skin": Color("#fff0e4"), "elf": ["ears", "heart", "leaves"], "idle": "Idle_Talking",
	},
	"npc_oriel": {
		"outfit": "female_peasant", "parts": ["female_head", "hair_long"],
		"tint": Color("#e8f4e4"), "faded": 0.92, "hair": Color("#c8d4d0"), "skin": Color("#fff2e8"), "elf": ["ears", "heart", "crown", "petals", "cape"], "cape": Color("#8fd8bc"), "size": 1.06,
	},
	"npc_smith_ferune": {
		"outfit": "male_peasant", "parts": ["male_head", "hair_beard", "hair_simpleparted"],
		"tint": Color("#c88a58"), "faded": 0.8, "hair": Color("#b8562c"), "skin": Color("#f0c8a8"), "elf": ["ears", "heart", "leaves"],
	},
	"npc_perfumer_mirsa": {
		"outfit": "female_peasant", "parts": ["female_head", "hair_buns"],
		"tint": Color("#f0b0c8"), "faded": 0.85, "hair": Color("#7a3a52"), "skin": Color("#e8c0a0"), "elf": ["ears", "heart", "flowers"], "idle": "Idle_Talking",
	},
	"npc_rootkeeper_eloen": {
		"outfit": "male_peasant", "parts": ["male_head", "hair_beard"],
		"tint": Color("#8a9a68"), "faded": 0.8, "hair": Color("#a8b08c"), "skin": Color("#d8b090"), "elf": ["ears", "heart", "leaves", "cape"], "cape": Color("#6a7a48"),
	},
	"npc_moonweaver_savra": {
		"outfit": "female_peasant", "parts": ["female_head", "hair_long"],
		"tint": Color("#a8bcf0"), "faded": 0.9, "hair": Color("#3a4470"), "skin": Color("#fbeee8"), "elf": ["ears", "heart", "circlet", "cape"], "cape": Color("#b8c8ff"),
	},
	"npc_archivist_ondriel": {
		"outfit": "male_peasant", "parts": ["male_head", "hair_simpleparted"],
		"tint": Color("#7a94b8"), "faded": 0.85, "hair": Color("#e4e0d4"), "skin": Color("#fff0e4"), "elf": ["ears", "heart", "circlet"], "idle": "Idle_Talking",
	},
	"npc_bard_lirio": {
		"outfit": "male_ranger", "parts": ["male_head", "hair_simpleparted"],
		"tint": Color("#e0a04a"), "faded": 0.85, "hair": Color("#d89a4a"), "skin": Color("#f4d4b8"), "elf": ["ears", "heart", "flowers"], "idle": "Idle_Talking",
	},
	"npc_child_pim": {
		"outfit": "male_peasant", "parts": ["male_head", "hair_buzzed"],
		"tint": Color("#8cd0e0"), "faded": 0.85, "hair": Color("#d8a860"), "skin": Color("#fff0e4"), "elf": ["ears", "heart"], "size": 0.68,
	},
	"npc_wellkeeper_nive": {
		"outfit": "female_ranger", "parts": ["female_head_hood"],
		"tint": Color("#c4d4ff"), "faded": 0.92, "hair": Color("#e8ecff"), "skin": Color("#f4ecff"), "glow": Color("#a9c4ff"), "elf": ["heart", "petals"],
	},
	"npc_clockmaker_tamsin": {
		"outfit": "female_peasant", "parts": ["female_head", "hair_buns"],
		"tint": Color("#c89a50"), "faded": 0.85, "hair": Color("#5a3a6a"), "skin": Color("#d8a888"), "elf": ["ears", "heart"], "gear": ["goggles"],
	},
	"npc_marksman_calis": {
		"outfit": "female_ranger", "parts": ["female_head", "hair_simpleparted"],
		"tint": Color("#6fae6c"), "faded": 0.8, "hair": Color("#33241c"), "skin": Color("#c89070"), "elf": ["ears", "heart", "leaves"],
	},
	"npc_stagkeeper_thandor": {
		"outfit": "male_ranger", "parts": ["male_head", "hair_beard"],
		"tint": Color("#c8a878"), "faded": 0.8, "hair": Color("#7a4a28"), "skin": Color("#f0cca8"), "elf": ["ears", "heart", "leaves", "flowers"],
	},
	"npc_captain_seren": {
		"outfit": "female_ranger", "parts": ["female_head", "hair_buns"],
		"tint": Color("#a8c8d8"), "faded": 0.85, "hair": Color("#b0482c"), "skin": Color("#fbe4d4"), "elf": ["ears", "heart", "circlet", "leaves", "cape"], "cape": Color("#3a7a68"),
	},
	"npc_healer_bruma": {
		"outfit": "female_peasant", "parts": ["female_head", "hair_long"],
		"tint": Color("#d8e4dc"), "faded": 0.9, "hair": Color("#8c94a4"), "skin": Color("#f4e4d8"), "elf": ["ears", "heart", "petals"],
	},
	# Semluz: a pele cinza-lilás de quem vive sem a luz, seiva escura e cacos de vidro no lugar das folhas.
	"npc_exile_corvane": {
		"outfit": "female_ranger", "parts": ["female_head", "hair_long"],
		"tint": Color("#6a5a86"), "faded": 0.85, "hair": Color("#4a2438"), "skin": Color("#b4a2c4"), "elf": ["ears_dusk", "hollow", "shards", "cape"], "cape": Color("#3c3054"),
	},
	"npc_mirror_maelis": {
		"outfit": "female_peasant", "parts": ["female_head", "hair_long"],
		"tint": Color("#b8d4f4"), "hair": Color("#cfe4ff"), "skin": Color("#c8dcff"), "glow": Color("#8fc0ff"), "elf": ["ears_dusk", "circlet"], "idle": "Idle_Talking",
	},
	"npc_page_orin": {
		"outfit": "male_peasant", "parts": ["male_head", "hair_simpleparted"],
		"tint": Color("#8c80b0"), "faded": 0.85, "hair": Color("#6a5a50"), "skin": Color("#cabcd4"), "elf": ["ears_dusk", "hollow"], "size": 0.84,
	},
	# Guardas da ronda (não vêm de maps.json).
	"guard": {
		"outfit": "male_ranger", "parts": ["male_head_hood"],
		"tint": Color("#8fb4f0"), "hair": Color("#3a2416"),
	},
}

## Quem está nas gaiolas de Ithravel: três Semluz que voltaram para buscar a rainha.
const CAPTIVES := {
	"captive_isaura": {
		"outfit": "female_ranger", "parts": ["female_head", "hair_long"],
		"tint": Color("#a898d0"), "faded": 0.85, "hair": Color("#5a2c3c"), "skin": Color("#c8b8d4"), "elf": ["ears_dusk", "hollow", "cape"], "cape": Color("#4a3c70"),
	},
	"captive_davin": {
		"outfit": "male_peasant", "parts": ["male_head", "hair_simpleparted", "hair_beard"],
		"tint": Color("#8fa0c8"), "faded": 0.85, "hair": Color("#8a7a70"), "skin": Color("#bcb0cc"), "elf": ["ears_dusk", "hollow"],
	},
	"captive_lume": {
		"outfit": "female_peasant", "parts": ["female_head", "hair_buns"],
		"tint": Color("#c0a0d8"), "faded": 0.85, "hair": Color("#6a3c5a"), "skin": Color("#d0c0d8"), "elf": ["ears_dusk", "hollow"], "size": 0.8,
	},
}
const DEFAULT := {"outfit": "male_peasant", "parts": ["male_head", "hair_buzzed"]}


static func _look(id: String) -> Dictionary:
	return CAPTIVES[id] if CAPTIVES.has(id) else LOOKS.get(id, DEFAULT)


static func apply(npc_id: String, model: CharacterModel) -> void:
	var look: Dictionary = _look(npc_id)
	model.outfit = _scene(look["outfit"])
	var parts: Array[PackedScene] = []
	for part: String in look["parts"]:
		parts.append(_scene(part))
	model.parts = parts
	model.outfit_tint = look.get("tint", Color.WHITE)
	# Tecido desbotado: toma a cor de "tint" e aparece melhor na noite das Ruínas.
	model.outfit_frost = look.get("faded", 0.0)
	if look.has("glow"):
		model.glow_color = look["glow"]
		model.glow = 0.28
		model.parts_tint = look["tint"]
	if look.has("skin"):
		model.parts_tint = look["skin"]
	model.hair_color = look.get("hair", model.hair_color)
	model.scale = Vector3.ONE * float(look.get("size", 1.0))


## Enfeites e corpos especiais; só depois de o modelo estar montado.
static func finish(npc_id: String, model: CharacterModel) -> void:
	var look: Dictionary = _look(npc_id)
	ResistanceGear.dress(model, look.get("gear", []))
	ElfGear.dress(model, look.get("elf", []), look.get("cape", Color.WHITE))
	if look.has("visual"):
		model.hide()
		var visual: HumanoidVisual = load(look["visual"]).instantiate()
		model.get_parent().add_child(visual)
		visual.rotation.y = PI
		visual.set_motion(0.0)
		Outline.dress(visual)


static func idle_animation(npc_id: String) -> StringName:
	return _look(npc_id).get("idle", "Idle")


static func _scene(file_name: String) -> PackedScene:
	return load(DIR + file_name + ".gltf")
