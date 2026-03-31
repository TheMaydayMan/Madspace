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
@export var flying: bool = false ## Whether world_move_input applies its vertical direction.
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
@export_range(0.0, 1.0, 0.1) var knockback_resistance: float = 0.0 ## Proportion of knockback force to ignore.

@export var travelling_enabled: bool = true

@export var hurt_audio: AudioEvent
@export var death_audio: AudioEvent

# Exposed
var horiz_velocity: Vector3:
	get: return (velocity - up_direction * velocity.dot(up_direction))
var horiz_speed: float:
	get: return (velocity - up_direction * velocity.dot(up_direction)).length()

var world_move_input: Vector3:
	set(value):
		var local = (transform.basis.inverse() * value).normalized()
		move_input = Vector2(local.x, local.z)
		vertical_move_input = local.y
	get:
		return transform.basis * Vector3(move_input.x, vertical_move_input, move_input.y)

var vertical_move_input = 0.0

# Internal
@onready var _gravity_strength = ProjectSettings.get_setting("physics/3d/default_gravity")

var _jump_applied: Vector3 = Vector3.ZERO
var _coyote_timer: float = 0.0
var _tracked_boost: Vector3 = Vector3.ZERO
var _tracked_knockback: Vector3 = Vector3.ZERO

var duties: TravellerDuties
var audio_player: AudioPlayer

var base_basis: Basis = Basis.IDENTITY

func _ready() -> void:
	yaw = rotation.y
	if head: pitch = head.rotation.x
	
	duties = TravellerDuties.new()
	add_child(duties)
	
	audio_player = AudioPlayer.new()
	add_child(audio_player)

var vert_vel
var horiz_vel

func _physics_process(delta: float) -> void:
	up_direction = global_transform.basis.y
	
	# Rotate the head
	global_basis = base_basis.rotated(base_basis.y, yaw)
	
	pitch = clamp(pitch, deg_to_rad(-pitch_limit), deg_to_rad(pitch_limit))
	if head: head.rotation.x = pitch
	
	# Strip boosts
	var base_velocity = velocity - _tracked_boost - _tracked_knockback
	
	# Decompose clean velocity
	vert_vel = up_direction * base_velocity.dot(up_direction)
	horiz_vel = base_velocity - vert_vel
	if flying:
		vert_vel = Vector3.ZERO
		horiz_vel = base_velocity
	
	
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer -= delta
	
	## Gravity
	if (not is_on_floor()) and (not flying):
		vert_vel += -up_direction * _gravity_strength * gravity_scale * delta
	
	
	## Jump
	if _jump_applied != Vector3.ZERO and not flying:
		vert_vel = _jump_applied
		_jump_applied = Vector3.ZERO
	
	
	## Movement
	var ac = 1.0 if is_on_floor() else air_control
	var accel = acceleration * ac * control_multiplier
	var fric  = friction * ac * control_multiplier
	var vert = vertical_move_input if flying else 0.0
	var direction = (transform.basis * Vector3(move_input.x, vert, move_input.y)).normalized()
	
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
	
	# If we hit a wall, zero out knockback component in that direction
	for i in get_slide_collision_count():
		var n = get_slide_collision(i).get_normal()
		var kb_into_wall = _tracked_knockback.dot(-n)
		if kb_into_wall > 0:
			_tracked_knockback -= -n * kb_into_wall
		var boost_into_wall = _tracked_boost.dot(-n)
		if boost_into_wall > 0:
			_tracked_boost -= -n * boost_into_wall
	
	duties.send_portal_events = travelling_enabled
	duties.portal_duties()


func jump(jump_velocity: float) -> bool:
	if is_on_floor() or _coyote_timer > 0.0:
		_jump_applied = up_direction * jump_velocity
		_coyote_timer = 0.0
		return true
	return false

signal hurt

func damage(amount: float, kb: Vector3) -> void:
	hurt.emit(amount)
	health = clamp(health - amount, 0, max_health)
	knockback(kb)
	audio_player.play_event(hurt_audio)
	if health <= 0:
		die()

func boost(amt: Vector3) -> void:
	velocity += amt
	_tracked_boost += amt

func knockback(amt: Vector3) -> void:
	velocity += amt * (1-knockback_resistance)
	_tracked_knockback += amt * (1-knockback_resistance)

signal died

func die() -> void:
	play_death_sound()
	
	died.emit()
	queue_free()

func play_death_sound() -> void:
	audio_player.play_event(death_audio)
	audio_player.reparent(get_tree().current_scene)


func look_at_target(target: Vector3) -> void:
	var dir = (target - global_position).normalized()
	var local_dir = base_basis.inverse() * dir
	yaw = atan2(-local_dir.x, -local_dir.z)
	pitch = asin(local_dir.y)
