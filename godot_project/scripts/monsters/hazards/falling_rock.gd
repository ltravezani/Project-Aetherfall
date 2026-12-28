class_name FallingRock
extends MeshInstance3D
## Pedra que cai do alto e se parte no chão. Só o desenho: quem fere é o golpe avisado embaixo dela.

const HEIGHT := 15.0


static func drop(at: Node3D, point: Vector3, delay: float) -> void:
	var shelf := MeshKit.shelf("falling_rock")
	if shelf.is_empty():
		var tool := MeshKit.begin()
		MeshKit.lathe(tool, [Vector2(0.0, -0.8), Vector2(0.55, -0.55), Vector2(0.75, 0.1), Vector2(0.4, 0.75), Vector2(0.0, 0.9)], 6)
		shelf["rock"] = tool.commit()
	var rock := FallingRock.new()
	rock.mesh = shelf["rock"]
	rock.material_override = Surface.stone(Color("#8a83a0"))
	at.get_parent().add_child(rock)
	rock.global_position = point + Vector3.UP * HEIGHT
	rock.rotation = Vector3(randf(), randf(), randf()) * TAU
	rock.hide()
	var tween := rock.create_tween()
	tween.tween_interval(maxf(0.0, delay - 0.42))
	tween.tween_callback(rock.show)
	tween.tween_property(rock, "global_position", point + Vector3.UP * 0.3, 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(rock, "rotation", rock.rotation + Vector3(3, 2, 1), 0.42)
	tween.tween_callback(func() -> void:
		SkillFx.dust_ring(rock, point, 2.0, 12)
		rock.queue_free())
