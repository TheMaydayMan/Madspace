extends MeshInstance3D
class_name Gun
## TODO: Improve state and animation handling
# Hand knows character, gun knows hand, damage areas are told character for exclusion

@export var muzzle: Node3D
@export var projectile: PackedScene
@export var animation_player: AnimationPlayer

@export var damage: float = 10.0
@export var knockback: float = 5.0

@export var projectile_speed: float = 25.0
@export var projectile_quantity: int = 1
@export var projectile_spread: float = 0.0
@export var projectile_lifetime: float = 1.0

@export var cooldown_time: float = 0.0
@export var max_ammo: int = 0
@export var reload_time: float = 0.0

@onready var hand: Hand = get_parent()

enum {idle, firing, cooldown, reloading, melee}
var state = idle
var cooldown_timer = 0.0
var reload_timer = 0.0
@onready var ammo_remaining = max_ammo

var velocity = Vector3.ZERO
var last_pos = Vector3.ZERO

func _physics_process(delta: float) -> void:
	# Handle velocity tracking
	velocity = (global_position - last_pos) / delta
	last_pos = global_position

func _process(delta: float) -> void:
	# Handle timers
	cooldown_timer -= delta
	reload_timer -= delta
	
	# Transition out of cooldowns
	if cooldown_timer < 0.0 and state == cooldown:
		state = idle
		if ammo_remaining == 0:
			state = reloading
			reload_timer = reload_time
	elif reload_timer < 0.0 and state == reloading:
		ammo_remaining = max_ammo
		state = idle
	
	# Do animations
	var anim_name = "RESET"
	var anim_speed = 1.0
	if state == cooldown:
		anim_name = "cooldown"
		anim_speed = 1.0 / cooldown_time
	elif state == reloading:
		anim_name = "reloading"
		anim_speed = 1.0 / reload_time
	animation_player.play(anim_name, -1, anim_speed)
	
	# Send info to globals
	if visible and hand.attacker is PlayerController:
		G.misc["ammo"] = ammo_remaining
		G.misc["max_ammo"] = max_ammo

func fire(towards: Vector3) -> void:
	# Transition into firing
	if state != idle: return
	state = firing
	ammo_remaining -= 1
	
	# Perform shot
	var shot_vector = (towards - muzzle.global_position).normalized()
	
	for i in range(projectile_quantity):
		var dir = get_spread_vector(shot_vector, projectile_spread)
		spawn_bullet(dir * projectile_speed + velocity, damage, knockback)
	
	# Transition into cooldown
	state = cooldown
	cooldown_timer = cooldown_time


func spawn_bullet(vel, dmg, kb) -> void:
	var p: DamageArea = projectile.instantiate()
	
	p.global_transform = muzzle.global_transform
	p.velocity = vel
	p.gravity_vector = -hand.global_transform.basis.y
	p.lifetime = projectile_lifetime
	
	p.attacker = hand.attacker
	p.damage = dmg
	p.knockback = kb
	p.knockback_direction = -muzzle.global_basis.z
	
	get_tree().current_scene.add_child(p)

func get_spread_vector(forward: Vector3, max_angle_deg: float) -> Vector3:
	var arbitrary = Vector3.UP if abs(forward.dot(Vector3.FORWARD)) > 0.99 else Vector3.FORWARD
	var perp = forward.cross(arbitrary).normalized()
	var random_perp = perp.rotated(forward, randf() * TAU)
	var spread_angle = acos(randf_range(cos(deg_to_rad(max_angle_deg)), 1.0))
	return forward.rotated(random_perp, spread_angle)
