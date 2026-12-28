class_name Signpost
extends Node3D
## Placa de direção: tábua larga, inclinada para a câmera.
## A câmera do jogo não gira, então a placa pode ficar sempre de frente para ela.

## Letra com 1,5 vez o tamanho das placas antigas (0,168 m).
const LETTERS := 0.0084
## Perto do tamanho em que aparece na tela: maior que isso, a redução falha os traços finos.
const FONT := 30
const TILT := deg_to_rad(-34.0)
const BOARD_AT := Vector3(0.0, 2.05, 0.16)
const BOARD_HEIGHT := 0.5
const MARGIN := 0.22

@export var text := ""


func _ready() -> void:
	global_rotation = Vector3.ZERO
	var font := ThemeDB.get_project_theme().default_font if ThemeDB.get_project_theme() != null else ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT).x * LETTERS + MARGIN * 2.0
	var post := MeshKit.begin()
	MeshKit.box(post, Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 0)), Vector3(0.17, 2.3, 0.17))
	MeshKit.instance(self, post, Surface.wood(Color("#5a3a2c")))
	var board := Node3D.new()
	board.name = "Board"
	board.position = BOARD_AT
	board.rotation.x = TILT
	add_child(board)
	var frame := MeshKit.begin()
	MeshKit.box(frame, Transform3D.IDENTITY, Vector3(width + 0.09, BOARD_HEIGHT + 0.09, 0.08))
	MeshKit.instance(board, frame, Surface.metal(Steampunk.BRASS))
	var plank := MeshKit.begin()
	MeshKit.box(plank, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.03)), Vector3(width, BOARD_HEIGHT, 0.08))
	MeshKit.instance(board, plank, Surface.wood(Color("#33202a")))
	var label := Label3D.new()
	label.name = "Text"
	label.text = text
	label.font_size = FONT
	label.outline_size = 3
	label.pixel_size = LETTERS
	label.modulate = Color("#fff1cf")
	label.position.z = 0.09
	board.add_child(label)
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = 60.0
	label.visibility_range_end = 45.0
