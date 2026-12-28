extends Node
## Autoload "Inventory": ouro, frascos de poção, materiais da forja, mochila e equipamentos em uso.

signal changed
## Mudou algo que afeta os atributos do jogador.
signal equipment_changed
signal item_added(description: String, color: Color)

## Os doze lugares do herói.
const PLACES: PackedStringArray = ["weapon", "helmet", "armor", "gloves", "pants", "boots", "ring", "ring2", "pendant", "earrings", "wings", "pet"]
## O cinto tem quatro frascos, que se enchem na vila e voltam a cada tantos monstros derrotados.
const BELT := 4
## Poções que cabem ao todo. As que passam do cinto são compradas ou recolhidas do chão.
const MAX_POTIONS := 20
const KILLS_PER_POTION := 6
## Quanto vale um frasco a mais nas partidas antigas, que guardavam poções sem limite.
const OLD_POTION_VALUE := 40
## Lugares cujo visual aparece no herói e pode ser trocado pelo de uma peça da coleção.
const LOOK_PLACES: PackedStringArray = ["weapon", "helmet", "armor", "gloves", "pants", "boots", "wings"]

var gold := 0
var potions := BELT
## Monstros derrotados desde o último frasco que voltou.
var kills_for_potion := 0
## Mochila. Cada equipamento é {"item_id", "rarity", "name", "level", "affixes"}; "cell" é o quadro onde o jogador o deixou.
var items: Array[Dictionary] = []
## Baú: guarda itens fora da mochila, com o mesmo formato.
var stash: Array[Dictionary] = []
## Lugar do herói ("weapon", "helmet", "ring", "ring2"...) -> equipamento em uso. O que está aqui não está na mochila.
var equipped: Dictionary[String, Dictionary] = {}
var materials: Dictionary[String, int] = {}
## Coleção de aparências: ids das peças já desmontadas.
var looks: Array[String] = []
## Lugar do herói -> peça da coleção cujo visual ele mostra. Os atributos continuam os da peça vestida.
var outfit: Dictionary[String, String] = {}
## Montarias compradas ou ganhas, e a que o herói usa; vazio se ele ainda não tem nenhuma.
var mounts: Array[String] = []
var mount := ""


func _ready() -> void:
	reset()


## Estado de uma partida nova.
func reset() -> void:
	gold = 0
	potions = BELT
	kills_for_potion = 0
	items.clear()
	stash.clear()
	materials.clear()
	equipped.clear()
	looks.clear()
	outfit.clear()
	mounts.clear()
	mount = ""
	equipped["weapon"] = make_item(GameDatabase.get_item_by_id(GameDatabase.get_class_by_id(PlayerSession.class_id)["starting_weapon"]), "normal")


static func make_item(base: Dictionary, rarity: String, affixes: Array[Dictionary] = []) -> Dictionary:
	return {"item_id": base["id"], "rarity": rarity, "name": base["name"], "level": 0, "affixes": affixes}


## Recebe um drop de LootTable.
func add_drop(drop: Dictionary) -> void:
	match drop["kind"]:
		"gold":
			gold += drop["amount"]
		"potion":
			potions = mini(potions + 1, MAX_POTIONS)
		"material":
			materials[drop["material_id"]] = material_count(drop["material_id"]) + int(drop.get("amount", 1))
		"equipment":
			_put(items, make_item(GameDatabase.get_item_by_id(drop["item_id"]), drop["rarity"], drop["affixes"]))
	item_added.emit(drop["name"], drop["color"])
	changed.emit()


func spend_material(id: String, amount: int) -> void:
	materials[id] = maxi(material_count(id) - amount, 0)
	changed.emit()


func use_potion() -> bool:
	if potions <= 0:
		return false
	potions -= 1
	changed.emit()
	return true


func buy_potion(price: int) -> bool:
	if gold < price or potions >= MAX_POTIONS:
		return false
	gold -= price
	potions += 1
	changed.emit()
	return true


## Enche os frascos do cinto. Verdadeiro se faltava algum.
func refill_potions() -> bool:
	if potions >= BELT:
		return false
	potions = BELT
	kills_for_potion = 0
	changed.emit()
	return true


## Monstros derrotados que enchem um frasco.
func kills_per_potion() -> int:
	return KILLS_PER_POTION + int(Echoes.value("potion_kills"))


## Cada monstro derrotado conta para um frasco voltar. Verdadeiro quando ele volta.
func count_kill_for_potion() -> bool:
	if potions >= BELT:
		kills_for_potion = 0
		return false
	kills_for_potion += 1
	if kills_for_potion < kills_per_potion():
		return false
	kills_for_potion = 0
	potions += 1
	changed.emit()
	return true


## Partidas de quando as poções não tinham limite: o que não cabe mais vira ouro.
func trade_old_potions() -> void:
	gold += maxi(potions - MAX_POTIONS, 0) * OLD_POTION_VALUE
	potions = mini(potions, MAX_POTIONS)


