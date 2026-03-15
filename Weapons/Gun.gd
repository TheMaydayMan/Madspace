extends MeshInstance3D
class_name Gun

@export var muzzle: Node3D
@export var projectile: PackedScene

@export var damage: float = 10.0
@export var knockback: float = 5.0

@export var projectile_speed: float = 25.0
@export var projectile_quantity: int = 1
@export var projectile_spread: float = 0.0

@onready var hand: Hand = get_parent()

var velocity = Vector3.ZERO
var last_pos = Vector3.ZERO

func _physics_process(delta: float) -> void:
	velocity = (global_position - last_pos) / delta
	last_pos = global_position

func fire(towards: Vector3) -> void:
	var shot_vector = (towards - muzzle.global_position).normalized()
	
	for i in range(projectile_quantity):
		var dir = get_spread_vector(shot_vector, projectile_spread)
		spawn_bullet(dir * projectile_speed + velocity, damage, knockback)


func spawn_bullet(vel, dmg, kb) -> void:
	var p: Bullet = projectile.instantiate()
	get_tree().current_scene.add_child(p)
	
	p.global_transform = muzzle.global_transform
	p.velocity = vel
	p.gravity_vector = -hand.character.global_transform.basis.y
	
	p.attacker = hand.character
	p.damage = dmg
	p.knockback = kb
	p.knockback_direction = -muzzle.global_basis.z

func get_spread_vector(forward: Vector3, max_angle_deg: float) -> Vector3:
	var arbitrary = Vector3.UP if abs(forward.dot(Vector3.FORWARD)) > 0.99 else Vector3.FORWARD
	var perp = forward.cross(arbitrary).normalized()
	var random_perp = perp.rotated(forward, randf() * TAU)
	var spread_angle = acos(randf_range(cos(deg_to_rad(max_angle_deg)), 1.0))
	return forward.rotated(random_perp, spread_angle)
