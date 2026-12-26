class_name UpgradeSystem
extends RefCounted
## Calcula bônus e feedback visual (+0 a +15) no estilo MU Online.

static func get_visual_tier(upgrade_level: int) -> String:
	if upgrade_level >= 13:
		return "prismatico_continuo"
	if upgrade_level >= 11:
		return "halo_e_trilha"
	if upgrade_level >= 9:
		return "aura_dourada_pulsante"
	if upgrade_level >= 7:
		return "brilho_metalico_suave"
	return "limpo_semi_anime"


static func get_power_multiplier(upgrade_level: int) -> float:
	var clamped := clampi(upgrade_level, 0, 15)
	return 1.0 + float(clamped) * 0.09


static func try_upgrade(current_level: int, economy_table: Array, rng: RandomNumberGenerator = null) -> Dictionary:
	if current_level >= 15:
		return {"success": false, "new_level": current_level, "reason": "max_level"}

	var target := current_level + 1
	var entry: Dictionary = {}
	for row in economy_table:
		if row.get("target_upgrade") == "+%d" % target:
			entry = row
			break

	if entry.is_empty():
		return {"success": false, "new_level": current_level, "reason": "missing_rule"}

	var generator := rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		generator.randomize()

	var roll := generator.randf()
	var rate := float(entry.get("success_rate", 0.0))
	if roll <= rate:
		return {"success": true, "new_level": target, "visual_tier": get_visual_tier(target)}

	var penalty := str(entry.get("fail_penalty", "nenhuma"))
	var new_level := current_level
	if penalty.contains("reduz 2"):
		new_level = maxi(0, current_level - 2)
	elif penalty.contains("reduz 1"):
		new_level = maxi(0, current_level - 1)

	return {"success": false, "new_level": new_level, "visual_tier": get_visual_tier(new_level), "reason": "failed_roll"}