func material_count(material_id: String) -> int:
	return materials.get(material_id, 0)


## Tira o item da mochila e o veste; o que estava no lugar volta para a mochila. Sem "place", escolhe o lugar sozinho.
func equip(item: Dictionary, player_level: int, place := "") -> bool:
	var index := _find(item)
	if index < 0 or ItemStats.equip_problem(item, player_level) != "":
		return false
	var slot := place if place != "" and ItemStats.slot_type(place) == slot_of(item) else place_for(item)
	items.remove_at(index)
	if equipped.has(slot):
		equipped[slot]["cell"] = item.get("cell", -1)
		items.insert(index, equipped[slot])
	equipped[slot] = item
	_equipment_updated()
	return true


func unequip(slot: String, cell := -1) -> bool:
	# O pet não vai para a mochila: ele continua acompanhando o jogador.
	if not equipped.has(slot) or slot == "pet":
		return false
	_put(items, equipped[slot], cell)
	equipped.erase(slot)
	_equipment_updated()
	return true


func add_pet(pet: Dictionary) -> void:
	equipped["pet"] = make_item(pet, pet["rarity"])
	item_added.emit(pet["name"], ItemStats.color(equipped["pet"]))
	_equipment_updated()


## Vende um item da mochila e devolve o ouro recebido; zero se ele estiver protegido.
func sell(item: Dictionary) -> int:
	var index := _find(item)
	if index < 0 or item.get("locked", false):
		return 0
	var price := ItemStats.sell_price(item)
	items.remove_at(index)
	gold += price
	changed.emit()
	return price


## Desmonta um item da mochila e devolve quanto pó etéreo saiu.
func dismantle(item: Dictionary) -> int:
	return clear_out([item], true)


## Vende ou desmonta vários itens da mochila de uma vez. Devolve o ouro ou o pó que entrou; os protegidos ficam.
func clear_out(list: Array, as_dust: bool) -> int:
	var total := 0
	for item: Dictionary in list:
		var index := _find(item)
		if index < 0 or item.get("locked", false):
			continue
		total += ItemStats.dust(item) if as_dust else ItemStats.sell_price(item)
		if as_dust:
			keep_look(item)
		items.remove_at(index)
	if as_dust:
		materials["mat_aether_dust"] = material_count("mat_aether_dust") + total
	else:
		gold += total
	if total > 0:
		changed.emit()
	return total


# --- Montarias -------------------------------------------------------------------------------


## Por que o herói não pode comprar a montaria, ou vazio.
func mount_problem(id: String, level: int) -> String:
	var data := Mount.data(id)
	if data["price"] <= 0:
		return "Não está à venda"
	if level < int(data["level"]):
		return "Exige nível %d" % data["level"]
	return "Falta ouro" if gold < int(data["price"]) else ""


func buy_mount(id: String, level: int) -> bool:
	if id in mounts or mount_problem(id, level) != "":
		return false
	gold -= int(Mount.data(id)["price"])
	add_mount(id)
	return true


## A primeira já fica escolhida; as outras, quando o herói pedir.
func add_mount(id: String) -> void:
	if id in mounts:
		return
	mounts.append(id)
	if mount == "":
		mount = id
	item_added.emit("Montaria: %s" % Mount.data(id)["name"], UiStyle.GOLD)
	changed.emit()


func choose_mount(id: String) -> void:
	if id in mounts:
		mount = id
		changed.emit()


# --- Coleção de aparências -------------------------------------------------------------------


## Desmontar uma peça guarda o visual dela. Verdadeiro se ele é novo.
func keep_look(item: Dictionary) -> bool:
	if not slot_of(item) in LOOK_PLACES or item["item_id"] in looks:
		return false
	looks.append(item["item_id"])
	var base := GameDatabase.get_item_by_id(item["item_id"])
	item_added.emit("Aparência guardada: %s" % base["name"], ItemStats.color(item))
	return true


## Peças que a classe do herói pode mostrar em um lugar, conhecidas ou não.
func looks_for(place: String) -> Array[Dictionary]:
	return GameDatabase.equipment.filter(func(base: Dictionary) -> bool:
		return base["slot"] == place and base["class_id"] in ["any", PlayerSession.class_id])


## Troca o visual de um lugar; sem peça, volta ao da que está vestida.
func set_look(place: String, item_id := "") -> void:
	if item_id == "":
		outfit.erase(place)
	elif item_id in looks:
		outfit[place] = item_id
	equipment_changed.emit()


## O equipamento como ele aparece no herói. Lugar sem peça vestida continua vazio.
func shown() -> Dictionary:
	var result := {}
	for place in equipped:
		result[place] = equipped[place]
		if outfit.has(place):
			result[place] = equipped[place].duplicate()
			result[place]["item_id"] = outfit[place]
	return result


