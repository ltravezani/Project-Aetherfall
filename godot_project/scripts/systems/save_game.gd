extends Node
## Autoload "SaveGame": guarda a partida em user://partida.save.
## Salva sozinho a cada minuto, ao trocar de mapa, em avanços de missão e ao fechar a janela.
## Há um arquivo por personagem: o primeiro é "path" e os outros levam um número no nome.
## Só fica ativo quando a partida começa pelo título: rodar um mapa direto pelo editor ou pelos testes não grava nada.

signal saved

const VERSION := 1
const INTERVAL := 60.0
## Quantos personagens cabem.
const SLOTS := 4

var path := "user://partida.save"
var active := false
## Personagem em uso.
var slot := 0

var _elapsed := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	QuestLog.quest_accepted.connect(func(_quest: Dictionary) -> void: save.call_deferred())
	QuestLog.quest_completed.connect(func(_quest: Dictionary) -> void: save.call_deferred())


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= INTERVAL:
		save()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()


func slot_path(index: int) -> String:
	return path if index == 0 else "%s_%d.%s" % [path.get_basename(), index + 1, path.get_extension()]


func has_save() -> bool:
	return latest_slot() >= 0


## Personagem jogado por último, ou -1.
func latest_slot() -> int:
	var latest := -1
	for i in SLOTS:
		if not read_slot(i).is_empty() and (latest < 0 or FileAccess.get_modified_time(slot_path(i)) > FileAccess.get_modified_time(slot_path(latest))):
			latest = i
	return latest


## Primeiro lugar sem arquivo nenhum, ou -1. Um arquivo estragado também conta como ocupado.
func free_slot() -> int:
	for i in SLOTS:
		if not FileAccess.file_exists(slot_path(i)):
			return i
	return -1


func delete_slot(index: int) -> void:
	DirAccess.remove_absolute(slot_path(index))


## Frase curta sobre um personagem guardado, para o título.
func summary(index := -1) -> String:
	var data := read_slot(index if index >= 0 else latest_slot())
	if data.is_empty():
		return ""
	var who: String = data.get("hero_name", "")
	return (who + ", " if who != "" else "") + "%s, nível %d, %s" % [GameDatabase.get_class_by_id(data.get("class_id", PlayerSession.DEFAULT_CLASS))["name"], data["level"], GameDatabase.get_map_by_id(data["map_id"])["name"]]


func save() -> bool:
	_elapsed = 0.0
	# Sem citar a classe GameMap: isso prenderia as cenas dos mapas na memória até o fim do programa.
	var world := get_tree().current_scene
	if not active or world == null or not world.is_node_ready() or not world.is_in_group("maps"):
		return false
	world.player.combat.store_progress()
	var data := {
		"version": VERSION, "map_id": world.map_id,
		"class_id": PlayerSession.class_id, "level": PlayerSession.level, "experience": PlayerSession.experience,
		"hero_name": PlayerSession.hero_name, "hotbar": PlayerSession.hotbar, "stash": Inventory.stash,
		"health_ratio": PlayerSession.health_ratio, "opened": PlayerSession.opened,
		"gold": Inventory.gold, "potions": Inventory.potions, "potion_belt": Inventory.kills_for_potion, "items": Inventory.items,
		"equipped": Inventory.equipped, "gear_places": Inventory.PLACES.size(), "materials": Inventory.materials,
		"looks": Inventory.looks, "outfit": Inventory.outfit, "shown": Inventory.shown(),
		"mounts": Inventory.mounts, "mount": Inventory.mount,
		"progress": QuestLog.progress, "completed": QuestLog.completed,
		"hero_progress": HeroProgress.to_data(),
	}
	# Grava ao lado e troca no fim: uma queda de energia no meio não estraga a partida anterior.
	var file := FileAccess.open(slot_path(slot) + ".novo", FileAccess.WRITE)
	if file == null:
		push_error("Não foi possível salvar: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_var(data)
	file.close()
	if DirAccess.rename_absolute(slot_path(slot) + ".novo", slot_path(slot)) != OK:
		return false
	saved.emit()
	return true


func new_game(class_id := PlayerSession.DEFAULT_CLASS, hero_name := "", index := 0) -> void:
	slot = index
	PlayerSession.reset(class_id)
	PlayerSession.hero_name = hero_name
	Inventory.reset()
	QuestLog.reset()
	active = true
	PlayerSession.travel("", "valen_bastion")


## Volta ao mapa da última gravação do personagem, no ponto seguro dele. Sem índice, usa o mais recente.
func continue_game(index := -1) -> bool:
	if index < 0:
		index = latest_slot()
	var data := read_slot(index)
	if data.is_empty():
		return false
	# Partidas de antes da escolha de classe são da Vanguarda.
	PlayerSession.reset(data.get("class_id", PlayerSession.DEFAULT_CLASS))
	slot = index
	PlayerSession.hero_name = data.get("hero_name", "")
	PlayerSession.hotbar.assign(data.get("hotbar", []))
	PlayerSession.level = data["level"]
	PlayerSession.experience = data["experience"]
	PlayerSession.health_ratio = data["health_ratio"]
	PlayerSession.opened.assign(data["opened"])
	Inventory.gold = data["gold"]
	Inventory.potions = data["potions"]
	Inventory.kills_for_potion = data.get("potion_belt", 0)
	if not data.has("potion_belt"):
		Inventory.trade_old_potions()
	Inventory.items.assign(data["items"])
	Inventory.stash.assign(data.get("stash", []))
	Inventory.equipped.assign(data["equipped"])
	if not data.has("gear_places"):
		Inventory.complete_old_armor()
	Inventory.materials.assign(data["materials"])
	Inventory.looks.assign(data.get("looks", []))
	Inventory.outfit.assign(data.get("outfit", {}))
	Inventory.mounts.assign(data.get("mounts", []))
	Inventory.mount = data.get("mount", "")
	QuestLog.progress.assign(data["progress"])
	QuestLog.completed.assign(data["completed"])
	HeroProgress.from_data(data.get("hero_progress", {}))
	active = true
	PlayerSession.travel("", data["map_id"])
	return true


## Dicionário vazio se não houver partida ou se o arquivo estiver estragado ou for de outra versão.
func read_slot(index: int) -> Dictionary:
	if index < 0 or not FileAccess.file_exists(slot_path(index)):
		return {}
	var file := FileAccess.open(slot_path(index), FileAccess.READ)
	if file == null or file.get_length() < 8:
		return {}
	# O arquivo começa com o tamanho do que vem depois; se não bater, está incompleto.
	var expected := file.get_32()
	if expected != file.get_length() - 4:
		return {}
	file.seek(0)
	var data: Variant = file.get_var()
	if data is not Dictionary or data.get("version") != VERSION or not PlayerSession.can_travel_to(data.get("map_id", "")):
		return {}
	return data
