extends HumanoidVisual
## Ignis, o Rei Cinza: gigante em brasa, com coroa de fogo e uma lâmina refinada.

const EMBERS := preload("res://scenes/vfx/upgrade_aura.tscn")


func _ready() -> void:
	super()
	var fire := MonsterVisual.ethereal(Color("#ff7a1f"), Color("#ffd27a"), 1.4)
	var crown := Node3D.new()
	for i in 7:
		var angle := TAU * i / 7.0
		var spike := blob(crown, Vector3(cos(angle) * 0.13, 0.27, sin(angle) * 0.13), Vector3.ONE, fire, cone(0.2 if i % 2 == 0 else 0.13, 0.035))
		spike.rotation = Vector3(sin(angle) * 0.25, 0.0, -cos(angle) * 0.25)
	character.attach_to_bone(crown, "Head")
	var sword := WeaponVisual.new()
	WeaponGrip.equip(character, sword)
	sword.show_item({"item_id": "wpn_crimson_fang", "level": 9})
	sword.scale = Vector3(1.7, 1.25, 1.7)
	var embers: GPUParticles3D = EMBERS.instantiate()
	embers.amount = 30
	embers.lifetime = 1.6
	embers.position.y = 0.5
	embers.scale = Vector3(4.0, 1.4, 4.0)
	(embers.material_override as ShaderMaterial).set_shader_parameter("spark_color", Color("#ff7a2b"))
	embers.emitting = true
	add_child(embers)
	var light := OmniLight3D.new()
	light.light_color = Color("#ff8a3d")
	light.light_energy = 1.6
	light.omni_range = 6.0
	light.position.y = 1.2
	add_child(light)


## Gesto de magia usado nos golpes especiais.
func cast(duration: float) -> void:
	_busy = true
	character.animation_player.stop(true)
	character.play("Spell_Simple_Shoot", character.animation_player.get_animation("Spell_Simple_Shoot").length / duration)
	create_tween().tween_callback(func() -> void: _busy = false).set_delay(duration)


## A cada fase, as brasas ficam mais fortes.
func set_phase(phase: int) -> void:
	character.glow = 0.16 + 0.12 * phase
	character.set_flash(0.0)
