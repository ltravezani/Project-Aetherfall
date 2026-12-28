class_name LoadingScreen
extends CanvasLayer
## Tela de viagem: cobre a troca de mapa com o nome do lugar, uma dica e engrenagens girando.
## O arquivo do mapa é lido em outra linha de execução; só a montagem final segura a imagem por um instante.

const TIPS: PackedStringArray = [
	"Alt+1 leva o herói sozinho até a missão.",
	"K abre as habilidades: arraste-as para os espaços da barra.",
	"O baú guarda o que não cabe na mochila, e é o mesmo em todos os mapas.",
	"A esquiva deixa o herói invulnerável por um instante.",
	"Garin refina armas e armaduras em Valen. A partir de +7 elas brilham.",
	"O botão direito equipa um item direto da mochila.",
	"Barris e caixas da Cripta podem ser quebrados.",
	"A bênção aumenta o ataque por três minutos.",
	"X chama a montaria. O Toren, no estábulo de Valen, vende as primeiras.",
	"T leva o herói de volta à cidade mais próxima. Andar, lutar ou levar um golpe interrompe.",
	"No inventário, Ctrl+clique marca vários itens para vender ou desmontar de uma vez.",
	"Atacar ou esquivar desce o herói da montaria.",
	"O orbe da Cripta abre visitas repetidas: escolha um efeito bom e aceite um ruim.",
	"Os eventos do mapa trazem monstros do nível do herói.",
	"Na Torre Perdida, passe junto à parede para escapar dos pêndulos.",
	"Durante a nevasca de Hiberna, fique perto do braseiro aceso.",
]

const PICTURE := preload("res://assets/ui/titulo_aetheria.png")

## Só uma viagem por vez.
static var _current: LoadingScreen

var _path := ""
var _progress := 0.0
var _time := 0.0
var _art: Control
var _reader := Thread.new()


static func travel(tree: SceneTree, path: String, title: String) -> void:
	if is_instance_valid(_current):
		return
	_current = LoadingScreen.new()
	_current._path = path
	_current._build(title)
	tree.root.add_child(_current)


## Fechar o jogo no meio da viagem: a leitura termina antes de a tela sair.
func _exit_tree() -> void:
	if _reader.is_started():
		_reader.wait_to_finish()


func _build(title: String) -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_art = Control.new()
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Nada atrás da tela recebe cliques.
	_art.mouse_filter = Control.MOUSE_FILTER_STOP
	_art.draw.connect(_draw_art)
	add_child(_art)
	var words := VBoxContainer.new()
	words.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	words.grow_horizontal = Control.GROW_DIRECTION_BOTH
	words.offset_top = 70.0
	words.add_theme_constant_override("separation", 26)
	_art.add_child(words)
	UiStyle.label(words, title, UiStyle.GOLD, 34).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tip := UiStyle.label(words, TIPS[randi() % TIPS.size()], UiStyle.TEXT, 17, true)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.custom_minimum_size = Vector2(620.0, 70.0)


func _ready() -> void:
	var tree := get_tree()
	tree.paused = true
	# Garante que a tela apareça antes do trabalho pesado.
	await tree.process_frame
	await tree.process_frame
	# Uma Thread comum, e não load_threaded_request(): ele deixa objetos presos, que viram avisos ao fechar o jogo.
	_reader.start(ResourceLoader.load.bind(_path, "PackedScene"))
	while _reader.is_alive():
		# Sem a conta exata do que falta, a barra se aproxima do ponto em que a montagem começa.
		_progress = lerpf(_progress, 0.7, 0.04)
		await tree.process_frame
	var scene: PackedScene = _reader.wait_to_finish()
	_progress = 0.75
	tree.paused = false
	if scene == null or tree.change_scene_to_packed(scene) != OK:
		push_error("Não foi possível abrir %s" % _path)
		_finish()
		return
	await tree.scene_changed
	_progress = 1.0
	# Os primeiros quadros ainda preparam luzes e materiais.
	for i in 4:
		await tree.process_frame
	_finish()


func _finish() -> void:
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_current = null
	var tween := create_tween()
	tween.tween_property(_art, "modulate:a", 0.0, 0.35)
	tween.tween_callback(queue_free)


## Durante a viagem, nenhuma tecla chega aos menus do mapa que está saindo.
func _input(_event: InputEvent) -> void:
	if _current == self:
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	# Um quadro longo não faz as engrenagens saltarem.
	_time += minf(delta, 0.05)
	_art.queue_redraw()


func _draw_art() -> void:
	var area := _art.size
	var middle := area / 2.0
	_art.draw_rect(Rect2(Vector2.ZERO, area), Color("#0b0718"))
	var picture := PICTURE.get_size()
	var cover := picture * maxf(area.x / picture.x, area.y / picture.y)
	_art.draw_texture_rect(PICTURE, Rect2(middle - cover / 2.0, cover), false, Color(0.34, 0.32, 0.42))
	_art.draw_texture_rect(HotbarSlot.glow_texture(), Rect2(middle - Vector2(area.x * 0.7, area.y * 0.8), Vector2(area.x * 1.4, area.y * 1.6)), false, Color(0.42, 0.12, 0.36, 0.5))
	for spot: Array in [[Vector2(0, -90), 88.0, 18, 1.0, SteamFrame.BRASS], [Vector2(122, -42), 48.0, 10, -1.8, Color("#a63d63")], [Vector2(-119, -132), 48.0, 10, -1.8, Color("#a63d63")]]:
		var at: Vector2 = middle + spot[0]
		var radius: float = spot[1]
		var turn := _time * 0.7 * float(spot[3])
		SteamFrame.gear(_art, at, radius + 3.0, spot[2], SteamFrame.BRASS_DARK, turn)
		SteamFrame.gear(_art, at, radius, spot[2], spot[4], turn)
		_art.draw_circle(at, radius * 0.62, SteamFrame.BRASS_DARK, true, -1.0, true)
		_art.draw_circle(at, radius * 0.58, Color("#120b24"), true, -1.0, true)
		for i in 5:
			_art.draw_line(at, at + Vector2.from_angle(turn + TAU * i / 5.0) * radius * 0.6, spot[4], radius * 0.13, true)
		_art.draw_circle(at, radius * 0.2, spot[4], true, -1.0, true)
	var track := Rect2(middle.x - 210.0, middle.y + 215.0, 420.0, 12.0)
	_art.draw_rect(track, Color("#161030"))
	_art.draw_rect(Rect2(track.position, Vector2(track.size.x * _progress, track.size.y)), Color("#ff7f41"))
	SteamFrame.bevel(_art, track, 2.0)
