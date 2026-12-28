class_name CritterShapes
extends RefCounted
## Formas dos bichos, em metros, de frente para +Z. Cada uma devolve as peças que Critter monta e anima.

const EYE := Color("#14100f")


static func build(kind: String) -> Dictionary:
	match kind:
		"chicken":
			return _chicken()
		"crow":
			return _crow()
		"cat":
			return _beast({"leg": 0.17, "thick": 0.026, "long": 0.3, "body": [0.055, 0.068, 0.062, 0.05], "neck": Vector3(0, 0.07, 0.05), "head": 0.062, "snout": 0.035,
				"ears": [0.06, 0.03, 0.5], "tail": [Vector3(0, 0.02, -0.1), Vector3(0, 0.14, -0.17), Vector3(0, 0.27, -0.13)], "tail_thick": 0.018,
				"coat": Color("#c9c2b8"), "belly": Color("#efe9df"), "tones": [Color("#d08a4a"), Color("#5a555c"), Color("#f2ece2"), Color("#8d7a68")]})
		"dog":
			return _beast({"leg": 0.3, "thick": 0.036, "long": 0.46, "body": [0.085, 0.105, 0.09, 0.075], "neck": Vector3(0, 0.13, 0.1), "head": 0.09, "snout": 0.1,
				"ears": [0.09, 0.035, 1.5], "tail": [Vector3(0, 0.08, -0.1), Vector3(0, 0.2, -0.13)], "tail_thick": 0.026,
				"coat": Color("#c7b29a"), "belly": Color("#efe6d8"), "tones": [Color("#c98f55"), Color("#8a6a50"), Color("#e8dcc8")]})
		"wolfhound":
			return _beast({"leg": 0.42, "thick": 0.045, "long": 0.62, "body": [0.11, 0.145, 0.12, 0.1], "neck": Vector3(0, 0.17, 0.14), "head": 0.11, "snout": 0.13,
				"ears": [0.12, 0.045, 0.35], "tail": [Vector3(0, -0.04, -0.15), Vector3(0, -0.12, -0.3)], "tail_thick": 0.05,
				"coat": Color("#c3c8d2"), "belly": Color("#eef1f5"), "tones": [Color("#aab4c4"), Color("#e2e8f0")]})
		"sheep":
			return _sheep()
		"rabbit":
			return _beast({"leg": 0.08, "thick": 0.026, "long": 0.16, "body": [0.075, 0.08, 0.062, 0.045], "neck": Vector3(0, 0.05, 0.03), "head": 0.048, "snout": 0.02,
				"ears": [0.13, 0.02, 0.12], "tail": [Vector3(0, 0.02, -0.03), Vector3(0, 0.03, -0.05)], "tail_thick": 0.035,
				"coat": Color("#cfc6ba"), "belly": Color("#f2ede4"), "tones": [Color("#b89a78"), Color("#f0ece6"), Color("#8f8890")]})
		"deer":
			return _beast({"leg": 0.62, "thick": 0.036, "long": 0.66, "body": [0.13, 0.165, 0.15, 0.12], "neck": Vector3(0, 0.36, 0.2), "head": 0.09, "snout": 0.13,
				"ears": [0.13, 0.04, 1.0], "tail": [Vector3(0, 0.03, -0.05), Vector3(0, -0.05, -0.1)], "tail_thick": 0.035, "antlers": 1.0,
				"coat": Color("#a97a52"), "belly": Color("#e0cbb0"), "tones": [Color("#ffffff"), Color("#d8c0a8")]})
		"rat":
			return _beast({"leg": 0.035, "thick": 0.012, "long": 0.14, "body": [0.042, 0.046, 0.036, 0.026], "neck": Vector3(0, 0.005, 0.03), "head": 0.028, "snout": 0.045,
				"ears": [0.03, 0.018, 0.6], "tail": [Vector3(0, -0.02, -0.1), Vector3(0, -0.02, -0.22)], "tail_thick": 0.007,
				"coat": Color("#5d535a"), "belly": Color("#7a6c70"), "tones": [Color("#ffffff"), Color("#c8b8b0")]})
		"horse":
			return _horse()
		"stag":
			return _beast({"leg": 0.78, "thick": 0.058, "long": 0.86, "body": [0.17, 0.2, 0.2, 0.17], "neck": Vector3(0, 0.36, 0.2), "head": 0.125, "snout": 0.15,
				"ears": [0.18, 0.05, 1.25], "tail": [Vector3(0, 0.02, -0.08), Vector3(0, -0.06, -0.13)], "tail_thick": 0.06, "antlers": 1.9, "bone": Color("#d8c48c"),
				"coat": Color("#ece8e0"), "belly": Color("#ffffff"), "tones": [Color("#ffffff"), Color("#f4ead8")]})
		# O cervo de montaria: do porte do corcel, para a mesma sela servir nos dois.
		"great_stag":
			return _beast({"leg": 0.9, "thick": 0.066, "long": 1.0, "body": [0.215, 0.27, 0.262, 0.215], "neck": Vector3(0, 0.46, 0.25), "head": 0.14, "snout": 0.17,
				"ears": [0.2, 0.055, 1.25], "tail": [Vector3(0, 0.02, -0.09), Vector3(0, -0.08, -0.16)], "tail_thick": 0.075, "antlers": 2.35, "bone": Color("#e2cf98"),
				"coat": Color("#dcd8d2"), "belly": Color("#f6f4ee"), "tones": [Color("#ffffff")]})
		"fawn":
			return _beast({"leg": 0.44, "thick": 0.034, "long": 0.46, "body": [0.09, 0.105, 0.095, 0.075], "neck": Vector3(0, 0.2, 0.1), "head": 0.085, "snout": 0.07,
				"ears": [0.15, 0.038, 1.2], "tail": [Vector3(0, 0.03, -0.05), Vector3(0, -0.02, -0.08)], "tail_thick": 0.04,
				"coat": Color("#e6d8c4"), "belly": Color("#ffffff"), "tones": [Color("#ffffff"), Color("#f0d8b8")]})
		"dove":
			return _crow(Color("#f2efe8"), Color("#e8a878"))
		"swan":
			return _swan()
	return {}


