extends HumanoidVisual
## Goblin Saqueador: o "Puglin" do Bestiary, do Quaternius, com uma picareta.


func _ready() -> void:
	super()
	var pickaxe: Node3D = load("res://assets/environment/props/pickaxe_bronze.gltf").instantiate()
	pickaxe.scale = Vector3.ONE * 0.6
	WeaponGrip.equip(character, pickaxe)
