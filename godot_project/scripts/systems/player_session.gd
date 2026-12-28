extends Node
## Autoload "PlayerSession": o que precisa sobreviver à troca de mapa. Itens e missões têm autoloads próprios.

const MAPS := {
	"valen_bastion": "res://scenes/world/valen_bastion.tscn",
	"sylvara_canopy": "res://scenes/world/sylvara_canopy.tscn",
	"frostspire_citadel": "res://scenes/world/frostspire_citadel.tscn",
	"crypt_of_embers": "res://scenes/dungeons/crypt_of_embers.tscn",
	"lost_tower": "res://scenes/dungeons/lost_tower.tscn",
	"tomorrow_ruins": "res://scenes/world/tomorrow_ruins.tscn",
	"ysmerel_realm": "res://scenes/world/ysmerel_realm.tscn",
	"ithravel_castle": "res://scenes/dungeons/ithravel_castle.tscn",
}

## Mapas com vila, para onde o retorno leva; "HOME" vale quando nenhum portal de vila está aberto.
const TOWNS: PackedStringArray = ["valen_bastion", "sylvara_canopy", "frostspire_citadel", "tomorrow_ruins", "ysmerel_realm"]
const HOME := "valen_bastion"

const DEFAULT_CLASS := "blade_vanguard"
## Teclas 1 a 7, na ordem dos espaços da barra.
const SLOT_ACTIONS: PackedStringArray = ["skill_1", "skill_2", "skill_3", "skill_4", "skill_5", "skill_6", "skill_7"]

signal hotbar_changed

## Nome escolhido na criação; vazio mostra a classe.
var hero_name := ""
## O que há em cada espaço da barra: id de habilidade, "potion" ou vazio.
var hotbar: Array[String] = []

## Classe escolhida no começo da partida.
var class_id := DEFAULT_CLASS
var level := 1
var experience := 0
## Vida ao sair do mapa anterior, de 0 a 1.
var health_ratio := 1.0
## Segundos que ainda restam da bênção de um NPC.
var blessing_left := 0.0
## Mapa de onde o jogador vem; vazio no começo do jogo.
var came_from := ""
## Baús e relíquias já recolhidos nesta partida, para não renderem de novo a cada visita.
var opened: Array[String] = []
## Missão que o movimento automático continua a seguir no próximo mapa.
var guided_quest := ""
## Evento do mapa -> instante, em Time.get_ticks_msec(), em que ele volta a aceitar desafio. Não é salvo.
var event_rest: Dictionary[String, int] = {}
## Visita aos ecos em andamento: {"good", "bad", "level", "map"}, ou vazio. Não é salva.
var echo := {}
## Masmorra -> as três visitas à escolha.
var echo_offers := {}
## Linhas do chat, [tipo, texto]: passam de um mapa para o outro, mas não são salvas.
var chat: Array[Array] = []


func reset(new_class := DEFAULT_CLASS) -> void:
	class_id = new_class
	hero_name = ""
	hotbar.clear()
	level = 1
	experience = 0
	health_ratio = 1.0
	blessing_left = 0.0
	came_from = ""
	opened.clear()
	guided_quest = ""
	event_rest.clear()
	echo = {}
	echo_offers.clear()
	chat.clear()
	HeroProgress.reset()


func can_travel_to(map_id: String) -> bool:
	return MAPS.has(map_id)


## Alguns portais só abrem depois de uma missão e em um nível ("needs_quest" e "needs_level" em maps.json).
func is_portal_open(portal: Dictionary) -> bool:
	return can_travel_to(portal["to_map"]) and level >= int(portal.get("needs_level", 0)) and (not portal.has("needs_quest") or portal["needs_quest"] in QuestLog.completed)


## Primeiro portal do caminho entre dois mapas, passando só por mapas já prontos.
func next_map(from_map: String, to_map: String) -> String:
	var first: Dictionary[String, String] = {from_map: ""}
	var queue: Array[String] = [from_map]
	while not queue.is_empty():
		var current: String = queue.pop_front()
		for portal: Dictionary in GameDatabase.get_map_by_id(current)["portals"]:
			var next: String = portal["to_map"]
			if is_portal_open(portal) and not first.has(next):
				first[next] = next if current == from_map else first[current]
				queue.append(next)
	return first.get(to_map, "")


func travel(from_map: String, to_map: String) -> void:
	came_from = from_map
	# Sair da masmorra encerra a visita aos ecos.
	if from_map != to_map:
		echo = {}
	LoadingScreen.travel(get_tree(), MAPS[to_map], GameDatabase.get_map_by_id(to_map)["name"] if echo.is_empty() else GameDatabase.echoes["places"][to_map]["name"])


## Volta a uma cidade sem passar por portal: o herói aparece na praça.
func recall(from_map: String, to_map: String) -> void:
	guided_quest = ""
	travel(from_map, to_map)
	came_from = ""


func display_name() -> String:
	return hero_name if hero_name != "" else GameDatabase.get_class_by_id(class_id)["name"]


## Monta a barra padrão quando ela está vazia e tira o que não é da classe.
func check_hotbar(skills: Array[Dictionary]) -> void:
	# Partidas de antes da quarta skill tinham seis espaços: a nova entra na tecla 4, e o que vinha depois anda um.
	if hotbar.size() == SLOT_ACTIONS.size() - 1 and skills.size() > 3:
		hotbar.insert(3, skills[3]["id"])
	if hotbar.size() != SLOT_ACTIONS.size():
		hotbar.assign(skills.map(func(skill: Dictionary) -> String: return skill["id"]) + ["potion"])
		while hotbar.size() < SLOT_ACTIONS.size():
			hotbar.append("")
	for i in hotbar.size():
		if hotbar[i] != "potion" and not skills.any(func(skill: Dictionary) -> bool: return skill["id"] == hotbar[i]):
			hotbar[i] = ""


## Põe uma ação em um espaço. Se ela já estava na barra, os dois espaços trocam de conteúdo.
func assign_slot(slot: int, action: String) -> void:
	var old := hotbar.find(action) if action != "" else -1
	if old >= 0:
		hotbar[old] = hotbar[slot]
	hotbar[slot] = action
	hotbar_changed.emit()
