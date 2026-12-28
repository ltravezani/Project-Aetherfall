class_name StoryPanel
extends MenuPanel
## Páginas da história entre um capítulo e outro. Aparece uma vez, depois da entrega da missão que as traz.

const SIZE := Vector2(640, 250)

var _pages: Array = []
var _page := 0
var _text: Label
var _count: Label
var _next: Button


func _build() -> void:
	_frame.emblem = "journal"
	var motes := TitleMotes.new()
	add_child(motes)
	move_child(motes, 1)
	_text = UiStyle.label(_content, "", UiStyle.TEXT, 19, true)
	_text.custom_minimum_size = SIZE
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var row := UiStyle.row(_content)
	_count = UiStyle.label(row, "", UiStyle.DIM, 14)
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next = UiStyle.icon_button(row, "play", "Continuar", advance)


## "story" vem da missão, em quests.json: {title, pages}.
func tell(story: Dictionary) -> void:
	_title.text = story["title"]
	_pages = story["pages"]
	_page = 0
	_show_page()
	_show_menu()
	_next.grab_focus()
	Sfx.play_ui("bell", self, -10.0)


func advance() -> void:
	_page += 1
	if _page >= _pages.size():
		close()
	else:
		_show_page()


func _show_page() -> void:
	_text.text = _pages[_page]
	_count.text = "%d de %d" % [_page + 1, _pages.size()]
	_text.modulate.a = 0.0
	create_tween().tween_property(_text, "modulate:a", 1.0, 0.5)
