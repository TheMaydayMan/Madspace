extends CharacterBody3D
class_name TravellerCharacterBody3D

## TravellerCharacterBody3D
# An extension of CharacterBody3D that applies gravity and movement input based on the global transformation of the character.
# Cause movement by setting move_input and calling jump(force).
# Change how movement feels by configuring the available values.
# Use super() at the END of _physics_process().

# Input
var move_input: Vector2 = Vector2.ZERO
var move_speed: float = 5.0
var overspeed: float = 10.0
var control_multiplier: float = 1.0

# Configuration
@export var gravity_scale: float = 1.0
@export var acceleration: float = 10.0
@export var friction: float = 12.0
@export var overspeed_friction: float = 1.0
@export var air_control: float = 0.3
@export var coyote_time: float = 0.1

@export var max_health: float = 100.0
@onready var health = max_health

# Exposed
var horiz_velocity: Vector3:
	get: return (velocity - up_direction * velocity.dot(up_direction))
var horiz_speed: float:
	get: return (velocity - up_direction * velocity.dot(up_direction)).length()

# Internal
@onready var _gravity_strength = ProjectSettings.get_setting("physics/3d/default_gravity")

var _jump_applied: Vector3 = Vector3.ZERO
var _coyote_timer: float = 0.0

func _physics_process(delta: float) -> void:
	up_direction = global_transform.basis.y
	
	# Decompose velocity
	var vert_vel = up_direction * velocity.dot(up_direction)
	var horiz_vel = velocity - vert_vel
	
	
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer -= delta
	
	## Gravity
	if not is_on_floor():
		vert_vel += -up_direction * _gravity_strength * gravity_scale * delta
	
	
	## Jump
	if _jump_applied != Vector3.ZERO:
		vert_vel = _jump_applied
		_jump_applied = Vector3.ZERO
	
	
	## Movement
	var accel = acceleration if is_on_floor() else acceleration * air_control
	var fric  = friction     if is_on_floor() else friction     * air_control
	accel *= control_multiplier
	fric *= control_multiplier
	var direction = (transform.basis * Vector3(move_input.x, 0, move_input.y)).normalized()
	
	if horiz_vel.length() > overspeed:
		# Above max speed - only apply gentle friction
		fric = overspeed_friction if is_on_floor() else overspeed_friction * air_control
		horiz_vel = horiz_vel.move_toward(direction * move_speed, fric * delta * move_speed)
	else:
		# Normal movement
		if direction:
			horiz_vel = horiz_vel.move_toward(direction * move_speed, accel * delta * move_speed)
		else:
			horiz_vel = horiz_vel.move_toward(Vector3.ZERO, fric * delta * move_speed)
	
	
	# Recompose velocity
	velocity = horiz_vel + vert_vel
	move_and_slide()

func jump(jump_velocity: float) -> bool:
	if is_on_floor() or _coyote_timer > 0.0:
		_jump_applied = up_direction * jump_velocity
		return true
	return false

func damage(amount: float, knockback: Vector3) -> void:
	health = clamp(health - amount, 0, max_health)
	velocity += knockback
	if health <= 0:
		die()

func die() -> void:
	queue_free()
