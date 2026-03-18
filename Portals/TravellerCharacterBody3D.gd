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
var yaw: float = 0.0
var pitch: float = 0.0

# Configuration
@export var gravity_scale: float = 2.0 ## How many times faster this character falls than a default rigidbody.
@export var acceleration: float = 10.0 ## Times speed, how much velocity is added per second when accelerating.
@export var friction: float = 12.0 ## Times speed, how much velocity is subtracted per second when stopping.
@export var boost_falloff: float = 30.0 ## How much the boost velocity falls off per second.
@export var knockback_falloff: float = 20.0 ## How much the knockback velocity falls off per second.
@export var air_control: float = 0.3 ## The factor to multiply all falloffs/frictions/accelerations by when airborne.
@export var coyote_time: float = 0.1 ## How long after falling off a ledge that jumping is valid.
@export var head: Node3D ## The object to rotate vertically for camera and aim movement. The player itself is rotated horizontally.
@export var pitch_limit: float = 90.0

@export var max_health: float = 100.0 ## Maximum and starting health points. The player and basic enemies have 100.
@onready var health = max_health

@export var main_shape: CollisionShape3D

# Exposed
var horiz_velocity: Vector3:
	get: return (velocity - up_direction * velocity.dot(up_direction))
var horiz_speed: float:
	get: return (velocity - up_direction * velocity.dot(up_direction)).length()

var world_move_input: Vector3:
	set(value):
		var local = transform.basis.inverse() * value
		move_input = Vector2(local.x, local.z).normalized()
	get:
		return transform.basis * Vector3(move_input.x, 0, move_input.y)

# Internal
@onready var _gravity_strength = ProjectSettings.get_setting("physics/3d/default_gravity")

var _jump_applied: Vector3 = Vector3.ZERO
var _coyote_timer: float = 0.0
var _tracked_boost: Vector3 = Vector3.ZERO
var _tracked_knockback: Vector3 = Vector3.ZERO

var _shape_sweep: ShapeSweep

func _ready() -> void:
	yaw = rotation.y
	if head: pitch = head.rotation.x
	
	_shape_sweep = ShapeSweep.new()
	_shape_sweep.shape = main_shape.shape
	_shape_sweep.collision_mask = collision_mask
	_shape_sweep.exclude.append(get_rid())
	main_shape.add_child(_shape_sweep)

func _physics_process(delta: float) -> void:
	up_direction = global_transform.basis.y
	
	# Rotate the head
	global_transform.basis = Basis(global_transform.basis.y, yaw)
	if head: head.rotation.x = clamp(pitch, deg_to_rad(-pitch_limit), deg_to_rad(pitch_limit))
	
	# Strip boosts
	var base_velocity = velocity - _tracked_boost - _tracked_knockback
	
	# Decompose clean velocity
	var vert_vel = up_direction * base_velocity.dot(up_direction)
	var horiz_vel = base_velocity - vert_vel
	
	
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
	var ac = 1.0 if is_on_floor() else air_control
	var accel = acceleration * ac * control_multiplier
	var fric  = friction * ac * control_multiplier
	var direction = (transform.basis * Vector3(move_input.x, 0, move_input.y)).normalized()
	
	# Normal movement on clean velocity
	if direction:
		horiz_vel = horiz_vel.move_toward(direction * move_speed, accel * delta * move_speed)
	else:
		horiz_vel = horiz_vel.move_toward(Vector3.ZERO, fric * delta * move_speed)
	
	# Decay boosts
	_tracked_boost = _tracked_boost.move_toward(Vector3.ZERO, boost_falloff * ac * delta)
	_tracked_knockback = _tracked_knockback.move_toward(Vector3.ZERO, knockback_falloff * ac * delta)
	
	# Recompose with decayed boosts
	velocity = horiz_vel + vert_vel + _tracked_boost + _tracked_knockback
	
	move_and_slide()
	
	portal_duties()

# Tell portals sweep collision events
var portals_inside = [] # For tracking exits
func portal_duties() -> void:
	var last_position = _shape_sweep.last_position
	_shape_sweep.update_sweep()
	
	for c in _shape_sweep.collisions:
		if c is not Portal: continue
		if c in portals_inside: continue
		
		c.add_traveller(self, last_position)
		portals_inside.append(c)
	
	var to_remove = []
	for p in portals_inside:
		var still_in = false
		for c in _shape_sweep.collisions:
			if p == c:
				still_in = true
				break
		if not still_in:
			to_remove.append(p)
	
	for r in to_remove:
		r.remove_traveller(self)
		portals_inside.remove_at(portals_inside.find(r))


func jump(jump_velocity: float) -> bool:
	if is_on_floor() or _coyote_timer > 0.0:
		_jump_applied = up_direction * jump_velocity
		_coyote_timer = 0.0
		return true
	return false

func damage(amount: float, kb: Vector3) -> void:
	health = clamp(health - amount, 0, max_health)
	knockback(kb)
	if health <= 0:
		die()

func boost(amt: Vector3) -> void:
	velocity += amt
	_tracked_boost += amt

func knockback(amt: Vector3) -> void:
	velocity += amt
	_tracked_knockback += amt

func die() -> void:
	queue_free()


func look_at_target(target: Vector3) -> void:
	var dir = (target - global_position).normalized()
	yaw = atan2(-dir.x, -dir.z)
	pitch = asin(dir.y)