## Quadrúpede comum: corpo, pescoço com cabeça, quatro pernas e rabo.
static func _beast(p: Dictionary) -> Dictionary:
	var leg: float = p["leg"]
	var long: float = p["long"]
	var girth: Array = p["body"]
	var coat: Color = p["coat"]
	var top: float = leg + girth[1] * 0.75
	var body := MeshKit.begin()
	MeshKit.tube(body, [Vector3(0, top, -long * 0.62), Vector3(0, top, -long * 0.5), Vector3(0, top - girth[0] * 0.1, -long * 0.15), Vector3(0, top, long * 0.25), Vector3(0, top + 0.01, long * 0.5), Vector3(0, top + 0.01, long * 0.62)],
		[0.0, girth[0], girth[1], girth[2], girth[3], 0.0], 9, coat)
	MeshKit.tube(body, [Vector3(0, top - girth[1] * 0.35, -long * 0.4), Vector3(0, top - girth[1] * 0.45, 0), Vector3(0, top - girth[1] * 0.3, long * 0.42)], [0.0, girth[1] * 0.78, 0.0], 8, p["belly"])
	var neck: Vector3 = p["neck"]
	var size: float = p["head"]
	var head := MeshKit.begin()
	MeshKit.tube(head, [Vector3(0, -girth[3] * 0.4, -girth[3] * 0.5), neck * 0.5, neck], [girth[3] * 0.95, size * 0.85, size * 0.7], 8, coat)
	MeshKit.tube(head, [neck + Vector3(0, 0, -size), neck + Vector3(0, size * 0.15, -size * 0.45), neck + Vector3(0, size * 0.1, size * 0.35), neck + Vector3(0, -size * 0.2, size * 0.9), neck + Vector3(0, -size * 0.28, size * 0.9 + p["snout"]), neck + Vector3(0, -size * 0.28, size * 0.95 + p["snout"])],
		[0.0, size * 0.92, size * 0.95, size * 0.55, size * 0.36, 0.0], 9, coat)
	MeshKit.lathe(head, [Vector2(0, -size * 0.18), Vector2(size * 0.2, 0), Vector2(0, size * 0.16)], 6, EYE, neck + Vector3(0, -size * 0.18, size * 0.93 + p["snout"]))
	var ears: Array = p["ears"]
	for side: float in [-1.0, 1.0]:
		MeshKit.lathe(head, [Vector2(0, -size * 0.17), Vector2(size * 0.17, 0), Vector2(0, size * 0.17)], 6, EYE, neck + Vector3(side * size * 0.68, size * 0.25, size * 0.55))
		var foot := neck + Vector3(side * size * 0.5, size * 0.75, -size * 0.1)
		var way := Vector3(side * sin(ears[2]), cos(ears[2]), 0.0)
		MeshKit.tube(head, [foot, foot + way * ears[0] * 0.5, foot + way * ears[0]], [ears[1], ears[1] * 0.85, 0.0], 5, coat.darkened(0.22))
		if p.has("antlers"):
			var root := neck + Vector3(side * size * 0.35, size * 0.8, -size * 0.1)
			var bone: Color = p.get("bone", Color("#d9c39c"))
			var big: float = p["antlers"]
			MeshKit.tube(head, [root, root + Vector3(side * 0.12, 0.16, -0.06) * big, root + Vector3(side * 0.16, 0.36, 0.0) * big], [0.018 * big, 0.014 * big, 0.0], 5, bone)
			MeshKit.tube(head, [root + Vector3(side * 0.1, 0.13, -0.05) * big, root + Vector3(side * 0.1, 0.24, 0.1) * big], [0.013 * big, 0.0], 5, bone)
			MeshKit.tube(head, [root + Vector3(side * 0.135, 0.24, -0.04) * big, root + Vector3(side * 0.24, 0.32, 0.02) * big], [0.011 * big, 0.0], 5, bone)
	var limb := MeshKit.begin()
	var thick: float = p["thick"]
	MeshKit.tube(limb, [Vector3(0, thick * 1.2, 0), Vector3(0, 0, 0), Vector3(0, -leg * 0.5, -thick * 0.3), Vector3(0, -leg + thick * 0.5, 0), Vector3(0, -leg + thick * 0.3, thick * 1.1), Vector3(0, -leg + thick * 0.2, thick * 1.8)],
		[0.0, thick * 1.35, thick * 0.85, thick * 0.75, thick * 0.7, 0.0], 6, coat.darkened(0.12))
	var tail := MeshKit.begin()
	var joints: Array = p["tail"]
	var points: PackedVector3Array = [Vector3.ZERO]
	var radii: PackedFloat32Array = [p["tail_thick"] * 0.8]
	for i in joints.size():
		points.append(joints[i])
		radii.append(p["tail_thick"] if i < joints.size() - 1 else 0.004)
	MeshKit.tube(tail, points, radii, 6, coat.darkened(0.08))
	var wide: float = girth[1] * 0.55
	return {
		"tones": p["tones"], "body": body.commit(), "head": head.commit(), "head_at": Vector3(0, top + girth[3] * 0.4, long * 0.46), "leg": limb.commit(),
		"legs_at": [Vector3(-wide, leg, long * 0.4), Vector3(wide, leg, long * 0.4), Vector3(-wide, leg, -long * 0.42), Vector3(wide, leg, -long * 0.42)],
		"tail": tail.commit(), "tail_at": Vector3(0, top + girth[0] * 0.4, -long * 0.56),
	}


