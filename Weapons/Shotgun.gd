extends Gun

@export var quantity: int = 5
@export var spread: float = 10.0

func fire(towards: Vector3) -> void:
	var forward = (towards - muzzle.global_position).normalized()
	
	for i in range(quantity):
		var dir = get_spread_vector(forward, spread)
		
		var p = projectile.instantiate()
		get_tree().current_scene.add_child(p)
		p.global_transform = muzzle.global_transform
		p.velocity = dir * projectile_speed + velocity
		p.gravity_vector = -get_parent().character.global_transform.basis.y
		p.knockback_direction = -muzzle.global_basis.z

func get_spread_vector(forward: Vector3, max_angle_deg: float) -> Vector3:
	var arbitrary = Vector3.UP if abs(forward.dot(Vector3.FORWARD)) > 0.99 else Vector3.FORWARD
	var perp = forward.cross(arbitrary).normalized()
	var random_perp = perp.rotated(forward, randf() * TAU)
	var spread_angle = acos(randf_range(cos(deg_to_rad(max_angle_deg)), 1.0))
	return forward.rotated(random_perp, spread_angle)
