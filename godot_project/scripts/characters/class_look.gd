class_name ClassLook
extends RefCounted
## Traje e cores de cada classe do herói.

const LOOKS := {
	"blade_vanguard": {
		"outfit": "male_ranger", "parts": ["male_head_hood"], "tint": Color("#e09a8a"), "hair": Color("#3a2416"),
	},
	"aether_arcanist": {
		"outfit": "female_peasant", "parts": ["female_head", "hair_long"], "tint": Color("#a48cff"), "hair": Color("#e6dcff"),
	},
	"sylvan_ranger": {
		"outfit": "female_ranger", "parts": ["female_head_hood"], "tint": Color("#c4ffd2"), "hair": Color("#c9803c"),
	},
	"rune_gunblade": {
		"outfit": "male_peasant", "parts": ["male_head", "hair_simpleparted", "hair_beard"], "tint": Color("#e8b070"), "hair": Color("#5c3420"),
	},
}


## Chame antes de o modelo entrar na cena.
static func apply(class_id: String, model: CharacterModel) -> void:
	var look: Dictionary = LOOKS[class_id]
	model.outfit = _scene(look["outfit"])
	var parts: Array[PackedScene] = []
	for part: String in look["parts"]:
		parts.append(_scene(part))
	model.parts = parts
	model.outfit_tint = look["tint"]
	model.hair_color = look["hair"]


static func _scene(file_name: String) -> PackedScene:
	return load("res://assets/characters/quaternius/%s.gltf" % file_name)
