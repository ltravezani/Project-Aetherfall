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
	# Guardas da ronda (não vêm de maps.json).
	"guard": {
		"outfit": "male_ranger", "parts": ["male_head_hood"],
		"tint": Color("#8fb4f0"), "hair": Color("#3a2416"),
	},
}

const DEFAULT := {"outfit": "male_peasant", "parts": ["male_head", "hair_buzzed"]}


static func apply(npc_id: String, model: CharacterModel) -> void:
	var look: Dictionary = LOOKS.get(npc_id, DEFAULT)
	model.outfit = _scene(look["outfit"])
	var parts: Array[PackedScene] = []
	for part: String in look["parts"]:
		parts.append(_scene(part))
	model.parts = parts
	model.outfit_tint = look.get("tint", Color.WHITE)
	if look.has("glow"):
		model.glow_color = look["glow"]
		model.glow = 0.28
		model.parts_tint = look["tint"]
	model.hair_color = look.get("hair", model.hair_color)


static func idle_animation(npc_id: String) -> StringName:
	return LOOKS.get(npc_id, DEFAULT).get("idle", "Idle")


static func _scene(file_name: String) -> PackedScene:
	return load(DIR + file_name + ".gltf")
