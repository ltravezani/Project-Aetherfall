class_name MoonSlabs
extends Node3D
## Ponte das Lajes: placas de luar que somem e voltam em onda, da entrada para o fundo. Quem entra no ritmo atravessa
## sem parar; quem pisa em uma placa apagada cai, perde um pouco da vida e volta ao último chão firme.

const ROW := 4.0
const COLUMNS := 3
const WIDTH := 4.0
const CYCLE := 5.2
const OFF_TIME := 2.0
const WARNING := 0.8
## Segundos de atraso entre uma fileira e a seguinte: o passo de quem corre.
const STRIDE := 0.62
## Parte da vida perdida na queda.
const HURT := 0.1
const FALL_TIME := 0.75
const EDGE := 0.35
const LIGHT := Color("#a9c4ff")

var rows := 8
## Fileiras de pedra, que nunca somem.
var firm: Array[int] = [4]
var player: Player
var falls := 0

## A onda corre no sentido de quem atravessa: para o norte (1) ou de volta para o sul (-1).
var heading := 1

var _time := 0.0
var _slabs: Array[MeshInstance3D] = []
var _safe := Vector3.ZERO
var _is_falling := false


## "at": meio da borda de onde o herói vem. As fileiras seguem para o norte.
static func create(at: Vector3, hero: Player) -> MoonSlabs:
	var slabs := MoonSlabs.new()
	slabs.position = at
	slabs.player = hero
	return slabs


func _ready() -> void:
	_safe = global_position + Vector3(0, 0, 2.0)
	var rim := MeshKit.begin()
	var body := MeshKit.begin()
	MeshKit.box(body, Transform3D(Basis.IDENTITY, Vector3(0, -0.14, 0)), Vector3(WIDTH - 0.3, 0.24, ROW - 0.3))
	for i in 4:
		var turn := Basis(Vector3.UP, i * PI / 2.0)
		MeshKit.box(rim, Transform3D(turn, turn * Vector3(0, -0.1, ROW / 2.0 - 0.14)), Vector3(ROW - 0.1, 0.32, 0.14))
		MeshKit.crystal(rim, turn * Vector3(ROW / 2.0 - 0.2, -0.2, ROW / 2.0 - 0.2), Vector3.DOWN, 0.9, 0.2, Color.WHITE)
	MeshKit.plate(rim, ElfKit.crescent(0.8, 0.7), 0.05, 0.01, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.0, 0)))
	var body_mesh := body.commit()
	var rim_mesh := rim.commit()
	for row in rows:
		for column in COLUMNS:
			var slab := MeshInstance3D.new()
			slab.mesh = body_mesh
			slab.position = _center_of(row, column)
			slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var edge := MeshInstance3D.new()
			edge.mesh = rim_mesh
			edge.material_override = ElfKit.silver()
			edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if row in firm:
				slab.material_override = ElfKit.stone(true)
			else:
				var look := StandardMaterial3D.new()
				look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				look.albedo_color = LIGHT
				slab.material_override = look
			slab.add_child(edge)
			add_child(slab)
			_slabs.append(slab)


func _center_of(row: int, column: int) -> Vector3:
	return Vector3((column - 1) * WIDTH, 0.0, -(row + 0.5) * ROW)


## Quanto falta para a placa sumir; negativo enquanto está apagada.
func time_left(row: int, column: int) -> float:
	if row in firm:
		return INF
	return CYCLE - OFF_TIME - fposmod(_time - _delay_of(row, column), CYCLE)


func _delay_of(row: int, column: int) -> float:
	return (row if heading > 0 else rows - 1 - row) * STRIDE + column * CYCLE / COLUMNS


## Vira a onda e acende agora a próxima fileira do meio, para ninguém pisar em uma placa que acabou de mudar.
func _turn(to: int, next_row: int) -> void:
	if heading == to:
		return
	heading = to
	_time = _delay_of(next_row, COLUMNS / 2)


