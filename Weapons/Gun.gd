extends MeshInstance3D
class_name Gun

@export var projectile: PackedScene
@export var projectile_speed: float = 10.0
@export var muzzle: Node3D

var velocity = Vector3.ZERO
var last_pos = Vector3.ZERO

func _physics_process(delta: float) -> void:
	velocity = (global_position - last_pos) / delta
	last_pos = global_position

func fire(towards: Vector3) -> void:
	var p = projectile.instantiate()
	get_tree().current_scene.add_child(p)
	p.global_transform = muzzle.global_transform
	p.velocity = ((towards - muzzle.global_position).normalized() * projectile_speed) + velocity
	p.gravity_vector = -get_parent().character.global_transform.basis.y
	p.knockback_direction = -muzzle.global_basis.z
