extends Node3D
## Obelisco Etéreo da praça central: o anel gira e o cristal flutua.

@onready var _ring: Node3D = $Ring
@onready var _crystal: Node3D = $Crystal
@onready var _crystal_height := _crystal.position.y


func _process(delta: float) -> void:
	_ring.rotate_y(delta * 0.5)
	_crystal.rotate_y(-delta * 0.8)
	_crystal.position.y = _crystal_height + sin(Time.get_ticks_msec() * 0.0015) * 0.15