func is_over(point: Vector2) -> bool:
	return absf(point.x - global_position.x) < WIDTH * COLUMNS / 2.0 and point.y < global_position.z and point.y > global_position.z - rows * ROW


func _cell(point: Vector2) -> Vector2i:
	return Vector2i(clampi(floori((point.x - global_position.x) / WIDTH + COLUMNS / 2.0), 0, COLUMNS - 1), clampi(floori((global_position.z - point.y) / ROW), 0, rows - 1))


## Há placa acesa debaixo deste ponto, com uma folga nas bordas.
func holds(point: Vector2) -> bool:
	for way: Vector2 in [Vector2.ZERO, Vector2(EDGE, 0), Vector2(-EDGE, 0), Vector2(0, EDGE), Vector2(0, -EDGE)]:
		if not is_over(point + way):
			return true
		var cell := _cell(point + way)
		if time_left(cell.y, cell.x) > 0.0:
			return true
	return false


## Para a caminhada automática: a próxima placa ainda dura o bastante?
func may_step(here: Vector2, ahead: Vector2) -> bool:
	if not is_over(ahead):
		return true
	var next := _cell(ahead)
	if is_over(here) and _cell(here) == next:
		return true
	return time_left(next.y, next.x) > 1.2


func _physics_process(delta: float) -> void:
	_time += delta
	for i in _slabs.size():
		var row := i / COLUMNS
		if row in firm:
			continue
		var slab := _slabs[i]
		var left := time_left(row, i % COLUMNS)
		var look: StandardMaterial3D = slab.material_override
		var shown := 0.62
		if left <= 0.0:
			shown = 0.0
		elif left < WARNING:
			shown = 0.2 + 0.4 * absf(sin(left * 14.0))
		look.albedo_color.a = move_toward(look.albedo_color.a, shown, delta * 5.0)
		slab.position.y = move_toward(slab.position.y, 0.0 if left > 0.0 else -1.1, delta * 6.0)
		slab.visible = look.albedo_color.a > 0.03
	if player == null or _is_falling or player.health.is_dead():
		return
	var here := Vector2(player.global_position.x, player.global_position.z)
	if not is_over(here):
		_turn(1 if here.y > global_position.z - rows * ROW / 2.0 else -1, 0 if here.y > global_position.z - rows * ROW / 2.0 else rows - 1)
		if absf(here.y - global_position.z + rows * ROW / 2.0) < rows * ROW / 2.0 + 6.0:
			_safe = player.global_position
	elif not player.is_leaping() and player.global_position.y < 0.4:
		var row := _cell(here).y
		if row in firm:
			if absf(player.velocity.z) > 1.0:
				_turn(1 if player.velocity.z < 0.0 else -1, row + (1 if player.velocity.z < 0.0 else -1))
			_safe = Vector3(player.global_position.x, 0.1, player.global_position.z)
		elif not holds(here):
			_fall()


func _fall() -> void:
	_is_falling = true
	falls += 1
	player.dismount()
	player.input_enabled = false
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	Sfx.play("dash", player, -4.0)
	var tween := create_tween()
	tween.tween_property(player, "global_position:y", -9.0, FALL_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(_return)


func _return() -> void:
	_is_falling = false
	player.global_position = _safe + Vector3.UP * 0.1
	player.reset_physics_interpolation()
	player.set_physics_process(true)
	player.input_enabled = true
	player.camera_rig.snap()
	player.protect(1.0)
	# A queda nunca mata: tira uma parte da vida, sem contar a defesa.
	var loss := minf(player.health.maximum * HURT, player.health.current - 1.0)
	if loss > 0.0:
		player.health.take_damage(loss * (100.0 + player.health.defense) / 100.0)
	Vfx.shockwave(self, player.global_position, 2.0, Color(LIGHT, 0.8), 0.4)
	Vfx.floating_text(self, player.global_position + Vector3.UP * 2.4, "A placa sumiu!", LIGHT, 1.1)