static func _chicken() -> Dictionary:
	var feather := Color("#f0e8da")
	var body := MeshKit.begin()
	MeshKit.tube(body, [Vector3(0, 0.33, -0.2), Vector3(0, 0.29, -0.13), Vector3(0, 0.25, -0.03), Vector3(0, 0.25, 0.07), Vector3(0, 0.3, 0.15), Vector3(0, 0.32, 0.18)], [0.0, 0.075, 0.125, 0.115, 0.06, 0.0], 9, feather)
	for i in 5:
		var fan := (i - 2) * 0.32
		MeshKit.tube(body, [Vector3(0, 0.3, -0.12), Vector3(sin(fan) * 0.06, 0.41, -0.22), Vector3(sin(fan) * 0.12, 0.46 - absf(fan) * 0.05, -0.27)], [0.03, 0.028, 0.0], 5, feather.darkened(0.35))
	for side: float in [-1.0, 1.0]:
		MeshKit.tube(body, [Vector3(side * 0.1, 0.29, 0.08), Vector3(side * 0.128, 0.26, -0.02), Vector3(side * 0.1, 0.27, -0.15)], [0.0, 0.055, 0.0], 6, feather.darkened(0.18))
	var head := MeshKit.begin()
	MeshKit.tube(head, [Vector3(0, -0.06, -0.03), Vector3(0, 0.05, 0.0), Vector3(0, 0.12, 0.015), Vector3(0, 0.165, 0.015)], [0.06, 0.042, 0.043, 0.0], 8, feather)
	MeshKit.tube(head, [Vector3(0, 0.115, 0.045), Vector3(0, 0.105, 0.1)], [0.02, 0.0], 5, Color("#e8a03a"))
	for i in 3:
		MeshKit.lathe(head, [Vector2(0, -0.02), Vector2(0.018, 0), Vector2(0, 0.03)], 5, Color("#c9302a"), Vector3(0, 0.17, 0.035 - i * 0.025))
	MeshKit.lathe(head, [Vector2(0, -0.03), Vector2(0.014, -0.01), Vector2(0, 0.01)], 5, Color("#c9302a"), Vector3(0, 0.08, 0.06))
	for side: float in [-1.0, 1.0]:
		MeshKit.lathe(head, [Vector2(0, -0.009), Vector2(0.009, 0), Vector2(0, 0.009)], 5, EYE, Vector3(side * 0.036, 0.125, 0.035))
	return {
		"tones": [Color("#ffffff"), Color("#d9894a"), Color("#8f5236"), Color("#6a6468")], "body": body.commit(), "head": head.commit(), "head_at": Vector3(0, 0.32, 0.12),
		"leg": _bird_leg(0.17, Color("#e0a040")), "legs_at": [Vector3(-0.05, 0.17, 0.01), Vector3(0.05, 0.17, 0.01)],
	}


