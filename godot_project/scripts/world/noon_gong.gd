class_name NoonGong
extends BossCall
## Gongo na borda da Cratera do Meio-Dia: acorda Meridiano na última missão do Capítulo 3 e, depois dela, para a
## revanche. O chefe fica preso no centro da cratera, e o gongo está na entrada, ao sul.

const LIGHT := Color("#c49bff")

var _disc := Node3D.new()


static func create(map: GameMap, summon: Dictionary) -> NoonGong:
	var node := NoonGong.new()
	node.name = "NoonGong"
	node.setup(map, summon)
	node.position = map.ground_point(summon["call_pos"])
	node.title = "Gongo do Meio-Dia"
	node.verb = "tocar o gongo do meio-dia"
	node.rest_id = "noon_gong"
	node.theme = "meridian"
	node.tone = MeridianBoss.NOON
	node.call_banner = "O gongo soa, e todos os relógios param"
	node.phase_banners = ["Meridiano, o Relógio sem Dono", "Fase 2: o chão congela em fatias. Procure as três livres", "Fase final: quebre o sino antes que o anel feche"]
	node.win_banner = "O Relógio sem Dono parou"
	node.reach = 66.0
	node.arena = Vector3(summon["pos"][0] - summon["call_pos"][0], 0, summon["pos"][2] - summon["call_pos"][2])
	node.rise_at = node.arena
	return node


func _boss_level() -> int:
	return maxi(_map.player.combat.level, int(GameDatabase.get_monster_by_id(_summon["monster_id"])["level"]))


func call_boss() -> void:
	if can_call():
		var swing := create_tween()
		for angle: float in [0.5, -0.38, 0.26, -0.15, 0.0]:
			swing.tween_property(_disc, "rotation:x", angle, 0.34).set_trans(Tween.TRANS_SINE)
	super()


## Pórtico de pedra com um disco de bronze pendurado e o malho encostado no pé.
func _build() -> void:
	trigger.rotation.y = 0.25
	var stone := MeshKit.begin()
	for side: float in [-1.0, 1.0]:
		MeshKit.lathe(stone, [Vector2(0.52, -0.3), Vector2(0.52, 0.25), Vector2(0.34, 0.42), Vector2(0.26, 2.7), Vector2(0.4, 2.85), Vector2(0.0, 2.95)], 8, Color.WHITE, Vector3(side * 1.45, 0, 0))
	MeshKit.box(stone, Transform3D(Basis(), Vector3(0, 2.98, 0)), Vector3(3.8, 0.34, 0.6))
	MeshKit.instance(trigger, stone, Surface.stone(Color("#5a5370")))
	_disc.position.y = 2.75
	trigger.add_child(_disc)
	var bronze := MeshKit.begin()
	var place := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, -1.2, 0))
	var plate := MeshKit.begin()
	MeshKit.lathe(plate, [Vector2(0.0, 0.16), Vector2(0.22, 0.15), Vector2(0.26, 0.08), Vector2(0.8, 0.05), Vector2(0.92, -0.05), Vector2(0.92, -0.12), Vector2(0.0, -0.08)], 24)
	bronze.append_from(plate.commit(), 0, place)
	for side: float in [-0.5, 0.5]:
		MeshKit.tube(bronze, [Vector3(side, 0.1, 0), Vector3(side, -0.5, 0)], [0.03, 0.03], 5)
	MeshKit.instance(_disc, bronze, Surface.metal(Steampunk.BRASS))
	var marks := MeshKit.begin()
	for i in 12:
		var angle := TAU * i / 12.0
		MeshKit.box(marks, Transform3D(Basis(Vector3.BACK, -angle), Vector3(sin(angle) * 0.62, -1.2 + cos(angle) * 0.62, 0.07)), Vector3(0.05, 0.16, 0.04))
	MeshKit.instance(_disc, marks, MeshKit.matte(LIGHT, 1.8))
	var mallet := MeshKit.begin()
	MeshKit.tube(mallet, [Vector3(1.75, 0.1, 0.5), Vector3(1.5, 1.35, 0.3)], [0.045, 0.045], 6)
	MeshKit.instance(trigger, mallet, Surface.wood(Color("#6a4a3a")))
	var head := MeshKit.begin()
	MeshKit.tube(head, [Vector3(1.32, 1.36, 0.24), Vector3(1.66, 1.46, 0.36)], [0.16, 0.16], 9)
	MeshKit.instance(trigger, head, Surface.metal(Steampunk.COPPER))
	Steampunk.add_halo(trigger, Vector3(0, 1.55, 0.3), LIGHT, 2.8)
