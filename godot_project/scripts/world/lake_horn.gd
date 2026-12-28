class_name LakeHorn
extends BossCall
## Trompa fincada no Lago Congelado: chama Alarico na última missão do Capítulo 2 e, depois dela, para a revanche.
## Durante a luta o lago fica só para os dois: os lanceiros da margem somem até o fim.


static func create(map: GameMap, summon: Dictionary) -> LakeHorn:
	var node := LakeHorn.new()
	node.name = "LakeHorn"
	node.setup(map, summon)
	node.position = map.ground_point(summon["pos"])
	node.title = "Trompa do Príncipe"
	node.verb = "tocar a trompa do príncipe"
	node.rest_id = "lake_horn"
	node.theme = "alaric"
	node.tone = AlaricBoss.TIDE
	node.call_banner = "A trompa ecoa sob o gelo"
	node.phase_banners = ["Alarico, o Príncipe do Degelo", "Fase 2: o gelo racha sob os seus pés", "Fase final: passe pela abertura das ondas"]
	node.win_banner = "Alarico baixou a espada"
	node.rise_at = Vector3(0, 0, -11)
	return node


func _set_arena(is_busy: bool) -> void:
	if _map.spawners.has("frost_lancer"):
		_map.spawners["frost_lancer"].is_paused = is_busy


## Trompa de guerra curva, de osso e latão, presa em uma pedra de gelo.
func _build() -> void:
	var ice := MeshKit.begin()
	for i in 9:
		var way := Vector3(cos(TAU * i / 9.0), 0, sin(TAU * i / 9.0))
		MeshKit.crystal(ice, way * 0.25 + Vector3.DOWN * 0.2, (way * 0.55 + Vector3.UP).normalized(), 1.5 - 0.35 * (i % 3), 0.24, Color.WHITE)
	MeshKit.instance(trigger, ice, MeshKit.matte(Color("#8fe0ff"), 0.45))
	var bone := MeshKit.begin()
	MeshKit.tube(bone, [Vector3(-0.75, 1.15, 0), Vector3(-0.5, 0.95, 0), Vector3(-0.1, 0.95, 0), Vector3(0.35, 1.2, 0), Vector3(0.68, 1.7, 0), Vector3(0.78, 2.15, 0)], [0.04, 0.07, 0.12, 0.17, 0.24, 0.36], 14)
	MeshKit.instance(trigger, bone, MeshKit.matte(Color("#e6dcc4")))
	var brass := MeshKit.begin()
	MeshKit.tube(brass, [Vector3(-0.86, 1.25, 0), Vector3(-0.72, 1.12, 0)], [0.07, 0.05], 10)
	for band: Array in [[Vector3(-0.1, 0.95, 0), Vector3(0.05, 1.02, 0), 0.145], [Vector3(0.52, 1.44, 0), Vector3(0.6, 1.56, 0), 0.235], [Vector3(0.76, 2.08, 0), Vector3(0.79, 2.2, 0), 0.385]]:
		MeshKit.tube(brass, [band[0], band[1]], [band[2], band[2]], 14)
	MeshKit.instance(trigger, brass, Steampunk.metal_material(Steampunk.BRASS))
	Steampunk.add_halo(trigger, Vector3(0.75, 2.1, 0), Color("#7fffe0"), 2.4)