static func _bird_leg(length: float, color: Color) -> ArrayMesh:
	var leg := MeshKit.begin()
	MeshKit.tube(leg, [Vector3(0, 0.02, 0), Vector3(0, -length + 0.01, 0)], [0.012, 0.009], 5, color)
	for toe: float in [-0.5, 0.0, 0.5]:
		MeshKit.tube(leg, [Vector3(0, -length + 0.012, 0), Vector3(sin(toe) * 0.06, -length + 0.008, cos(toe) * 0.06)], [0.009, 0.003], 4, color)
	return leg.commit()


static func _crow(plume := Color("#2a2a36"), beak := Color("#57535c")) -> Dictionary:
	var body := MeshKit.begin()
	MeshKit.tube(body, [Vector3(0, 0.13, -0.3), Vector3(0, 0.15, -0.16), Vector3(0, 0.17, -0.04), Vector3(0, 0.19, 0.06), Vector3(0, 0.22, 0.13)], [0.012, 0.045, 0.072, 0.065, 0.0], 8, plume)
	MeshKit.quad(body, Vector3(-0.035, 0.15, -0.16), Vector3(0.035, 0.15, -0.16), Vector3(0.06, 0.13, -0.33), Vector3(-0.06, 0.13, -0.33), plume.lightened(0.06))
	var head := MeshKit.begin()
	MeshKit.tube(head, [Vector3(0, -0.04, -0.03), Vector3(0, 0.02, 0.0), Vector3(0, 0.055, 0.02), Vector3(0, 0.085, 0.02)], [0.045, 0.043, 0.04, 0.0], 8, plume)
	MeshKit.tube(head, [Vector3(0, 0.048, 0.045), Vector3(0, 0.03, 0.13)], [0.018, 0.0], 5, beak)
	for side: float in [-1.0, 1.0]:
		MeshKit.lathe(head, [Vector2(0, -0.009), Vector2(0.009, 0), Vector2(0, 0.009)], 5, Color("#ffb347"), Vector3(side * 0.034, 0.06, 0.04))
	# Asa aberta para +X, com as penas da ponta separadas.
	var wing := MeshKit.begin()
	for flip in [false, true]:
		var patches := [[Vector3(0, 0, 0.07), Vector3(0.2, 0.01, 0.09), Vector3(0.2, 0, -0.1), Vector3(0, 0, -0.1)]]
		for i in 4:
			patches.append([Vector3(0.18, 0.01, 0.09 - i * 0.045), Vector3(0.44 - i * 0.05, 0, 0.05 - i * 0.075), Vector3(0.42 - i * 0.05, 0, 0.02 - i * 0.075), Vector3(0.18, 0, 0.045 - i * 0.045)])
		for patch: Array in patches:
			if flip:
				patch.reverse()
			MeshKit.quad(wing, patch[0], patch[1], patch[2], patch[3], plume.lightened(0.05) if not flip else plume.darkened(0.2))
	return {
		"tones": [Color("#ffffff"), Color("#cfd0e8")], "body": body.commit(), "head": head.commit(), "head_at": Vector3(0, 0.22, 0.08), "wing": wing.commit(), "wing_at": Vector3(0.045, 0.2, 0.0),
		"leg": _bird_leg(0.11, beak.darkened(0.35)), "legs_at": [Vector3(-0.03, 0.115, 0.01), Vector3(0.03, 0.115, 0.01)],
	}


