class_name CameraRig
extends Node3D
## Câmera ARPG inclinada: segue o nó pai com suavização e aproxima com a roda do mouse.

@export var follow_speed := 10.0
@export var height_offset := 1.2
@export_range(38.0, 45.0) var pitch_degrees := 42.0
@export var min_distance := 6.0
@export var max_distance := 20.0
@export var zoom_step := 1.5

var target_distance := 13.0

var _shake := 0.0

@onready var _target: Node3D = get_parent()
@onready var _arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D


func _ready() -> void:
	top_level = true
	global_position = _target.global_position + Vector3.UP * height_offset
	_arm.rotation_degrees.x = -pitch_degrees
	_arm.spring_length = target_distance
	if _target is CollisionObject3D:
		_arm.add_excluded_object(_target.get_rid())
	reset_physics_interpolation()


## Tremida curta para golpes fortes, em metros.
func shake(amount: float) -> void:
	if GraphicsQuality.options["shake"]:
		_shake = maxf(_shake, amount)


## Vai direto ao jogador, sem suavizar (depois de um teleporte).
func snap() -> void:
	global_position = _target.global_position + Vector3.UP * height_offset
	reset_physics_interpolation()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("zoom_in"):
		zoom(-zoom_step)
	elif event.is_action_pressed("zoom_out"):
		zoom(zoom_step)


func _physics_process(delta: float) -> void:
	var weight := 1.0 - exp(-follow_speed * delta)
	var goal := _target.global_position + Vector3.UP * height_offset
	global_position = global_position.lerp(goal, weight)
	_arm.spring_length = lerpf(_arm.spring_length, target_distance, weight)
	_shake = move_toward(_shake, 0.0, delta * 1.4)
	camera.h_offset = randf_range(-1.0, 1.0) * _shake
	camera.v_offset = randf_range(-1.0, 1.0) * _shake


func zoom(amount: float) -> void:
	target_distance = clampf(target_distance + amount, min_distance, max_distance)