## Sobras da mochila até uma raridade: ficam de fora os protegidos, os refinados e os únicos.
func leftovers(top_rank: int) -> Array[Dictionary]:
	return items.filter(func(item: Dictionary) -> bool:
		return LootTable.rarity_rank(item["rarity"]) <= top_rank and int(item["level"]) == 0 and not item.get("locked", false) and ItemStats.unique_of(item).is_empty())


## Protege um item das vendas e desmontes, ou tira a proteção.
func toggle_lock(item: Dictionary) -> void:
	item["locked"] = not item.get("locked", false)
	changed.emit()


## Item em um quadro da mochila ou do baú, ou vazio.
func item_at(list: Array[Dictionary], cell: int) -> Dictionary:
	for item in list:
		if item.get("cell", -1) == cell:
			return item
	return {}


## Leva um item para um quadro da mochila ou do baú; quem estiver nele troca de lugar. Sem quadro, usa o primeiro livre.
func move(item: Dictionary, to: Array[Dictionary], cell := -1) -> bool:
	if is_equipped(item):
		return is_same(to, items) and unequip(place_of(item), cell)
	var from := items if _find(item) >= 0 else stash
	var index := _find(item, from)
	if index < 0:
		return false
	var other := item_at(to, cell) if cell >= 0 else {}
	if is_same(other, item):
		return false
	var old_cell: int = item.get("cell", -1)
	from.remove_at(index)
	if not other.is_empty():
		to.remove_at(_find(other, to))
	_put(to, item, cell)
	if not other.is_empty():
		_put(from, other, old_cell)
	changed.emit()
	return true


## Dá um quadro a quem ainda não tem ou divide o seu com outro.
func arrange(list: Array[Dictionary]) -> void:
	var taken := {}
	var loose: Array[Dictionary] = []
	for item in list:
		var cell: int = item.get("cell", -1)
		if cell < 0 or taken.has(cell):
			loose.append(item)
		else:
			taken[cell] = true
	var next := 0
	for item in loose:
		while taken.has(next):
			next += 1
		item["cell"] = next
		taken[next] = true


## Arruma por tipo, raridade e nível.
func sort(list: Array[Dictionary]) -> void:
	var order := ItemStats.SLOT_NAMES.keys()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _sort_key(a, order) < _sort_key(b, order))
	for i in list.size():
		list[i]["cell"] = i
	changed.emit()


func _sort_key(item: Dictionary, order: Array) -> Array:
	return [order.find(slot_of(item)), -LootTable.rarity_rank(item["rarity"]), -int(GameDatabase.get_item_by_id(item["item_id"])["req_level"]), -int(item["level"]), item["name"]]


func _put(list: Array[Dictionary], item: Dictionary, cell := -1) -> void:
	arrange(list)
	if cell < 0 or not item_at(list, cell).is_empty():
		cell = 0
		while not item_at(list, cell).is_empty():
			cell += 1
	item["cell"] = cell
	list.append(item)


func is_equipped(item: Dictionary) -> bool:
	return equipped.values().any(func(other: Dictionary) -> bool: return is_same(other, item))


## Tipo da peça.
func slot_of(item: Dictionary) -> String:
	return GameDatabase.get_item_by_id(item["item_id"])["slot"]


## Lugar do herói onde o item está vestido, ou vazio.
func place_of(item: Dictionary) -> String:
	for place in equipped:
		if is_same(equipped[place], item):
			return place
	return ""


## Lugar para onde um item da mochila vai: o segundo anel ocupa o espaço vazio antes de trocar o primeiro.
func place_for(item: Dictionary) -> String:
	var slot := slot_of(item)
	var twin: String = ItemStats.TWIN_SLOTS.get(slot, "")
	return twin if twin != "" and equipped.has(slot) and not equipped.has(twin) else slot


## Partidas de antes dos espaços novos: a defesa do peito foi dividida, então quem usava um ganha as outras peças dele.
func complete_old_armor() -> void:
	if not equipped.has("armor"):
		return
	var chest := equipped["armor"]
	var set_id: String = GameDatabase.get_item_by_id(chest["item_id"]).get("set_id", "")
	for piece: Dictionary in GameDatabase.equipment:
		if set_id != "" and piece.get("set_id", "") == set_id and not equipped.has(piece["slot"]):
			var item := make_item(piece, chest["rarity"])
			item["level"] = chest["level"]
			equipped[piece["slot"]] = item


## Avisa que um item mudou, como depois de um refino.
func notify_item_changed(item: Dictionary) -> void:
	if is_equipped(item):
		_equipment_updated()
	else:
		changed.emit()


func _equipment_updated() -> void:
	equipment_changed.emit()
	changed.emit()


## Dois itens podem ter os mesmos valores; aqui importa ser exatamente o mesmo.
func _find(item: Dictionary, list := items) -> int:
	for i in list.size():
		if is_same(list[i], item):
			return i
	return -1