## Cisne: só o que fica acima da água, com o pescoço em S e as asas dobradas.
static func _swan() -> Dictionary:
	var plume := Color("#f4f2ee")
	var body := MeshKit.begin()
	MeshKit.tube(body, [Vector3(0, 0.12, -0.5), Vector3(0, 0.1, -0.36), Vector3(0, 0.06, -0.12), Vector3(0, 0.06, 0.14), Vector3(0, 0.12, 0.34), Vector3(0, 0.16, 0.42)], [0.0, 0.12, 0.23, 0.22, 0.12, 0.0], 11, plume)
	for side: float in [-1.0, 1.0]:
		for i in 6:
			ElfKit.blade(body, Vector3(side * (0.16 - i * 0.012), 0.2 + i * 0.012, 0.16 - i * 0.07), Vector3(side * 0.18, 0.24 + i * 0.03, -1.0).normalized(), Vector3(side * 0.8, 1.0, 0).normalized(), 0.4, 0.17, plume.darkened(0.03 * (i % 3)), 0.06)
	var head := MeshKit.begin()
	MeshKit.tube(head, ElfKit.curve([Vector3(0, -0.1, -0.06), Vector3(0, 0.12, 0.08), Vector3(0, 0.34, 0.0), Vector3(0, 0.5, 0.05), Vector3(0, 0.5, 0.14)], 3), [0.08, 0.07, 0.058, 0.05, 0.046, 0.043, 0.041, 0.04, 0.042, 0.048, 0.05, 0.046, 0.03], 8, plume)
	MeshKit.tube(head, [Vector3(0, 0.495, 0.13), Vector3(0, 0.47, 0.24)], [0.03, 0.006], 6, Color("#e8903c"))
	MeshKit.lathe(head, [Vector2(0, -0.02), Vector2(0.02, 0), Vector2(0, 0.02)], 6, EYE, Vector3(0, 0.52, 0.16))
	for side: float in [-1.0, 1.0]:
		MeshKit.lathe(head, [Vector2(0, -0.01), Vector2(0.01, 0), Vector2(0, 0.01)], 5, EYE, Vector3(side * 0.04, 0.515, 0.13))
	return {"tones": [Color("#ffffff")], "body": body.commit(), "head": head.commit(), "head_at": Vector3(0, 0.16, 0.34), "leg": null, "legs_at": []}


static func _sheep() -> Dictionary:
	var shape := _beast({"leg": 0.3, "thick": 0.036, "long": 0.55, "body": [0.13, 0.15, 0.14, 0.11], "neck": Vector3(0, 0.1, 0.12), "head": 0.078, "snout": 0.075,
		"ears": [0.1, 0.03, 1.7], "tail": [Vector3(0, -0.02, -0.04), Vector3(0, -0.09, -0.07)], "tail_thick": 0.035,
		"coat": Color("#4d4348"), "belly": Color("#ded5c6"), "tones": [Color("#ffffff"), Color("#e8dccb"), Color("#b8aca4")]})
	# Lã: bolas espalhadas pelo corpo.
	var wool := MeshKit.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 34:
		var along := rng.randf_range(-1.0, 1.0)
		var around := rng.randf_range(-0.5, PI + 0.5)
		var reach := 0.155 * sqrt(1.0 - along * along * 0.6)
		var size := rng.randf_range(0.075, 0.11)
		MeshKit.lathe(wool, [Vector2(0, -size), Vector2(size * 0.8, -size * 0.55), Vector2(size, 0), Vector2(size * 0.8, size * 0.55), Vector2(0, size)], 7, Color("#efe8dc").darkened(rng.randf() * 0.12),
			Vector3(cos(around) * reach, 0.43 + sin(around) * reach, along * 0.29))
	shape["body"] = wool.commit()
	return shape


