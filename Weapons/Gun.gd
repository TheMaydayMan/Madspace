extends MeshInstance3D
class_name Gun

@export var projectile: PackedScene
@export var projectile_speed: float = 10.0
@export var muzzle: Node3D

func fire() -> void:
	var p = projectile.instantiate()
	get_tree().current_scene.add_child(p)
	p.global_transform = muzzle.global_transform
	p.global_position = muzzle.global_position
	p.linear_velocity = -muzzle.global_transform.basis.z * projectile_speed
	p.gravity_vector = -muzzle.global_transform.basis.y
