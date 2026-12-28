class_name HourShopPanel
extends MenuPanel
## Balcão de trocas: o Otto recebe Fragmentos de Hora ("hour_shop"), e a Savra, Gotas do Orvalho ("dew_shop").

## Loja -> [moeda, título, nome da moeda, medida no botão, de onde ela vem].
const SHOPS := {
	"hour_shop": ["mat_hour_shard", "Trocas do Otto", "Fragmentos de Hora", "fragmentos",
		"Os fragmentos vêm dos faróis, do Sineiro das Três Horas, dos Ponteiros e das missões daqui. As peças são sempre da sua classe."],
	"dew_shop": ["mat_dew_drop", "Tear da Savra", "Gotas do Orvalho", "gotas",
		"As gotas vêm dos inimigos de Ysmerel e de Ithravel, dos chefes, dos passatempos e das missões daqui. As peças são sempre da sua classe."],
}
const WIDTH := 560.0

var shop := "hour_shop"
var buttons: Dictionary[String, Button] = {}

var _have: Label
var _list: VBoxContainer


func open() -> void:
	_title.text = SHOPS[shop][1]
	_frame.emblem = "gold"
	_refresh()
	_show_menu()


func _build() -> void:
	_have = ItemIcon.labeled(_content, SHOPS[shop][0], "", UiStyle.GOLD, 17)
	_list = UiStyle.column(_content, 6)
	var note := UiStyle.label(_content, SHOPS[shop][4], UiStyle.DIM, 14, true)
	note.custom_minimum_size.x = WIDTH


func _refresh() -> void:
	var coins := Inventory.material_count(SHOPS[shop][0])
	_have.text = "%s: %d" % [SHOPS[shop][2], coins]
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	buttons.clear()
	for offer: Dictionary in GameDatabase.economy[shop]:
		var row := UiStyle.row(_list, 10)
		row.custom_minimum_size.x = WIDTH
		# A foto de um dos itens que a troca pode dar.
		var icon: String = offer["target"] if offer["kind"] in ["material", "mount"] else LootTable.offer_items(offer).back()["id"]
		var words := ItemIcon.labeled(row, icon, offer["name"], UiStyle.TEXT, 16)
		words.custom_minimum_size.x = 330.0
		(words.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var button := UiStyle.button(row, "Já é seu" if _is_owned(offer) else "%d %s" % [offer["cost"], SHOPS[shop][3]], trade.bind(offer))
		button.custom_minimum_size.x = 150.0
		button.disabled = coins < int(offer["cost"]) or _is_owned(offer)
		buttons[offer["id"]] = button


func _is_owned(offer: Dictionary) -> bool:
	return offer["kind"] == "mount" and offer["target"] in Inventory.mounts


func trade(offer: Dictionary) -> bool:
	var coin: String = SHOPS[shop][0]
	if Inventory.material_count(coin) < int(offer["cost"]) or _is_owned(offer):
		return false
	if offer["kind"] == "mount":
		Inventory.spend_material(coin, int(offer["cost"]))
		Inventory.add_mount(offer["target"])
		Sfx.play_ui("crystal", self, -10.0)
		_refresh()
		return true
	var drop := LootTable.offer_drop(offer)
	if drop.is_empty():
		return false
	Inventory.spend_material(coin, int(offer["cost"]))
	Inventory.add_drop(drop)
	Sfx.play_ui("crystal", self, -10.0)
	_refresh()
	return true