## Cavalo a vapor: chapas de cobre, engrenagens nas juntas, crina de canos e olhos acesos.
static func _horse() -> Dictionary:
	var plate := Color("#b56a3c")
	var iron := Color("#6b6570")
	var body := MeshKit.begin()
	MeshKit.tube(body, [Vector3(0, 1.12, -0.72), Vector3(0, 1.13, -0.62), Vector3(0, 1.08, -0.3), Vector3(0, 1.06, 0.05), Vector3(0, 1.1, 0.42), Vector3(0, 1.14, 0.62), Vector3(0, 1.15, 0.68)], [0.0, 0.2, 0.27, 0.27, 0.25, 0.14, 0.0], 12, plate)
	for z: float in [-0.45, -0.08, 0.3]:
		MeshKit.tube(body, [Vector3(0, 1.08, z - 0.03), Vector3(0, 1.08, z + 0.03)], [0.29, 0.29], 14, iron)
	MeshKit.lathe(body, [Vector2(0.09, 1.3), Vector2(0.09, 1.52), Vector2(0.13, 1.56), Vector2(0.07, 1.56)], 9, iron, Vector3(0, 0, -0.45))
	var head := MeshKit.begin()
	MeshKit.tube(head, [Vector3(0, -0.12, -0.12), Vector3(0, 0.2, 0.08), Vector3(0, 0.44, 0.17)], [0.19, 0.13, 0.1], 10, plate)
	MeshKit.tube(head, [Vector3(0, 0.52, 0.06), Vector3(0, 0.5, 0.14), Vector3(0, 0.46, 0.26), Vector3(0, 0.34, 0.46), Vector3(0, 0.31, 0.52)], [0.0, 0.11, 0.115, 0.075, 0.0], 9, plate.darkened(0.1))
	for i in 6:
		var at := Vector3(0, -0.02 + i * 0.09, -0.12 + i * 0.045)
		MeshKit.tube(head, [at, at + Vector3(0, 0.09, -0.1)], [0.022, 0.018], 5, iron)
	for side: float in [-1.0, 1.0]:
		MeshKit.tube(head, [Vector3(side * 0.06, 0.56, 0.1), Vector3(side * 0.075, 0.69, 0.1)], [0.035, 0.0], 5, plate.darkened(0.25))
		MeshKit.lathe(head, [Vector2(0, -0.035), Vector2(0.035, 0), Vector2(0, 0.035)], 7, Color("#ffd27a"), Vector3(side * 0.1, 0.48, 0.25))
	var leg := MeshKit.begin()
	MeshKit.tube(leg, [Vector3(0, 0.12, 0), Vector3(0, 0.0, 0), Vector3(0, -0.38, 0.02)], [0.05, 0.095, 0.055], 8, plate.darkened(0.15))
	MeshKit.tube(leg, [Vector3(0, -0.38, 0.02), Vector3(0, -0.78, 0)], [0.04, 0.036], 7, iron)
	MeshKit.lathe(leg, [Vector2(0.085, -0.92), Vector2(0.075, -0.84), Vector2(0.045, -0.77)], 8, iron.darkened(0.3))
	MeshKit.lathe(leg, [Vector2(0, -0.45), Vector2(0.06, -0.4), Vector2(0.06, -0.36), Vector2(0, -0.31)], 8, iron)
	var tail := MeshKit.begin()
	for i in 5:
		var side := (i - 2) * 0.035
		MeshKit.tube(tail, [Vector3(side * 0.4, 0, 0), Vector3(side, -0.18, -0.16), Vector3(side * 1.4, -0.52, -0.16)], [0.018, 0.018, 0.008], 5, iron)
	var gears := SurfaceTool.new()
	for side: float in [-1.0, 1.0]:
		for spot: Vector3 in [Vector3(side * 0.27, 1.0, 0.36), Vector3(side * 0.27, 1.02, -0.42)]:
			gears.append_from(Steampunk.gear_mesh(0.16, 11, 0.05), 0, Transform3D(Basis(Vector3.UP, PI / 2.0), spot))
	return {
		"metal_body": true, "tones": [Color("#b87346"), Color("#8a8a92"), Color("#c9a24a")], "body": body.commit(), "head": head.commit(), "head_at": Vector3(0, 1.2, 0.55), "leg": leg.commit(),
		"legs_at": [Vector3(-0.15, 0.92, 0.42), Vector3(0.15, 0.92, 0.42), Vector3(-0.15, 0.92, -0.48), Vector3(0.15, 0.92, -0.48)],
		"tail": tail.commit(), "tail_at": Vector3(0, 1.2, -0.68), "metal": gears.commit(),
	}
